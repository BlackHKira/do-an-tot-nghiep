// lib/features/shell/chat_fab.dart
// Nút chatbot nổi — góc phải dưới mọi màn khách (nhỏ gọn dạng avatar tròn).
// Desktop (>= 900px): bật/tắt khung chat nổi. Mobile: mở /chat.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../chat/chat_controller.dart';

class ChatFab extends ConsumerWidget {
  const ChatFab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOpen = ref.watch(chatPanelOpenProvider);
    final isWeb = MediaQuery.sizeOf(context).width >= 900;
    var path = '';
    try {
      path = GoRouterState.of(context).uri.path;
    } catch (_) {}
    final hasBottomStickyBar = !isWeb &&
        (path.startsWith('/product/') ||
            path == '/cart' ||
            path == '/checkout');

    void handleTap() {
      if (isWeb) {
        ref.read(chatPanelOpenProvider.notifier).toggle();
      } else {
        context.push('/chat');
      }
    }

    return Padding(
      padding: EdgeInsets.only(bottom: hasBottomStickyBar ? 76 : 0),
      child: SizedBox(
        width: 48,
        height: 48,
        child: FloatingActionButton(
          backgroundColor: AppColors.flame,
          foregroundColor: Colors.white,
          elevation: 5,
          shape: const CircleBorder(),
          tooltip: isOpen ? 'Đóng trợ lý' : 'Trợ lý mua sắm AI',
          onPressed: handleTap,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Icon(
                isOpen ? Icons.close_rounded : Icons.smart_toy_rounded,
                color: Colors.white,
                size: 23,
              ),
              if (!isOpen)
                Positioned(
                  top: -2,
                  right: -2,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: const Color(0xFF22C55E),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
