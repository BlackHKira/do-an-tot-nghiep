// lib/features/chat/chat_panel.dart
// Khung chatbox dùng chung: khung nổi desktop và màn /chat trên mobile.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import 'chat_controller.dart';

class ChatPanel extends ConsumerStatefulWidget {
  const ChatPanel({super.key, this.onClose, this.onExpand});

  final VoidCallback? onClose;
  final VoidCallback? onExpand;

  @override
  ConsumerState<ChatPanel> createState() => _ChatPanelState();
}

class _ChatPanelState extends ConsumerState<ChatPanel> {
  final _input = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send([String? text]) {
    final msg = text ?? _input.text;
    if (msg.trim().isEmpty) return;
    _input.clear();
    ref.read(chatControllerProvider.notifier).send(msg);
  }

  void _scrollToEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(_scroll.position.maxScrollExtent,
              duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
        }
      });

  @override
  Widget build(BuildContext context) {
    final chat = ref.watch(chatControllerProvider);
    ref.listen(chatControllerProvider, (_, __) => _scrollToEnd());
    final showSuggestions = chat.messages.length == 1 && !chat.isSending;

    return ColoredBox(
      color: AppColors.bg,
      child: Column(
        children: [
          _header(),
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.all(14),
              children: [
                for (final m in chat.messages) _Bubble(m),
                if (chat.isSending) const _TypingBubble(),
                if (showSuggestions) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in kChatSuggestions)
                        ActionChip(
                          label: Text(s, style: const TextStyle(fontSize: 12.5)),
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: AppColors.brand200),
                          onPressed: () => _send(s),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          _inputBar(chat.isSending),
        ],
      ),
    );
  }

  Widget _header() => Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [AppColors.brand700, AppColors.brand500]),
        ),
        child: Row(
          children: [
            const CircleAvatar(
              radius: 18,
              backgroundColor: Colors.white24,
              child: Icon(Icons.smart_toy_outlined, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Trợ lý mua sắm DHHShop',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                  Text('Thường trả lời trong vài giây',
                      style: TextStyle(color: Colors.white70, fontSize: 12)),
                ],
              ),
            ),
            _headerBtn(Icons.refresh_rounded, 'Cuộc trò chuyện mới',
                () => ref.read(chatControllerProvider.notifier).reset()),
            if (widget.onExpand != null)
              _headerBtn(Icons.open_in_full_rounded, 'Mở rộng', widget.onExpand!),
            if (widget.onClose != null) _headerBtn(Icons.close_rounded, 'Đóng', widget.onClose!),
          ],
        ),
      );

  Widget _headerBtn(IconData icon, String tip, VoidCallback onTap) => IconButton(
        tooltip: tip,
        onPressed: onTap,
        icon: Icon(icon, color: Colors.white, size: 20),
      );

  Widget _inputBar(bool sending) => Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 10),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _input,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  decoration: InputDecoration(
                    hintText: 'Nhập câu hỏi của bạn...',
                    isDense: true,
                    filled: true,
                    fillColor: AppColors.bg,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton.filled(
                tooltip: 'Gửi',
                style: IconButton.styleFrom(backgroundColor: AppColors.brand600),
                onPressed: sending ? null : _send,
                icon: const Icon(Icons.send_rounded, size: 20),
              ),
            ],
          ),
        ),
      );
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.m);
  final ChatMessage m;

  @override
  Widget build(BuildContext context) {
    final isUser = m.role == ChatRole.user;
    final time = '${m.at.hour.toString().padLeft(2, '0')}:${m.at.minute.toString().padLeft(2, '0')}';
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.75),
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.fromLTRB(12, 9, 12, 6),
          decoration: BoxDecoration(
            color: isUser ? AppColors.brand600 : (m.isError ? AppColors.errLight : Colors.white),
            border: isUser ? null : Border.all(color: AppColors.line),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(14),
              topRight: const Radius.circular(14),
              bottomLeft: Radius.circular(isUser ? 14 : 4),
              bottomRight: Radius.circular(isUser ? 4 : 14),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(m.text,
                  style: TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: isUser ? Colors.white : (m.isError ? AppColors.errDark : AppColors.ink1))),
              const SizedBox(height: 2),
              Text(time,
                  style: TextStyle(fontSize: 10.5, color: isUser ? Colors.white70 : AppColors.ink4)),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
              SizedBox(width: 8),
              Text('Trợ lý đang soạn trả lời...',
                  style: TextStyle(fontSize: 13, color: AppColors.ink3)),
            ],
          ),
        ),
      );
}

