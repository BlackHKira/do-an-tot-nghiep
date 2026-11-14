// lib/features/seller/seller_shell.dart
// Khung layout chung (Shell) cho Phân hệ Người bán (Seller Panel).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/firebase_providers.dart';
import '../../core/theme.dart';
import '../../models/user_profile.dart';
import '../catalog/catalog_providers.dart';

class SellerShell extends ConsumerWidget {
  const SellerShell({
    super.key,
    required this.child,
  });

  final Widget child;

  static const _sellerNavItems = <({IconData icon, String label, String path})>[
    (icon: Icons.receipt_long_rounded, label: 'Quản lý Đơn hàng', path: '/seller/orders'),
    (icon: Icons.inventory_2_rounded, label: 'Quản lý Sản phẩm', path: '/seller/products'),
    (icon: Icons.warehouse_rounded, label: 'Quản lý Tồn kho', path: '/seller/inventory'),
    (icon: Icons.monetization_on_rounded, label: 'Quản lý Doanh thu', path: '/seller/revenue'),
  ];

  static const _adminNavItems = <({IconData icon, String label, String path})>[
    (icon: Icons.manage_accounts_rounded, label: 'Người dùng & Hồ sơ 360°', path: '/admin/users'),
    (icon: Icons.category_rounded, label: 'Danh mục Sản phẩm', path: '/admin/categories'),
    (icon: Icons.receipt_long_rounded, label: 'Hoá đơn VAT & Kế toán', path: '/admin/invoices'),
    (icon: Icons.store_mall_directory_rounded, label: 'Quản lý Cửa hàng', path: '/admin/stores'),
    (icon: Icons.gavel_rounded, label: 'Can thiệp Break-Glass', path: '/admin/break-glass'),
    (icon: Icons.post_add_rounded, label: 'Tuyển dụng & Nội dung', path: '/admin/content'),
    (icon: Icons.tune_rounded, label: 'Cấu hình Hệ thống & VietQR', path: '/admin/settings'),
    (icon: Icons.history_edu_rounded, label: 'Nhật ký Audit Log', path: '/admin/audit-logs'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUid = ref.watch(firebaseAuthProvider).currentUser?.uid ?? '';
    final profileAsync = ref.watch(userProfileProvider(currentUid));
    final currentPath = GoRouterState.of(context).matchedLocation;

    final profile = profileAsync.value;
    final isNarrow = MediaQuery.of(context).size.width < 900;

    if (profileAsync.isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFF0F172A),
        body: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }

    if (profile == null || profile.role == UserRole.customer) {
      return _AccessDeniedView(
        circleBg: const Color(0xFFFEE2E2),
        iconColor: const Color(0xFFDC2626),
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
        circleBg: const Color(0xFFFEF3C7),
        iconColor: const Color(0xFFD97706),
        icon: Icons.admin_panel_settings_rounded,
        title: 'Khu vực Quản trị viên (Admin)',
        subtitle:
            'Bạn đang đăng nhập quyền Người bán (Seller).\nChức năng quản trị này chỉ dành riêng cho Admin.',
        buttonIcon: Icons.storefront_rounded,
        buttonLabel: 'Về Kênh Người bán',
        onPressed: () => context.go('/seller/dashboard'),
      );
    }

    final sidebar = _buildSidebarContent(context, ref, currentPath, profile);

    return SelectionArea(
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: isNarrow
            ? AppBar(
                backgroundColor: const Color(0xFF0F172A),
                foregroundColor: Colors.white,
                title: Row(
                  children: [
                    Icon(
                      isAdmin ? Icons.admin_panel_settings_rounded : Icons.storefront,
                      color: isAdmin ? const Color(0xFF8B5CF6) : AppColors.brand600,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        isAdmin ? 'Kênh Quản Trị' : 'Kênh Người Bán',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                      ),
                    ),
                  ],
                ),
                actions: [
                  IconButton(
                    tooltip: 'Về trang Cửa hàng',
                    icon: const Icon(Icons.store, color: Colors.white70),
                    onPressed: () => context.go('/'),
                  ),
                ],
              )
            : null,
        drawer: isNarrow
            ? Drawer(
                backgroundColor: const Color(0xFF0F172A),
                child: SafeArea(child: sidebar),
              )
            : null,
        bottomNavigationBar: isNarrow
            ? _buildBottomNav(context, currentPath, isAdmin)
            : null,
        body: Row(
          children: [
            if (!isNarrow)
              SizedBox(
                width: 260,
                child: Material(
                  color: const Color(0xFF0F172A),
                  elevation: 4,
                  child: sidebar,
                ),
              ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNav(
    BuildContext context,
    String currentPath,
    bool isAdmin,
  ) {
    final items = <({
      IconData icon,
      IconData selectedIcon,
      String label,
      String path,
    })>[
      (
        icon: Icons.dashboard_outlined,
        selectedIcon: Icons.dashboard_rounded,
        label: 'Tổng quan',
        path: isAdmin ? '/admin/dashboard' : '/seller/dashboard',
      ),
      (
        icon: Icons.receipt_long_outlined,
        selectedIcon: Icons.receipt_long_rounded,
        label: 'Đơn hàng',
        path: '/seller/orders',
      ),
      (
        icon: Icons.inventory_2_outlined,
        selectedIcon: Icons.inventory_2_rounded,
        label: 'Sản phẩm',
        path: '/seller/products',
      ),
      (
        icon: Icons.warehouse_outlined,
        selectedIcon: Icons.warehouse_rounded,
        label: 'Tồn kho',
        path: '/seller/inventory',
      ),
      (
        icon: Icons.monetization_on_outlined,
        selectedIcon: Icons.monetization_on_rounded,
        label: 'Doanh thu',
        path: '/seller/revenue',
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

    final accentColor = isAdmin ? const Color(0xFF6366F1) : AppColors.brand600;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: SafeArea(
        top: false,
        child: NavigationBar(
          height: 64,
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          indicatorColor: matchedIndex == null
              ? Colors.transparent
              : accentColor.withValues(alpha: 0.14),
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
                icon: Icon(items[i].icon, color: const Color(0xFF64748B)),
                selectedIcon: Icon(
                  items[i].selectedIcon,
                  color: matchedIndex == i ? accentColor : const Color(0xFF64748B),
                ),
                label: items[i].label,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSidebarContent(
    BuildContext context,
    WidgetRef ref,
    String currentPath,
    UserProfile profile,
  ) {
    final isAdmin = profile.role == UserRole.admin;
    final displayName = profile.displayName.isNotEmpty
        ? profile.displayName
        : (isAdmin ? 'Quản trị viên' : 'Người bán');
    final email = profile.email;

    final roleBadge = switch (profile.role) {
      UserRole.admin => (
          label: 'QUẢN TRỊ VIÊN',
          bg: const Color(0xFF8B5CF6).withValues(alpha: 0.2),
          border: const Color(0xFFA78BFA).withValues(alpha: 0.5),
          fg: const Color(0xFFC4B5FD),
        ),
      UserRole.seller => (
          label: 'NGƯỜI BÁN',
          bg: const Color(0xFF10B981).withValues(alpha: 0.2),
          border: const Color(0xFF34D399).withValues(alpha: 0.5),
          fg: const Color(0xFFA7F3D0),
        ),
      UserRole.customer => (
          label: 'KHÁCH HÀNG',
          bg: const Color(0xFF64748B).withValues(alpha: 0.2),
          border: const Color(0xFF94A3B8).withValues(alpha: 0.5),
          fg: const Color(0xFFCBD5E1),
        ),
    };

    const isDashboardPaths = ['/seller/dashboard', '/admin/dashboard', '/seller', '/admin'];

    return Column(
      children: [
        // Header Sidebar
        Container(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Color(0xFF1E293B), width: 1)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isAdmin
                        ? [const Color(0xFF6366F1), const Color(0xFF8B5CF6)]
                        : [AppColors.brand600, const Color(0xFF2563EB)],
                  ),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: (isAdmin ? const Color(0xFF8B5CF6) : AppColors.brand600)
                          .withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(
                  isAdmin ? Icons.admin_panel_settings_rounded : Icons.storefront_rounded,
                  color: Colors.white,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAdmin ? 'DHH Admin' : 'DHH Seller',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        letterSpacing: -0.5,
                      ),
                    ),
                    Text(
                      isAdmin ? 'Hệ thống quản trị' : 'Hệ thống quản lý',
                      style: const TextStyle(
                        color: Color(0xFF94A3B8),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Navigation Items
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
            children: [
              _SidebarNavItem(
                icon: Icons.dashboard_rounded,
                label: 'Tổng quan Dashboard',
                isActive: isDashboardPaths.contains(currentPath),
                onTap: () => context.go(isAdmin ? '/admin/dashboard' : '/seller/dashboard'),
              ),
              const SizedBox(height: 12),
              _sectionHeader('VẬN HÀNH BÁN HÀNG', const Color(0xFF64748B)),
              for (int i = 0; i < _sellerNavItems.length; i++) ...[
                if (i > 0) const SizedBox(height: 6),
                _SidebarNavItem(
                  icon: _sellerNavItems[i].icon,
                  label: _sellerNavItems[i].label,
                  isActive: currentPath.startsWith(_sellerNavItems[i].path),
                  onTap: () => context.go(_sellerNavItems[i].path),
                ),
              ],
              if (isAdmin) ...[
                const SizedBox(height: 20),
                _sectionHeader('QUẢN TRỊ HỆ THỐNG', const Color(0xFF38BDF8)),
                for (int i = 0; i < _adminNavItems.length; i++) ...[
                  if (i > 0) const SizedBox(height: 6),
                  _SidebarNavItem(
                    icon: _adminNavItems[i].icon,
                    label: _adminNavItems[i].label,
                    isActive: currentPath.startsWith(_adminNavItems[i].path),
                    onTap: () => context.go(_adminNavItems[i].path),
                  ),
                ],
              ],
              const SizedBox(height: 20),
              _sectionHeader('CỬA HÀNG', const Color(0xFF64748B)),
              _SidebarNavItem(
                icon: Icons.store_mall_directory_rounded,
                label: 'Xem trang Khách hàng',
                isActive: false,
                onTap: () => context.go('/'),
              ),
            ],
          ),
        ),

        // User Info & Sign Out Footer
        Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: Color(0xFF1E293B), width: 1)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor:
                        isAdmin ? const Color(0xFF4338CA) : const Color(0xFF334155),
                    child: Text(
                      displayName.isNotEmpty
                          ? displayName[0].toUpperCase()
                          : (isAdmin ? 'A' : 'S'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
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
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          email.isNotEmpty ? email : (isAdmin ? 'Admin' : 'Người bán'),
                          style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Container(
                          margin: const EdgeInsets.only(top: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: roleBadge.bg,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: roleBadge.border),
                          ),
                          child: Text(
                            roleBadge.label,
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: roleBadge.fg,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.logout_rounded, size: 16),
                  label: const Text('Đăng xuất'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFEF4444),
                    side: const BorderSide(color: Color(0xFF334155)),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    textStyle: const TextStyle(fontSize: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: () async {
                    await ref.read(firebaseAuthProvider).signOut();
                    if (context.mounted) context.go('/login');
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _sectionHeader(String title, Color color) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Text(
          title,
          style: TextStyle(
            color: color,
            fontSize: 11,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.8,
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
      backgroundColor: const Color(0xFFF8FAFC),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: circleBg, shape: BoxShape.circle),
                child: Icon(icon, size: 52, color: iconColor),
              ),
              const SizedBox(height: 20),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, color: Color(0xFF64748B), height: 1.5),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.brand600,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                icon: Icon(buttonIcon, size: 18),
                label: Text(buttonLabel),
                onPressed: onPressed,
              ),
            ],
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
  });

  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: () {
          final scaffold = Scaffold.maybeOf(context);
          if (scaffold?.isDrawerOpen ?? false) {
            scaffold!.closeDrawer();
          }
          onTap();
        },
        borderRadius: BorderRadius.circular(8),
        splashColor: AppColors.brand600.withValues(alpha: 0.1),
        hoverColor: const Color(0xFF1E293B),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: isActive ? AppColors.brand600 : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: AppColors.brand600.withValues(alpha: 0.3),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              Icon(icon, color: isActive ? Colors.white : const Color(0xFF94A3B8), size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: isActive ? Colors.white : const Color(0xFFCBD5E1),
                    fontSize: 14,
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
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
