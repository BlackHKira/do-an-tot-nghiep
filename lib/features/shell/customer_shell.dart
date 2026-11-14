// lib/features/shell/customer_shell.dart
// Khung dùng chung mọi màn khách (ShellRoute). Web >= 900px: topbar + header
// chính + hàng danh mục + nội dung; mobile: header nền xanh đậm có menu 3 gạch.
// `ChatFab` nổi góc phải dưới; desktop mở khung chat nổi, mobile mở /chat.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import 'app_header.dart';
import '../cart/cart_controller.dart';
import '../chat/chat_controller.dart';
import '../chat/chat_panel.dart';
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
        if (isWeb) ...const [WebTopBar(), WebHeader()] else const MobileAppHeader(),
        // KHÔNG gắn `WebFooter` ở đây — footer thuộc từng màn (web_footer.dart).
        Expanded(child: child),
      ],
    );

    return SelectionArea(
      child: Scaffold(
        drawer: isWeb ? null : const CategoryDrawer(),
        floatingActionButton: showChat ? const ChatFab() : null,
        bottomNavigationBar: isWeb ? null : const _CustomerBottomNav(),
        body: !panelOpen
            ? body
            : Stack(
                children: [
                  body,
                  Positioned(
                    right: 24,
                    bottom: 96,
                    width: 380,
                    height: math.min(580, size.height - 140),
                    child: Material(
                      elevation: 12,
                      borderRadius: BorderRadius.circular(16),
                      clipBehavior: Clip.antiAlias,
                      child: ChatPanel(
                        onClose: () => ref.read(chatPanelOpenProvider.notifier).close(),
                        onExpand: () {
                          ref.read(chatPanelOpenProvider.notifier).close();
                          context.go('/chat');
                        },
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _CustomerBottomNav extends ConsumerWidget {
  const _CustomerBottomNav();

  static const _routes = <String>['/', '/category', '/cart', '/account'];

  int _selectedIndexForPath(String path) {
    if (path == '/category') return 1;
    if (path == '/cart' || path == '/checkout') return 2;
    if (path == '/account' ||
        path == '/orders' ||
        path.startsWith('/order/')) {
      return 3;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartCount = ref.watch(cartCountProvider);
    var currentPath = '/';
    try {
      currentPath = GoRouterState.of(context).uri.path;
    } catch (_) {}

    final selectedIndex = _selectedIndexForPath(currentPath);

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: NavigationBar(
          height: 64,
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          indicatorColor: AppColors.brand50,
          selectedIndex: selectedIndex,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          onDestinationSelected: (index) {
            final target = _routes[index];
            try {
              if (GoRouterState.of(context).uri.path != target) {
                context.go(target);
              }
            } catch (_) {}
          },
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home, color: AppColors.brand600),
              label: 'Trang chủ',
            ),
            const NavigationDestination(
              icon: Icon(Icons.grid_view_outlined),
              selectedIcon:
                  Icon(Icons.grid_view_rounded, color: AppColors.brand600),
              label: 'Danh mục',
            ),
            NavigationDestination(
              icon: Badge.count(
                count: cartCount,
                isLabelVisible: cartCount > 0,
                backgroundColor: AppColors.err,
                child: const Icon(Icons.shopping_cart_outlined),
              ),
              selectedIcon: Badge.count(
                count: cartCount,
                isLabelVisible: cartCount > 0,
                backgroundColor: AppColors.err,
                child:
                    const Icon(Icons.shopping_cart, color: AppColors.brand600),
              ),
              label: 'Giỏ hàng',
            ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person, color: AppColors.brand600),
              label: 'Tài khoản',
            ),
          ],
        ),
      ),
    );
  }
}
