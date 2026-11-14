// lib/features/shell/chat_fab.dart
// Nút chatbot nổi — góc phải dưới mọi màn khách.
// Desktop (>= 900px): bật/tắt khung chat nổi. Mobile: mở màn /chat.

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

    return Padding(
      padding: EdgeInsets.only(bottom: hasBottomStickyBar ? 76 : 0),
      child: FloatingActionButton(
        backgroundColor: AppColors.brand600,
        tooltip: isOpen ? 'Đóng trợ lý' : 'Trợ lý mua sắm',
        onPressed: () => isWeb
            ? ref.read(chatPanelOpenProvider.notifier).toggle()
            : context.push('/chat'),
        child: Icon(
          isOpen ? Icons.close_rounded : Icons.smart_toy_outlined,
          color: Colors.white,
        ),
      ),
    );
  }
}
