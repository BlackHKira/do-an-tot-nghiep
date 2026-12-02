part of 'seller_shell.dart';

extension _SellerShellSections on _SellerShellState {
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
