// lib/features/shell/chat_fab.dart
// Nút chatbot nổi — góc phải dưới mọi màn khách (Stitch Burnt-Orange #A73A00).
// Desktop (>= 900px): stadium pill bật/tắt khung chat nổi. Mobile: FAB tròn mở /chat.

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
      child: isWeb
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.flame,
              foregroundColor: Colors.white,
              elevation: 6,
              shape: const StadiumBorder(),
              tooltip: isOpen ? 'Đóng trợ lý' : 'Trợ lý mua sắm AI',
              onPressed: handleTap,
              icon: Icon(
                isOpen ? Icons.close_rounded : Icons.smart_toy_rounded,
                color: Colors.white,
                size: 20,
              ),
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isOpen ? 'Đóng trợ lý' : 'Trợ lý mua sắm AI',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  if (!isOpen) ...[
                    const SizedBox(width: 8),
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ],
              ),
            )
          : FloatingActionButton(
              backgroundColor: AppColors.flame,
              foregroundColor: Colors.white,
              elevation: 4,
              shape: const CircleBorder(),
              tooltip: isOpen ? 'Đóng trợ lý' : 'Trợ lý mua sắm AI',
              onPressed: handleTap,
              child: Icon(
                isOpen ? Icons.close_rounded : Icons.smart_toy_rounded,
                color: Colors.white,
              ),
            ),
    );
  }
}
