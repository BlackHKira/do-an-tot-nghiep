// lib/features/shell/customer_shell.dart
// Khung dùng chung mọi màn khách (ShellRoute). Web >= 900px: topbar + header
// chính + hàng danh mục + nội dung; mobile: header Navy + menu drawer.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../cart/cart_controller.dart';
import '../chat/chat_controller.dart';
import '../chat/chat_panel.dart';
import 'app_header.dart';
import 'category_drawer.dart';
import 'chat_fab.dart';
import 'web_top_bar.dart';

class CustomerShell extends ConsumerWidget {
  const CustomerShell({required this.child, this.showChat = true, super.key});

  final Widget child;

  /// Ẩn nút/khung chat (ví dụ khi đang ở chính màn /chat).
  final bool showChat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Kich hoat cart hydrator (nap cart khi dang nhap, xoa khi dang xuat).
    ref.watch(cartHydratorProvider);

    final size = MediaQuery.sizeOf(context);
    final isWeb = size.width >= 900;
    final panelOpen = showChat && isWeb && ref.watch(chatPanelOpenProvider);

    final body = Column(
      children: [
        if (isWeb) ...const [
          WebTopBar(),
          WebHeader(),
        ] else
          const MobileAppHeader(),
        // KHÔNG gắn `WebFooter` ở đây — footer thuộc từng màn (web_footer.dart).
        Expanded(child: child),
      ],
    );

    return SelectionArea(
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        drawer: isWeb ? null : const CategoryDrawer(),
        floatingActionButton: showChat ? const ChatFab() : null,
        body: !panelOpen
            ? body
            : Stack(
                children: [
                  body,
                  Positioned(
                    right: 20,
                    bottom: 80,
                    width: 350,
                    height: math.max(260, math.min(500, size.height - 116)),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.line),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x1F001453),
                            blurRadius: 24,
                            offset: Offset(0, 10),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Material(
                        color: Colors.white,
                        child: ChatPanel(
                          onClose: () =>
                              ref.read(chatPanelOpenProvider.notifier).close(),
                          onExpand: () {
                            ref.read(chatPanelOpenProvider.notifier).close();
                            context.go('/chat');
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
