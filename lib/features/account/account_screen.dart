// lib/features/account/account_screen.dart
// Màn hình Trang cá nhân của tôi — Hiển thị thông tin người dùng,
// các menu thao tác nhanh (Đơn hàng, Giỏ hàng, Thông tin cửa hàng) và Đăng xuất.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/firebase_providers.dart';
import '../../core/theme.dart';
import '../../models/user_profile.dart';
import '../cart/cart_controller.dart';
import '../catalog/catalog_providers.dart';
import '../orders/order_providers.dart';
import '../shell/web_footer.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  Future<void> _handleSignOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Đăng xuất tài khoản'),
        content: const Text('Bạn có chắc chắn muốn đăng xuất khỏi tài khoản không?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Huỷ'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFB91C1C),
              foregroundColor: Colors.white,
            ),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(firebaseAuthProvider).signOut();
      if (context.mounted) {
        context.go('/login');
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;
    final profileAsync = user != null ? ref.watch(userProfileProvider(user.uid)) : null;
    final myOrdersAsync = ref.watch(myOrdersProvider);
    final cartCount = ref.watch(cartCountProvider);
    final storeSettings = ref.watch(storeSettingsProvider).value;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Tài khoản của tôi'),
        elevation: 0.5,
      ),
      body: ListView(
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                child: Column(
                  children: [
                    // Profile Header Card
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x04000000),
                            blurRadius: 8,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [Color(0xFF2563EB), Color(0xFF38BDF8)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              (user?.email?.isNotEmpty ?? false)
                                  ? user!.email![0].toUpperCase()
                                  : 'U',
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                profileAsync?.when(
                                      loading: () => const Text('Đang tải...'),
                                      error: (_, __) => Text(user?.email ?? 'Người dùng'),
                                      data: (p) => Text(
                                        (p?.displayName.isNotEmpty ?? false)
                                            ? p!.displayName
                                            : (user?.email ?? 'Người dùng'),
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF0F172A),
                                        ),
                                      ),
                                    ) ??
                                    Text(user?.email ?? 'Chưa đăng nhập'),
                                const SizedBox(height: 4),
                                Text(
                                  user?.email ?? '',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEFF6FF),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: const Color(0xFFBFDBFE)),
                                  ),
                                  child: Text(
                                    profileAsync?.value?.role == UserRole.admin
                                        ? 'Quản trị viên'
                                        : profileAsync?.value?.role == UserRole.seller
                                            ? 'Người bán hàng'
                                            : 'Khách hàng thân thiết',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.brand600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    // Navigation Menu Card
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        children: [
                          _buildMenuItem(
                            icon: Icons.receipt_long_outlined,
                            iconColor: const Color(0xFF2563EB),
                            title: 'Đơn hàng của tôi',
                            subtitle: 'Theo dõi tiến trình và lịch sử mua hàng',
                            badge: myOrdersAsync.maybeWhen(
                              data: (orders) => orders.isNotEmpty
                                  ? '${orders.length} đơn'
                                  : null,
                              orElse: () => null,
                            ),
                            onTap: () => context.push('/orders'),
                          ),
                          const Divider(height: 1, indent: 60),
                          _buildMenuItem(
                            icon: Icons.shopping_cart_outlined,
                            iconColor: const Color(0xFF0D9488),
                            title: 'Giỏ hàng của tôi',
                            subtitle: 'Xem và quản lý các sản phẩm đã lưu',
                            badge: cartCount > 0 ? '$cartCount món' : null,
                            onTap: () => context.push('/cart'),
                          ),
                          if (profileAsync?.value?.role == UserRole.seller ||
                              profileAsync?.value?.role == UserRole.admin) ...[
                            const Divider(height: 1, indent: 60),
                            _buildMenuItem(
                              icon: Icons.storefront_rounded,
                              iconColor: AppColors.brand600,
                              title: 'Kênh Người Bán',
                              subtitle: 'Quản lý đơn hàng, danh mục sản phẩm và kho',
                              onTap: () => context.go('/seller/orders'),
                            ),
                          ],
                          const Divider(height: 1, indent: 60),
                          _buildMenuItem(
                            icon: Icons.storefront_outlined,
                            iconColor: const Color(0xFF7C3AED),
                            title: 'Cửa hàng DHHShop',
                            subtitle: 'Tiếp tục xem và mua sắm linh kiện điện tử',
                            onTap: () => context.go('/'),
                          ),
                          if (storeSettings != null && storeSettings.hasInfo) ...[
                            const Divider(height: 1, indent: 60),
                            _buildMenuItem(
                              icon: Icons.support_agent_outlined,
                              iconColor: const Color(0xFFEA580C),
                              title: 'Hotline & Hỗ trợ kỹ thuật',
                              subtitle: storeSettings.phone.isNotEmpty
                                  ? 'Hotline: ${storeSettings.phone}'
                                  : 'Hỗ trợ khách hàng 24/7',
                              onTap: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Liên hệ hotline: ${storeSettings.phone} - ${storeSettings.address}'),
                                  ),
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    // Logout Card
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: _buildMenuItem(
                        icon: Icons.logout_rounded,
                        iconColor: const Color(0xFFDC2626),
                        title: 'Đăng xuất',
                        titleColor: const Color(0xFFDC2626),
                        subtitle: 'Đăng xuất khỏi phiên làm việc trên thiết bị này',
                        onTap: () => _handleSignOut(context, ref),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 40),
          const WebFooter(),
        ],
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
    Color? titleColor,
    String? badge,
  }) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: iconColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor, size: 22),
      ),
      title: Row(
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: titleColor ?? const Color(0xFF0F172A),
            ),
          ),
          if (badge != null) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                badge,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.brand600,
                ),
              ),
            ),
          ],
        ],
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
      ),
      trailing: const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
    );
  }
}
