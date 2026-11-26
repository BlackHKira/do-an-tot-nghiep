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

    String currentPath = '/';
    try {
      currentPath = GoRouterState.of(context).uri.path;
    } catch (_) {}
    final isHome = currentPath == '/' || currentPath.isEmpty;

    final body = Column(
      children: [
        if (isWeb) ...const [
          WebTopBar(),
          WebHeader(),
        ] else
          const MobileAppHeader(),
        if (!isHome)
          _BackToHomeBar(
            currentPath: currentPath,
            isMobile: size.width < 600,
          ),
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

/// Thanh điều hướng phụ hiển thị nút "Về trang chủ" trên mọi màn hình con (cả Web & Mobile).
class _BackToHomeBar extends StatelessWidget {
  const _BackToHomeBar({
    required this.currentPath,
    required this.isMobile,
  });

  final String currentPath;
  final bool isMobile;

  String _pageLabel(String path) {
    if (path.startsWith('/cart')) return 'Giỏ hàng của bạn';
    if (path.startsWith('/checkout')) return 'Đặt hàng & Thanh toán';
    if (path.startsWith('/qr')) return 'Thanh toán VietQR';
    if (path.startsWith('/order-success')) return 'Hoàn tất đơn hàng';
    if (path.startsWith('/orders')) return 'Đơn hàng của tôi';
    if (path.startsWith('/order/')) return 'Chi tiết đơn hàng';
    if (path.startsWith('/account')) return 'Tài khoản của tôi';
    if (path.startsWith('/category')) return 'Danh mục sản phẩm';
    if (path.startsWith('/product/')) return 'Chi tiết sản phẩm';
    if (path.startsWith('/chat')) return 'Trợ lý mua sắm AI';
    if (path.startsWith('/info')) return 'Thông tin & Chính sách';
    return 'Cửa hàng';
  }

  @override
  Widget build(BuildContext context) {
    final label = _pageLabel(currentPath);
    final canPop = GoRouter.maybeOf(context)?.canPop() ?? false;
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1280),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 12 : 24,
              vertical: isMobile ? 7 : 8,
            ),
            child: Row(
              children: [
                Material(
                  color: AppColors.surfaceLow,
                  borderRadius: BorderRadius.circular(8),
                  child: InkWell(
                    key: const ValueKey('back-to-home-btn'),
                    borderRadius: BorderRadius.circular(8),
                    onTap: () {
                      final router = GoRouter.maybeOf(context);
                      if (router != null && router.canPop()) {
                        router.pop();
                      } else {
                        context.go('/');
                      }
                    },
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: isMobile ? 10 : 12,
                        vertical: 6,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.arrow_back_rounded,
                            size: 16,
                            color: AppColors.navyPrimary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            canPop ? 'Quay lại' : 'Về trang chủ',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navyPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: AppColors.outline,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
