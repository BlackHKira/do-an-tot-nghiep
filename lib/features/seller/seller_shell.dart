// lib/features/seller/seller_shell.dart
// Khung layout chung (Shell) cho Phân hệ Người bán (Seller Hub) & Quản trị (Admin System).

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/firebase_providers.dart';
import '../../core/theme.dart';
import '../../models/order.dart';
import '../../models/user_profile.dart';
import '../../repositories/seller_repository.dart';
import '../catalog/catalog_providers.dart';
import 'seller_providers.dart';

part 'seller_shell_sections.dart';

class SellerShell extends ConsumerStatefulWidget {
  const SellerShell({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  ConsumerState<SellerShell> createState() => _SellerShellState();
}

class _SellerShellState extends ConsumerState<SellerShell> {
  final _topSearchCtrl = TextEditingController();

  @override
  void dispose() {
    _topSearchCtrl.dispose();
    super.dispose();
  }

  void _submitGlobalSearch(String rawQuery, String currentPath) {
    final query = rawQuery.trim();
    final upper = query.toUpperCase();
    final looksLikeProduct = currentPath.startsWith('/seller/products') ||
        currentPath.startsWith('/seller/inventory') ||
        upper.startsWith('SKU') ||
        (query.isNotEmpty &&
            !upper.startsWith('DHH') &&
            !RegExp(r'^0\d{7,}$').hasMatch(query));

    if (looksLikeProduct &&
        (currentPath.startsWith('/seller/products') ||
            currentPath.startsWith('/seller/inventory'))) {
      ref.read(sellerProductSearchQueryProvider.notifier).set(query);
      return;
    }

    if (upper.startsWith('DHH') ||
        RegExp(r'^0\d{7,}$').hasMatch(query) ||
        currentPath.startsWith('/seller/orders') ||
        currentPath.startsWith('/seller/revenue')) {
      ref.read(sellerOrderSearchQueryProvider.notifier).set(query);
      if (!currentPath.startsWith('/seller/orders')) {
        context.go('/seller/orders');
      }
      return;
    }

    ref.read(sellerProductSearchQueryProvider.notifier).set(query);
    if (!currentPath.startsWith('/seller/products')) {
      context.go('/seller/products');
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUid = ref.watch(firebaseAuthProvider).currentUser?.uid ?? '';
    final profileAsync = ref.watch(userProfileProvider(currentUid));
    final currentPath = GoRouterState.of(context).matchedLocation;

    final profile = profileAsync.value;
    final isNarrow = MediaQuery.of(context).size.width < 900;

    if (profileAsync.isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.canvas,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.navyPrimary),
        ),
      );
    }

    if (profile == null || profile.role == UserRole.customer) {
      return _AccessDeniedView(
        circleBg: AppColors.crimsonBg,
        iconColor: AppColors.crimson,
        icon: Icons.block_rounded,
        title: 'Truy cập bị từ chối',
        subtitle:
            'Tài khoản của bạn là Khách hàng (Customer).\nPhân hệ này chỉ dành cho Người bán (Seller) hoặc Quản trị viên (Admin).',
        buttonIcon: Icons.home_rounded,
        buttonLabel: 'Về trang chủ Cửa hàng',
        onPressed: () => context.go('/'),
      );
    }

    final isAdmin = profile.role == UserRole.admin;

    if (currentPath.startsWith('/admin') && !isAdmin) {
      return _AccessDeniedView(
        circleBg: AppColors.amberBg,
        iconColor: AppColors.amberWarn,
        icon: Icons.admin_panel_settings_rounded,
        title: 'Khu vực Quản trị viên (Admin)',
        subtitle:
            'Bạn đang đăng nhập quyền Người bán (Seller).\nChức năng quản trị này chỉ dành riêng cho Admin.',
        buttonIcon: Icons.storefront_rounded,
        buttonLabel: 'Về Kênh Người bán',
        onPressed: () => context.go('/seller/dashboard'),
      );
    }

    final hasFirebase = Firebase.apps.isNotEmpty;
    final orders = hasFirebase
        ? ref.watch(sellerOrdersStreamProvider).maybeWhen(
              data: (v) => v,
              orElse: () => const <Order>[],
            )
        : const <Order>[];
    final products = hasFirebase
        ? ref.watch(sellerProductsStreamProvider).maybeWhen(
              data: (v) => v,
              orElse: () => const <SellerStockItem>[],
            )
        : const <SellerStockItem>[];
    final storeSettings = ref.watch(storeSettingsProvider).maybeWhen(
          data: (v) => v,
          orElse: () => null,
        );

    final pendingOrdersCount =
        orders.where((o) => o.status == OrderStatus.pending).length;
    final lowStockCount =
        products.where((p) => p.isLowStock || p.isOutOfStock).length;
    final pendingVatCount = orders
        .where((o) =>
            o.status != OrderStatus.canceled &&
            o.invoiceInfo?.required == true &&
            !o.invoiceInfo!.issued)
        .length;

    final sidebar = _buildSidebarContent(
      context: context,
      currentPath: currentPath,
      profile: profile,
      pendingOrdersCount: pendingOrdersCount,
      lowStockCount: lowStockCount,
      pendingVatCount: pendingVatCount,
      hubName: (storeSettings?.name.trim().isNotEmpty ?? false)
          ? storeSettings!.name.trim()
          : 'Hub DHHShop Trung Tâm',
    );

    return SelectionArea(
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        appBar: isNarrow
            ? AppBar(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.onSurface,
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                centerTitle: false,
                bottom: const PreferredSize(
                  preferredSize: Size.fromHeight(1),
                  child: Divider(height: 1, color: AppColors.line),
                ),
                title: Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: AppColors.navyPrimary,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.memory_rounded,
                        color: Colors.white,
                        size: 17,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            currentPath.startsWith('/admin')
                                ? 'Kênh Quản Trị'
                                : 'Kênh Người Bán',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15.5,
                              color: AppColors.onSurface,
                            ),
                          ),
                          Text(
                            currentPath.startsWith('/admin')
                                ? 'ADMIN SYSTEM'
                                : 'SELLER HUB',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 9.5,
                              letterSpacing: 0.6,
                              color: currentPath.startsWith('/admin')
                                  ? AppColors.navyPrimary
                                  : AppColors.flame,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                actions: [
                  IconButton(
                    tooltip: 'Về trang Cửa hàng',
                    icon: const Icon(
                      Icons.storefront_rounded,
                      color: AppColors.navyPrimary,
                    ),
                    onPressed: () => context.go('/'),
                  ),
                ],
              )
            : null,
        drawer: isNarrow
            ? Drawer(
                backgroundColor: Colors.white,
                surfaceTintColor: Colors.transparent,
                child: SafeArea(child: sidebar),
              )
            : null,
        bottomNavigationBar: isNarrow
            ? _buildBottomNav(
                context,
                currentPath,
                isAdmin,
                pendingOrdersCount: pendingOrdersCount,
                lowStockCount: lowStockCount,
              )
            : null,
        body: Row(
          children: [
            if (!isNarrow)
              Container(
                width: 280,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(right: BorderSide(color: AppColors.line)),
                ),
                child: sidebar,
              ),
            Expanded(
              child: Column(
                children: [
                  if (!isNarrow)
                    _buildDesktopTopBar(
                      context: context,
                      currentPath: currentPath,
                      profile: profile,
                      isAdmin: isAdmin,
                      pendingOrdersCount: pendingOrdersCount,
                      lowStockCount: lowStockCount,
                    ),
                  Expanded(child: widget.child),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDesktopTopBar({
    required BuildContext context,
    required String currentPath,
    required UserProfile profile,
    required bool isAdmin,
    required int pendingOrdersCount,
    required int lowStockCount,
  }) {
    final displayName = profile.displayName.isNotEmpty
        ? profile.displayName
        : (isAdmin ? 'Quản trị viên' : 'Seller Manager');
    final initial = displayName.trim().isNotEmpty
        ? displayName.trim()[0].toUpperCase()
        : (isAdmin ? 'A' : 'S');
    final alertCount = pendingOrdersCount + lowStockCount;
    final inAdminRoute = currentPath.startsWith('/admin');

    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompactTop = constraints.maxWidth < 920;
          return Row(
            children: [
              Expanded(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: SizedBox(
                    height: 40,
                    child: TextField(
                      controller: _topSearchCtrl,
                      onSubmitted: (v) => _submitGlobalSearch(v, currentPath),
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.onSurface,
                      ),
                      decoration: InputDecoration(
                        hintText: isAdmin
                            ? 'Tra cứu mã đơn (VD: DHH-8823), SKU, Email hoặc Audit...'
                            : 'Tra cứu mã đơn (VD: DHH-8823), SKU hoặc tên linh kiện...',
                        hintStyle: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.outline,
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          size: 18,
                          color: AppColors.outline,
                        ),
                        suffixIcon: _topSearchCtrl.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded, size: 16),
                                onPressed: () {
                                  _topSearchCtrl.clear();
                                  setState(() {});
                                },
                              )
                            : null,
                        isDense: true,
                        filled: true,
                        fillColor: AppColors.surfaceLow,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: AppColors.line),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: AppColors.line),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(
                            color: AppColors.navyPrimary,
                            width: 1.4,
                          ),
                        ),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              if (!isCompactTop) ...[
                // Realtime Rules / Firestore badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLow,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.flameBright,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        isAdmin
                            ? 'Firestore Rules v2.4 • Trực tuyến'
                            : 'Firestore Realtime',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
              ],
              // Về Storefront pill button
              OutlinedButton.icon(
                onPressed: () => context.go('/'),
                icon: const Icon(Icons.storefront_rounded, size: 16),
                label: Text(
                  isCompactTop ? 'Storefront' : 'Về Storefront',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppColors.surfaceLow,
                  foregroundColor: AppColors.navyPrimary,
                  side: const BorderSide(color: AppColors.line),
                  padding: EdgeInsets.symmetric(
                    horizontal: isCompactTop ? 10 : 14,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              if (isAdmin && !isCompactTop) ...[
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () => context.go(
                    inAdminRoute ? '/seller/dashboard' : '/admin/dashboard',
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.onSurface,
                    side: const BorderSide(color: AppColors.line),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  child: Text(
                    inAdminRoute ? 'Kênh Seller' : 'Kênh Admin',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 8),
              // Notification bell
              PopupMenuButton<String>(
                tooltip: 'Cảnh báo nghiệp vụ',
                offset: const Offset(0, 44),
                onSelected: (route) => context.go(route),
                itemBuilder: (_) => [
                  PopupMenuItem<String>(
                    value: '/seller/orders',
                    child: Row(
                      children: [
                        const Icon(
                          Icons.pending_actions_rounded,
                          size: 18,
                          color: AppColors.flameBright,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '$pendingOrdersCount đơn hàng chờ duyệt',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem<String>(
                    value: '/seller/inventory',
                    child: Row(
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          size: 18,
                          color: AppColors.crimson,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '$lowStockCount sản phẩm sắp hết / hết kho',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLow,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.line),
                      ),
                      child: const Icon(
                        Icons.notifications_none_rounded,
                        size: 20,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    if (alertCount > 0)
                      Positioned(
                        right: -3,
                        top: -3,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.crimson,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                          child: Text(
                            alertCount > 99 ? '99+' : '$alertCount',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                height: 24,
                width: 1,
                color: AppColors.line,
              ),
              const SizedBox(width: 10),
              // User pill
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: isCompactTop ? 160 : 220,
                ),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(5, 4, 12, 4),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLow,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 14,
                        backgroundColor: AppColors.navyPrimary,
                        child: Text(
                          initial,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.onSurface,
                                height: 1.15,
                              ),
                            ),
                            Text(
                              isAdmin ? 'Super Admin' : 'Seller Hub',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: isAdmin
                                    ? AppColors.flame
                                    : AppColors.navyPrimary,
                                height: 1.1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBottomNav(
    BuildContext context,
    String currentPath,
    bool isAdmin, {
    required int pendingOrdersCount,
    required int lowStockCount,
  }) {
    final items = <({
      IconData icon,
      IconData selectedIcon,
      String label,
      String path,
      int badgeCount,
    })>[
      (
        icon: Icons.dashboard_outlined,
        selectedIcon: Icons.dashboard_rounded,
        label: 'Tổng quan',
        path: currentPath.startsWith('/admin')
            ? '/admin/dashboard'
            : '/seller/dashboard',
        badgeCount: 0,
      ),
      (
        icon: Icons.receipt_long_outlined,
        selectedIcon: Icons.receipt_long_rounded,
        label: 'Đơn hàng',
        path: '/seller/orders',
        badgeCount: pendingOrdersCount,
      ),
      (
        icon: Icons.inventory_2_outlined,
        selectedIcon: Icons.inventory_2_rounded,
        label: 'Sản phẩm',
        path: '/seller/products',
        badgeCount: 0,
      ),
      (
        icon: Icons.warehouse_outlined,
        selectedIcon: Icons.warehouse_rounded,
        label: 'Tồn kho',
        path: '/seller/inventory',
        badgeCount: lowStockCount,
      ),
      (
        icon: Icons.monetization_on_outlined,
        selectedIcon: Icons.monetization_on_rounded,
        label: 'Doanh thu',
        path: '/seller/revenue',
        badgeCount: 0,
      ),
    ];

    int? matchedIndex;
    for (int i = 0; i < items.length; i++) {
      if (currentPath.startsWith(items[i].path) ||
          (i == 0 && (currentPath == '/seller' || currentPath == '/admin'))) {
        matchedIndex = i;
        break;
      }
    }

    Widget iconWithBadge(IconData iconData, Color iconColor, int count) {
      final iconWidget = Icon(iconData, color: iconColor);
      if (count <= 0) return iconWidget;
      return Badge(
        backgroundColor: AppColors.flameBright,
        label: Text(
          count > 99 ? '99+' : '$count',
          style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800),
        ),
        child: iconWidget,
      );
    }

    return Container(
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
          indicatorColor: matchedIndex == null
              ? Colors.transparent
              : AppColors.surfaceContainer,
          selectedIndex: matchedIndex ?? 0,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          onDestinationSelected: (idx) {
            final target = items[idx].path;
            if (currentPath != target) {
              context.go(target);
            }
          },
          destinations: [
            for (int i = 0; i < items.length; i++)
              NavigationDestination(
                icon: iconWithBadge(
                  items[i].icon,
                  AppColors.outline,
                  items[i].badgeCount,
                ),
                selectedIcon: iconWithBadge(
                  items[i].selectedIcon,
                  matchedIndex == i ? AppColors.navyPrimary : AppColors.outline,
                  items[i].badgeCount,
                ),
                label: items[i].label,
              ),
          ],
        ),
      ),
    );
  }
}
