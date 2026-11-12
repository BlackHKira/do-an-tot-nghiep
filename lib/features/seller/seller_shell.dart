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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(firebaseAuthProvider);
    final currentUid = auth.currentUser?.uid ?? '';
    final profileAsync = ref.watch(userProfileProvider(currentUid));
    final currentPath = GoRouterState.of(context).matchedLocation;

    final profile = profileAsync.value;
    final isLoading = profileAsync.isLoading;
    final isNarrow = MediaQuery.of(context).size.width < 900;

    // 1. Trạng thái đang tải thông tin tài khoản
    if (isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFF0F172A),
        body: Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
      );
    }

    // 2. Chặn Customer tuyệt đối không cho vào Kênh Người bán / Quản trị
    if (profile == null || profile.role == UserRole.customer) {
      return Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    color: Color(0xFFFEE2E2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.block_rounded, size: 52, color: Color(0xFFDC2626)),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Truy cập bị từ chối',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Tài khoản của bạn là Khách hàng (Customer).\nPhân hệ này chỉ dành cho Người bán (Seller) hoặc Quản trị viên (Admin).',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: Color(0xFF64748B), height: 1.5),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.brand600,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(Icons.home_rounded, size: 18),
                  label: const Text('Về trang chủ Cửa hàng'),
                  onPressed: () => context.go('/'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final isAdmin = profile.role == UserRole.admin;

    // 3. Chặn Seller truy cập các route Quản trị viên (/admin/*)
    if (currentPath.startsWith('/admin') && !isAdmin) {
      return Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    color: Color(0xFFFEF3C7),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.admin_panel_settings_rounded, size: 52, color: Color(0xFFD97706)),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Khu vực Quản trị viên (Admin)',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Bạn đang đăng nhập quyền Người bán (Seller).\nChức năng quản trị này chỉ dành riêng cho Admin.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: Color(0xFF64748B), height: 1.5),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.brand600,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(Icons.storefront_rounded, size: 18),
                  label: const Text('Về Kênh Người bán'),
                  onPressed: () => context.go('/seller/dashboard'),
                ),
              ],
            ),
          ),
        ),
      );
    }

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
                    Text(
                      isAdmin ? 'Kênh Quản Trị' : 'Kênh Người Bán',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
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
                child: _buildSidebarContent(context, ref, currentPath, profileAsync),
              )
            : null,
        body: Row(
          children: [
            if (!isNarrow)
              SizedBox(
                width: 260,
                child: Material(
                  color: const Color(0xFF0F172A),
                  elevation: 4,
                  child: _buildSidebarContent(
                    context,
                    ref,
                    currentPath,
                    profileAsync,
                  ),
                ),
              ),
            Expanded(
              child: child,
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
    AsyncValue<UserProfile?> profileAsync,
  ) {
    final profile = profileAsync.value;
    final isAdmin = profile?.role == UserRole.admin;
    final displayName = profile?.displayName.isNotEmpty == true
        ? profile!.displayName
        : (isAdmin ? 'Quản trị viên' : 'Người bán');
    final email = profile?.email ?? '';

    return Column(
      children: [
        // Header Sidebar
        Container(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          decoration: const BoxDecoration(
            border: Border(
              bottom: BorderSide(color: Color(0xFF1E293B), width: 1),
            ),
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
                      color: (isAdmin ? const Color(0xFF8B5CF6) : AppColors.brand600).withValues(alpha: 0.3),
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
                isActive: currentPath == '/seller/dashboard' ||
                    currentPath == '/admin/dashboard' ||
                    currentPath == '/seller' ||
                    currentPath == '/admin',
                onTap: () =>
                    context.go(isAdmin ? '/admin/dashboard' : '/seller/dashboard'),
              ),
              const SizedBox(height: 12),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Text(
                  'VẬN HÀNH BÁN HÀNG',
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              _SidebarNavItem(
                icon: Icons.receipt_long_rounded,
                label: 'Quản lý Đơn hàng',
                isActive: currentPath.startsWith('/seller/orders'),
                onTap: () => context.go('/seller/orders'),
              ),
              const SizedBox(height: 6),
              _SidebarNavItem(
                icon: Icons.inventory_2_rounded,
                label: 'Quản lý Sản phẩm',
                isActive: currentPath.startsWith('/seller/products'),
                onTap: () => context.go('/seller/products'),
              ),
              const SizedBox(height: 6),
              _SidebarNavItem(
                icon: Icons.warehouse_rounded,
                label: 'Quản lý Tồn kho',
                isActive: currentPath.startsWith('/seller/inventory'),
                onTap: () => context.go('/seller/inventory'),
              ),
              const SizedBox(height: 6),
              _SidebarNavItem(
                icon: Icons.monetization_on_rounded,
                label: 'Quản lý Doanh thu',
                isActive: currentPath.startsWith('/seller/revenue'),
                onTap: () => context.go('/seller/revenue'),
              ),

              // CÁC NHÓM QUYỀN SYSTEM ADMIN (§6.1)
              if (isAdmin) ...[
                const SizedBox(height: 20),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Row(
                    children: [
                      Text(
                        'QUẢN TRỊ HỆ THỐNG',
                        style: TextStyle(
                          color: Color(0xFF38BDF8),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
                _SidebarNavItem(
                  icon: Icons.manage_accounts_rounded,
                  label: 'Người dùng & Hồ sơ 360°',
                  isActive: currentPath.startsWith('/admin/users'),
                  onTap: () => context.go('/admin/users'),
                ),
                const SizedBox(height: 6),
                _SidebarNavItem(
                  icon: Icons.category_rounded,
                  label: 'Danh mục Sản phẩm',
                  isActive: currentPath.startsWith('/admin/categories'),
                  onTap: () => context.go('/admin/categories'),
                ),
                const SizedBox(height: 6),
                _SidebarNavItem(
                  icon: Icons.receipt_long_rounded,
                  label: 'Hoá đơn VAT & Kế toán',
                  isActive: currentPath.startsWith('/admin/invoices'),
                  onTap: () => context.go('/admin/invoices'),
                ),
                const SizedBox(height: 6),
                _SidebarNavItem(
                  icon: Icons.store_mall_directory_rounded,
                  label: 'Quản lý Cửa hàng',
                  isActive: currentPath.startsWith('/admin/stores'),
                  onTap: () => context.go('/admin/stores'),
                ),
                const SizedBox(height: 6),
                _SidebarNavItem(
                  icon: Icons.gavel_rounded,
                  label: 'Can thiệp Break-Glass',
                  isActive: currentPath.startsWith('/admin/break-glass'),
                  onTap: () => context.go('/admin/break-glass'),
                ),
                const SizedBox(height: 6),
                _SidebarNavItem(
                  icon: Icons.post_add_rounded,
                  label: 'Tuyển dụng & Nội dung',
                  isActive: currentPath.startsWith('/admin/content'),
                  onTap: () => context.go('/admin/content'),
                ),
                const SizedBox(height: 6),
                _SidebarNavItem(
                  icon: Icons.tune_rounded,
                  label: 'Cấu hình Hệ thống & VietQR',
                  isActive: currentPath.startsWith('/admin/settings'),
                  onTap: () => context.go('/admin/settings'),
                ),
                const SizedBox(height: 6),
                _SidebarNavItem(
                  icon: Icons.history_edu_rounded,
                  label: 'Nhật ký Audit Log',
                  isActive: currentPath.startsWith('/admin/audit-logs'),
                  onTap: () => context.go('/admin/audit-logs'),
                ),
              ],

              const SizedBox(height: 20),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Text(
                  'CỬA HÀNG',
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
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
            border: Border(
              top: BorderSide(color: Color(0xFF1E293B), width: 1),
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: isAdmin ? const Color(0xFF4338CA) : const Color(0xFF334155),
                    child: Text(
                      displayName.isNotEmpty ? displayName[0].toUpperCase() : (isAdmin ? 'A' : 'S'),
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
                          style: const TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 11,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Container(
                          margin: const EdgeInsets.only(top: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: isAdmin
                                ? const Color(0xFF8B5CF6).withValues(alpha: 0.2)
                                : (profile?.role == UserRole.seller
                                    ? const Color(0xFF10B981).withValues(alpha: 0.2)
                                    : const Color(0xFF64748B).withValues(alpha: 0.2)),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: isAdmin
                                  ? const Color(0xFFA78BFA).withValues(alpha: 0.5)
                                  : (profile?.role == UserRole.seller
                                      ? const Color(0xFF34D399).withValues(alpha: 0.5)
                                      : const Color(0xFF94A3B8).withValues(alpha: 0.5)),
                            ),
                          ),
                          child: Text(
                            isAdmin
                                ? 'QUẢN TRỊ VIÊN'
                                : (profile?.role == UserRole.seller ? 'NGƯỜI BÁN' : 'KHÁCH HÀNG'),
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: isAdmin
                                  ? const Color(0xFFC4B5FD)
                                  : (profile?.role == UserRole.seller
                                      ? const Color(0xFFA7F3D0)
                                      : const Color(0xFFCBD5E1)),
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
                    shape: RoundedRectangleBorder(
                       borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () async {
                    await ref.read(firebaseAuthProvider).signOut();
                    if (context.mounted) {
                      context.go('/login');
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ],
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
        onTap: onTap,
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
              Icon(
                icon,
                color: isActive ? Colors.white : const Color(0xFF94A3B8),
                size: 20,
              ),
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
