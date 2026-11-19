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

  Widget _buildSidebarContent({
    required BuildContext context,
    required String currentPath,
    required UserProfile profile,
    required int pendingOrdersCount,
    required int lowStockCount,
    required int pendingVatCount,
    required String hubName,
  }) {
    final isAdmin = profile.role == UserRole.admin;
    final inAdminRoute = currentPath.startsWith('/admin');
    final displayName = profile.displayName.isNotEmpty
        ? profile.displayName
        : (isAdmin ? 'Quản trị viên' : 'Người bán');
    final initial = displayName.trim().isNotEmpty
        ? displayName.trim()[0].toUpperCase()
        : (isAdmin ? 'A' : 'S');

    final sellerNavItems = <({
      IconData icon,
      String label,
      String path,
      int? badgeCount,
      Color? badgeBg,
      Color? badgeFg,
    })>[
      (
        icon: Icons.dashboard_rounded,
        label: 'Tổng Quan Bán Hàng',
        path: '/seller/dashboard',
        badgeCount: null,
        badgeBg: null,
        badgeFg: null,
      ),
      (
        icon: Icons.shopping_bag_outlined,
        label: 'Đơn Hàng & Xử Lý',
        path: '/seller/orders',
        badgeCount: pendingOrdersCount > 0 ? pendingOrdersCount : null,
        badgeBg: AppColors.flameBright,
        badgeFg: Colors.white,
      ),
      (
        icon: Icons.inventory_2_outlined,
        label: 'Sản Phẩm & SKU',
        path: '/seller/products',
        badgeCount: null,
        badgeBg: null,
        badgeFg: null,
      ),
      (
        icon: Icons.warehouse_outlined,
        label: 'Tồn Kho & Nhập Xuất',
        path: '/seller/inventory',
        badgeCount: lowStockCount > 0 ? lowStockCount : null,
        badgeBg: AppColors.crimsonBg,
        badgeFg: AppColors.crimson,
      ),
      (
        icon: Icons.bar_chart_rounded,
        label: 'Doanh Thu & Báo Cáo',
        path: '/seller/revenue',
        badgeCount: null,
        badgeBg: null,
        badgeFg: null,
      ),
    ];

    final adminGroups = <({
      String header,
      List<({
        IconData icon,
        String label,
        String path,
        String? badgeText,
        Color? badgeBg,
        Color? badgeFg,
        bool isUrgentDot,
      })> items,
    })>[
      (
        header: 'TỔNG QUAN & ĐIỀU HÀNH',
        items: [
          (
            icon: Icons.dashboard_rounded,
            label: 'Tổng Quan Admin',
            path: '/admin/dashboard',
            badgeText: null,
            badgeBg: null,
            badgeFg: null,
            isUrgentDot: false,
          ),
        ],
      ),
      (
        header: 'QUẢN TRỊ NGƯỜI DÙNG & PHÂN QUYỀN',
        items: [
          (
            icon: Icons.group_outlined,
            label: 'Người Dùng & Hồ Sơ 360°',
            path: '/admin/users',
            badgeText: null,
            badgeBg: null,
            badgeFg: null,
            isUrgentDot: false,
          ),
        ],
      ),
      (
        header: 'CATALOG & TÀI CHÍNH',
        items: [
          (
            icon: Icons.category_outlined,
            label: 'Quản Lý Danh Mục',
            path: '/admin/categories',
            badgeText: null,
            badgeBg: null,
            badgeFg: null,
            isUrgentDot: false,
          ),
          (
            icon: Icons.receipt_long_outlined,
            label: 'Quản Lý Hóa Đơn VAT',
            path: '/admin/invoices',
            badgeText: pendingVatCount > 0 ? '$pendingVatCount chờ' : null,
            badgeBg: AppColors.crimsonBg,
            badgeFg: AppColors.crimson,
            isUrgentDot: false,
          ),
          (
            icon: Icons.store_mall_directory_outlined,
            label: 'Quản Lý Chi Nhánh / Hub',
            path: '/admin/stores',
            badgeText: null,
            badgeBg: null,
            badgeFg: null,
            isUrgentDot: false,
          ),
        ],
      ),
      (
        header: 'AN NINH & VẬN HÀNH NGOẠI LỆ',
        items: [
          (
            icon: Icons.emergency_share_outlined,
            label: 'Can Thiệp Break-Glass',
            path: '/admin/break-glass',
            badgeText: null,
            badgeBg: null,
            badgeFg: null,
            isUrgentDot: true,
          ),
          (
            icon: Icons.article_outlined,
            label: 'Quản Lý Tuyển Dụng & Footer',
            path: '/admin/content',
            badgeText: null,
            badgeBg: null,
            badgeFg: null,
            isUrgentDot: false,
          ),
          (
            icon: Icons.tune_rounded,
            label: 'Cấu Hình Hệ Thống & VietQR',
            path: '/admin/settings',
            badgeText: null,
            badgeBg: null,
            badgeFg: null,
            isUrgentDot: false,
          ),
          (
            icon: Icons.history_edu_rounded,
            label: 'Nhật Ký Audit Log',
            path: '/admin/audit-logs',
            badgeText: null,
            badgeBg: null,
            badgeFg: null,
            isUrgentDot: false,
          ),
        ],
      ),
    ];

    return Column(
      children: [
        // Header Sidebar
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 12),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.navyPrimary,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.navyPrimary.withValues(alpha: 0.22),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.memory_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'DHHShop',
                      style: TextStyle(
                        color: AppColors.navyPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 17.5,
                        letterSpacing: -0.4,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      inAdminRoute ? 'QUẢN TRỊ HỆ THỐNG' : 'KÊNH NGƯỜI BÁN (SELLER)',
                      style: TextStyle(
                        color: inAdminRoute
                            ? AppColors.onSurfaceVariant
                            : AppColors.flame,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
              if (isAdmin)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.flameSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'Root',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.flame,
                    ),
                  ),
                ),
            ],
          ),
        ),

        // Workspace Context Card
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Material(
            color: AppColors.surfaceLow,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: isAdmin ? () => context.go('/admin/stores') : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.store_mall_directory_outlined,
                      size: 18,
                      color: AppColors.navyPrimary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAdmin
                                ? 'CHI NHÁNH KHO / HỆ THỐNG'
                                : 'CHI NHÁNH KHO',
                            style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.outline,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            hubName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.unfold_more_rounded,
                      size: 16,
                      color: AppColors.outline,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        // Navigation Items
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
            children: [
              if (isAdmin && inAdminRoute) ...[
                for (final group in adminGroups) ...[
                  _sectionHeader(group.header),
                  for (final item in group.items) ...[
                    _SidebarNavItem(
                      icon: item.icon,
                      label: item.label,
                      isActive: currentPath == item.path ||
                          (item.path != '/admin/dashboard' &&
                              currentPath.startsWith(item.path)) ||
                          (item.path == '/admin/dashboard' &&
                              currentPath == '/admin'),
                      badgeText: item.badgeText,
                      badgeBg: item.badgeBg,
                      badgeFg: item.badgeFg,
                      isUrgent: item.isUrgentDot,
                      onTap: () => context.go(item.path),
                    ),
                    const SizedBox(height: 3),
                  ],
                  const SizedBox(height: 10),
                ],
              ] else ...[
                _sectionHeader('NGHIỆP VỤ BÁN HÀNG'),
                for (final item in sellerNavItems) ...[
                  _SidebarNavItem(
                    icon: item.icon,
                    label: item.label,
                    isActive: currentPath == item.path ||
                        (item.path == '/seller/dashboard' &&
                            currentPath == '/seller') ||
                        (item.path != '/seller/dashboard' &&
                            currentPath.startsWith(item.path)),
                    badgeText:
                        item.badgeCount != null ? '${item.badgeCount}' : null,
                    badgeBg: item.badgeBg,
                    badgeFg: item.badgeFg,
                    onTap: () => context.go(item.path),
                  ),
                  const SizedBox(height: 4),
                ],
                const SizedBox(height: 14),
                _sectionHeader('CỬA HÀNG & TRẢI NGHIỆM'),
                _SidebarNavItem(
                  icon: Icons.storefront_outlined,
                  label: 'Xem trang Khách hàng',
                  isActive: false,
                  onTap: () => context.go('/'),
                ),
              ],
            ],
          ),
        ),

        if (isAdmin)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: AppColors.surfaceLow,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.line),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.circle,
                        size: 8,
                        color: AppColors.navyPrimary,
                      ),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Bảo Mật Firestore Rules',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navyPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Audit Logging: Bắt buộc • RBAC Phân cấp',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: AppColors.onSurfaceVariant,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ),

        // Footer User Card
        Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.line)),
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              color: AppColors.surfaceLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 17,
                  backgroundColor: AppColors.navyPrimary,
                  child: Text(
                    initial,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.onSurface,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        isAdmin ? 'Super Admin' : 'Seller Manager',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isAdmin
                              ? AppColors.flame
                              : AppColors.onSurfaceVariant,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Đăng xuất',
                  visualDensity: VisualDensity.compact,
                  onPressed: () async {
                    await ref.read(firebaseAuthProvider).signOut();
                    if (context.mounted) context.go('/login');
                  },
                  icon: const Icon(
                    Icons.logout_rounded,
                    size: 18,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionHeader(String title) => Padding(
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
        child: Text(
          title,
          style: const TextStyle(
            color: AppColors.outline,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.7,
          ),
        ),
      );
}

class _AccessDeniedView extends StatelessWidget {
  const _AccessDeniedView({
    required this.circleBg,
    required this.iconColor,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.buttonIcon,
    required this.buttonLabel,
    required this.onPressed,
  });

  final Color circleBg;
  final Color iconColor;
  final IconData icon;
  final String title;
  final String subtitle;
  final IconData buttonIcon;
  final String buttonLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 460),
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.line),
              boxShadow: AppTokens.cardShadows,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: circleBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 48, color: iconColor),
                ),
                const SizedBox(height: 18),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 22),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.navyPrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 13,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: Icon(buttonIcon, size: 18),
                  label: Text(
                    buttonLabel,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  onPressed: onPressed,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SidebarNavItem extends StatelessWidget {
  const _SidebarNavItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
    this.badgeText,
    this.badgeBg,
    this.badgeFg,
    this.isUrgent = false,
  });

  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  final String? badgeText;
  final Color? badgeBg;
  final Color? badgeFg;
  final bool isUrgent;

  @override
  Widget build(BuildContext context) {
    final activeBg = isUrgent ? AppColors.crimson : AppColors.navyPrimary;
    final inactiveIconColor =
        isUrgent ? AppColors.flame : AppColors.onSurfaceVariant;
    final inactiveTextColor =
        isUrgent ? AppColors.flame : AppColors.onSurface;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: () {
          final scaffold = Scaffold.maybeOf(context);
          if (scaffold?.isDrawerOpen ?? false) {
            scaffold!.closeDrawer();
          }
          onTap();
        },
        borderRadius: BorderRadius.circular(10),
        hoverColor: AppColors.surfaceLow,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            gradient: isActive
                ? LinearGradient(
                    colors: isUrgent
                        ? const [AppColors.crimson, AppColors.onCrimsonBg]
                        : const [AppColors.navyPrimary, AppColors.brand700],
                  )
                : null,
            color: isActive ? null : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: activeBg.withValues(alpha: 0.22),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: isActive ? Colors.white : inactiveIconColor,
                size: 19,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isActive ? Colors.white : inactiveTextColor,
                    fontSize: 13.5,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ),
              if (badgeText != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: isActive
                        ? Colors.white.withValues(alpha: 0.22)
                        : (badgeBg ?? AppColors.surfaceContainer),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badgeText!,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: isActive
                          ? Colors.white
                          : (badgeFg ?? AppColors.navyPrimary),
                    ),
                  ),
                ),
              ] else if (isUrgent && !isActive) ...[
                const SizedBox(width: 6),
                Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: AppColors.flame,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
