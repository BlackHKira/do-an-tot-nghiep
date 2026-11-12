// lib/features/account/account_screen.dart
// Màn hình Trang cá nhân của tôi — Hiển thị & cập nhật thông tin người dùng,
// quản lý Sổ địa chỉ nhận hàng (users/{uid}/addresses), các menu thao tác nhanh và Đăng xuất.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/customer_tier.dart';
import '../../core/firebase_providers.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/user_profile.dart';
import '../cart/cart_controller.dart';
import '../catalog/catalog_providers.dart';
import '../orders/order_providers.dart';
import '../shell/web_footer.dart';

/// Địa chỉ nhận hàng trong sổ địa chỉ `users/{uid}/addresses/{addrId}`.
class SavedAddress {
  const SavedAddress({
    required this.id,
    required this.label,
    required this.receiverName,
    required this.phone,
    required this.addressLine,
    required this.district,
    required this.city,
    this.isDefault = false,
  });

  final String id;
  final String label;
  final String receiverName;
  final String phone;
  final String addressLine;
  final String district;
  final String city;
  final bool isDefault;

  String get fullAddress => [
        if (addressLine.isNotEmpty) addressLine,
        if (district.isNotEmpty) district,
        if (city.isNotEmpty) city,
      ].join(', ');

  factory SavedAddress.fromFirestore(String id, Map<String, dynamic> data) {
    return SavedAddress(
      id: id,
      label: data['label'] as String? ?? 'Nhà riêng',
      receiverName: data['receiver_name'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
      addressLine: data['address_line'] as String? ?? '',
      district: data['district'] as String? ?? '',
      city: data['city'] as String? ?? '',
      isDefault: data['is_default'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'label': label.trim().isEmpty ? 'Nhà riêng' : label.trim(),
        'receiver_name': receiverName.trim(),
        'phone': phone.trim(),
        'address_line': addressLine.trim(),
        'district': district.trim(),
        'city': city.trim(),
        'is_default': isDefault,
        'updated_at': FieldValue.serverTimestamp(),
      };
}

/// Stream danh sách địa chỉ đã lưu của người dùng hiện tại.
final userAddressesProvider =
    StreamProvider.family<List<SavedAddress>, String>((ref, uid) {
  if (uid.isEmpty) return Stream.value(const <SavedAddress>[]);
  return ref
      .watch(firestoreProvider)
      .collection('users')
      .doc(uid)
      .collection('addresses')
      .snapshots()
      .map((snap) {
    final list = snap.docs
        .map((d) => SavedAddress.fromFirestore(d.id, d.data()))
        .toList();
    list.sort((a, b) {
      if (a.isDefault != b.isDefault) return a.isDefault ? -1 : 1;
      return a.label.compareTo(b.label);
    });
    return list;
  });
});

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  Future<void> _handleSignOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Đăng xuất tài khoản'),
        content:
            const Text('Bạn có chắc chắn muốn đăng xuất khỏi tài khoản không?'),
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

  Future<void> _openEditProfileDialog(
    BuildContext context,
    WidgetRef ref, {
    required String uid,
    required UserProfile? profile,
    required String fallbackEmail,
  }) async {
    final nameCtrl = TextEditingController(text: profile?.displayName ?? '');
    final phoneCtrl = TextEditingController(text: profile?.phone ?? '');
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cập nhật thông tin cá nhân'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: profile?.email.isNotEmpty == true
                      ? profile!.email
                      : fallbackEmail,
                  enabled: false,
                  decoration: const InputDecoration(
                    labelText: 'Email đăng nhập',
                    prefixIcon: Icon(Icons.email_outlined, size: 20),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Họ và tên hiển thị *',
                    hintText: 'Nhập họ và tên của bạn...',
                    prefixIcon: Icon(Icons.person_outline, size: 20),
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Vui lòng nhập họ và tên'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Số điện thoại liên hệ',
                    hintText: 'VD: 0987654321',
                    prefixIcon: Icon(Icons.phone_outlined, size: 20),
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Huỷ'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.brand600,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              try {
                final db = ref.read(firestoreProvider);
                final userRef = db.collection('users').doc(uid);
                final doc = await userRef.get();
                if (doc.exists) {
                  await userRef.update({
                    'display_name': nameCtrl.text.trim(),
                    'phone': phoneCtrl.text.trim(),
                    'updated_at': FieldValue.serverTimestamp(),
                  });
                } else {
                  await userRef.set({
                    'email': fallbackEmail,
                    'role': 'customer',
                    'is_active': true,
                    'display_name': nameCtrl.text.trim(),
                    'phone': phoneCtrl.text.trim(),
                    'created_at': FieldValue.serverTimestamp(),
                  });
                }
                ref.invalidate(userProfileProvider(uid));
                if (ctx.mounted) Navigator.pop(ctx, true);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(
                      content: Text('Lỗi lưu hồ sơ: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            child: const Text('Lưu thay đổi'),
          ),
        ],
      ),
    );

    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã cập nhật thông tin cá nhân thành công!'),
          backgroundColor: Color(0xFF16A34A),
        ),
      );
    }
  }

  void _openAddressBookDialog(
    BuildContext context,
    WidgetRef ref, {
    required String uid,
    required UserProfile? profile,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => _AddressBookDialog(uid: uid, profile: profile),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;
    final uid = user?.uid ?? '';
    final profileAsync =
        uid.isNotEmpty ? ref.watch(userProfileProvider(uid)) : null;
    final addressesAsync =
        uid.isNotEmpty ? ref.watch(userAddressesProvider(uid)) : null;
    final myOrdersAsync = ref.watch(myOrdersProvider);
    final cartCount = ref.watch(cartCountProvider);
    final storeSettings = ref.watch(storeSettingsProvider).value;

    final profile = profileAsync?.value;
    final addresses = addressesAsync?.value ?? const <SavedAddress>[];
    final loyalty = ref.watch(currentCustomerLoyaltyProvider);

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
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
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
                        crossAxisAlignment: CrossAxisAlignment.start,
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
                              (profile?.displayName.isNotEmpty ?? false)
                                  ? profile!.displayName[0].toUpperCase()
                                  : ((user?.email?.isNotEmpty ?? false)
                                      ? user!.email![0].toUpperCase()
                                      : 'U'),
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
                                      error: (_, __) =>
                                          Text(user?.email ?? 'Người dùng'),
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
                                if (profile != null &&
                                    profile.phone.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    'SĐT: ${profile.phone}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF475569),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEFF6FF),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                            color: const Color(0xFFBFDBFE)),
                                      ),
                                      child: Text(
                                        profile?.role == UserRole.admin
                                            ? 'Quản trị viên'
                                            : profile?.role == UserRole.seller
                                                ? 'Người bán hàng'
                                                : 'Khách hàng',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.brand600,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: loyalty.currentTier.bgColor,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                            color:
                                                loyalty.currentTier.borderColor),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            loyalty.currentTier.badgeIcon,
                                            size: 13,
                                            color: loyalty.currentTier.color,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            loyalty.currentTier.label,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                              color: loyalty.currentTier.color,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          if (user != null)
                            OutlinedButton.icon(
                              onPressed: () => _openEditProfileDialog(
                                context,
                                ref,
                                uid: user.uid,
                                profile: profile,
                                fallbackEmail: user.email ?? '',
                              ),
                              icon: const Icon(Icons.edit_outlined, size: 16),
                              label: const Text('Sửa hồ sơ'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.brand600,
                                side: const BorderSide(color: Color(0xFFBFDBFE)),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Membership & Tier Progress Card
                    _MembershipProgressCard(loyalty: loyalty),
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
                          if (user != null) ...[
                            _buildMenuItem(
                              icon: Icons.location_on_outlined,
                              iconColor: const Color(0xFF16A34A),
                              title: 'Sổ địa chỉ nhận hàng',
                              subtitle: addresses.isEmpty
                                  ? 'Lưu sẵn địa chỉ để đặt hàng nhanh hơn'
                                  : 'Đang lưu ${addresses.length} địa chỉ nhận hàng',
                              badge: addresses.isNotEmpty
                                  ? '${addresses.length} địa chỉ'
                                  : null,
                              onTap: () => _openAddressBookDialog(
                                context,
                                ref,
                                uid: user.uid,
                                profile: profile,
                              ),
                            ),
                            const Divider(height: 1, indent: 60),
                          ],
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
                          if (profile?.role == UserRole.seller ||
                              profile?.role == UserRole.admin) ...[
                            const Divider(height: 1, indent: 60),
                            _buildMenuItem(
                              icon: Icons.storefront_rounded,
                              iconColor: AppColors.brand600,
                              title: profile?.role == UserRole.admin
                                  ? 'Kênh Quản Trị & Người Bán'
                                  : 'Kênh Người Bán',
                              subtitle:
                                  'Quản lý đơn hàng, danh mục sản phẩm và kho',
                              onTap: () => context.go(
                                profile?.role == UserRole.admin
                                    ? '/admin/dashboard'
                                    : '/seller/dashboard',
                              ),
                            ),
                          ],
                          const Divider(height: 1, indent: 60),
                          _buildMenuItem(
                            icon: Icons.storefront_outlined,
                            iconColor: const Color(0xFF7C3AED),
                            title: 'Cửa hàng DHHShop',
                            subtitle:
                                'Tiếp tục xem và mua sắm linh kiện điện tử',
                            onTap: () => context.go('/'),
                          ),
                          if (storeSettings != null &&
                              storeSettings.hasInfo) ...[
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
                                    content: Text(
                                        'Liên hệ hotline: ${storeSettings.phone} - ${storeSettings.address}'),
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
                        subtitle:
                            'Đăng xuất khỏi phiên làm việc trên thiết bị này',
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
    return Material(
      color: Colors.transparent,
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.1),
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
      ),
    );
  }
}

class _AddressBookDialog extends ConsumerWidget {
  const _AddressBookDialog({
    required this.uid,
    required this.profile,
  });

  final String uid;
  final UserProfile? profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addressesAsync = ref.watch(userAddressesProvider(uid));

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 640),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.location_on_rounded, color: AppColors.brand600),
                      SizedBox(width: 8),
                      Text(
                        'Sổ địa chỉ nhận hàng',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const Divider(height: 24),
              Expanded(
                child: addressesAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(
                    child: Text('Lỗi tải sổ địa chỉ: $e',
                        style: const TextStyle(color: Colors.red)),
                  ),
                  data: (addresses) {
                    if (addresses.isEmpty) {
                      return const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.add_location_alt_outlined,
                                size: 52, color: Color(0xFFCBD5E1)),
                            SizedBox(height: 12),
                            Text(
                              'Chưa có địa chỉ nhận hàng nào',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF475569),
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Thêm địa chỉ để tự động điền nhanh khi thanh toán đơn hàng.',
                              style: TextStyle(
                                  fontSize: 13, color: Color(0xFF94A3B8)),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.separated(
                      itemCount: addresses.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, idx) {
                        final addr = addresses[idx];
                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: addr.isDefault
                                ? const Color(0xFFF0FDF4)
                                : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: addr.isDefault
                                  ? const Color(0xFF86EFAC)
                                  : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(6),
                                            border: Border.all(
                                                color:
                                                    const Color(0xFFCBD5E1)),
                                          ),
                                          child: Text(
                                            addr.label,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF334155),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            '${addr.receiverName} • ${addr.phone}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                              color: Color(0xFF0F172A),
                                            ),
                                          ),
                                        ),
                                        if (addr.isDefault)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF16A34A),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: const Text(
                                              'Mặc định',
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      addr.fullAddress,
                                      style: const TextStyle(
                                          fontSize: 13,
                                          color: Color(0xFF475569)),
                                    ),
                                  ],
                                ),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: 'Sửa địa chỉ',
                                    icon: const Icon(Icons.edit_outlined,
                                        size: 18, color: Color(0xFF2563EB)),
                                    onPressed: () => _openAddressForm(
                                      context,
                                      ref,
                                      existing: addr,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Xoá địa chỉ',
                                    icon: const Icon(Icons.delete_outline,
                                        size: 18, color: Color(0xFFDC2626)),
                                    onPressed: () async {
                                      await ref
                                          .read(firestoreProvider)
                                          .collection('users')
                                          .doc(uid)
                                          .collection('addresses')
                                          .doc(addr.id)
                                          .delete();
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Đóng'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.brand600,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Thêm địa chỉ mới'),
                    onPressed: () => _openAddressForm(context, ref),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openAddressForm(
    BuildContext context,
    WidgetRef ref, {
    SavedAddress? existing,
  }) async {
    final labelCtrl =
        TextEditingController(text: existing?.label ?? 'Nhà riêng');
    final nameCtrl = TextEditingController(
        text: existing?.receiverName ?? profile?.displayName ?? '');
    final phoneCtrl =
        TextEditingController(text: existing?.phone ?? profile?.phone ?? '');
    final cityCtrl =
        TextEditingController(text: existing?.city ?? 'Hà Nội');
    final districtCtrl =
        TextEditingController(text: existing?.district ?? '');
    final lineCtrl =
        TextEditingController(text: existing?.addressLine ?? '');
    bool isDefault = existing?.isDefault ?? true;
    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(
              existing == null ? 'Thêm địa chỉ nhận hàng' : 'Sửa địa chỉ'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: labelCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nhãn địa chỉ (VD: Nhà riêng, Công ty)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Họ và tên người nhận *',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Nhập tên người nhận'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Số điện thoại *',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      validator: (v) => (v == null || v.trim().length < 9)
                          ? 'Nhập số điện thoại hợp lệ'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: cityCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Tỉnh / Thành phố *',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Nhập Tỉnh/TP'
                                : null,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: districtCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Quận / Huyện *',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Nhập Quận/Huyện'
                                : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: lineCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Số nhà, tên đường, phường/xã *',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Nhập địa chỉ cụ thể'
                          : null,
                    ),
                    const SizedBox(height: 8),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: isDefault,
                      title: const Text('Đặt làm địa chỉ mặc định',
                          style: TextStyle(fontSize: 13.5)),
                      onChanged: (val) =>
                          setState(() => isDefault = val ?? false),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Huỷ'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brand600,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final db = ref.read(firestoreProvider);
                final col =
                    db.collection('users').doc(uid).collection('addresses');
                final docRef =
                    existing == null ? col.doc() : col.doc(existing.id);

                final batch = db.batch();
                if (isDefault) {
                  final currentSnap = await col.get();
                  for (final d in currentSnap.docs) {
                    if (d.id != docRef.id &&
                        (d.data()['is_default'] == true)) {
                      batch.update(d.reference, {'is_default': false});
                    }
                  }
                }

                final addrObj = SavedAddress(
                  id: docRef.id,
                  label: labelCtrl.text,
                  receiverName: nameCtrl.text,
                  phone: phoneCtrl.text,
                  addressLine: lineCtrl.text,
                  district: districtCtrl.text,
                  city: cityCtrl.text,
                  isDefault: isDefault,
                );
                batch.set(docRef, addrObj.toFirestore());
                await batch.commit();
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Lưu địa chỉ'),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// THẺ HẠNG THÀNH VIÊN & THANH TIẾN ĐỘ THĂNG HẠNG (LOYALTY PROGRESS BAR)
// =============================================================================
class _MembershipProgressCard extends StatelessWidget {
  const _MembershipProgressCard({required this.loyalty});

  final CustomerLoyaltyProgress loyalty;

  void _openBenefitsModal(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => _TierBenefitsDialog(loyalty: loyalty),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tier = loyalty.currentTier;
    final nextTier = loyalty.nextSpendTier;
    final progressPct = (loyalty.bracketProgress * 100).round();

    return Container(
      key: const ValueKey('account-membership-card'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tier.borderColor, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Header: Huy hiệu hạng hiện tại + Nút xem bảng quyền lợi
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: tier.gradientColors,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(tier.badgeIcon, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          'Hạng thành viên:',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF64748B),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: tier.bgColor,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: tier.borderColor),
                          ),
                          child: Text(
                            tier.label,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: tier.color,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Đã tích lũy: ${formatPrice(loyalty.validSpent)} (${loyalty.validOrders} đơn hợp lệ)',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                key: const ValueKey('account-tier-benefits-btn'),
                onPressed: () => _openBenefitsModal(context),
                icon: const Icon(Icons.info_outline, size: 16),
                label: const Text('Quyền lợi'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.brand600,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  textStyle: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // 2. Thanh tiến độ thăng hạng (Progress Bar)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  nextTier != null
                      ? 'Tiến độ lên ${nextTier.label} (${formatPrice(nextTier.minSpent)})'
                      : 'Đã đạt mốc cao nhất: VIP Kim Cương (50.000.000₫)',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF334155),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$progressPct%',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: tier.color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              key: const ValueKey('account-tier-progress-bar'),
              value: loyalty.bracketProgress,
              minHeight: 10,
              backgroundColor: const Color(0xFFE2E8F0),
              valueColor: AlwaysStoppedAnimation<Color>(
                nextTier?.color ?? tier.color,
              ),
            ),
          ),
          const SizedBox(height: 10),

          // 3. Các mốc thăng hạng trực quan (0₫ -> Bạc 5tr -> Vàng 20tr -> VIP 50tr)
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            runSpacing: 6,
            children: [
              _buildMilestoneChip(
                label: 'Thành viên (>0 đơn)',
                reached: loyalty.totalOrders > 0,
              ),
              _buildMilestoneChip(
                label: 'Hạng Bạc (5tr)',
                reached: loyalty.validSpent >= 5000000,
              ),
              _buildMilestoneChip(
                label: 'Hạng Vàng (20tr)',
                reached: loyalty.validSpent >= 20000000,
              ),
              _buildMilestoneChip(
                label: 'VIP Kim Cương (50tr)',
                reached: loyalty.validSpent >= 50000000,
              ),
            ],
          ),

          const SizedBox(height: 12),

          // 4. Thông báo số tiền còn thiếu để lên hạng tiếp theo + Đặc quyền hiện tại
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      nextTier != null
                          ? Icons.trending_up_rounded
                          : Icons.emoji_events_rounded,
                      size: 18,
                      color: nextTier != null
                          ? const Color(0xFFD97706)
                          : const Color(0xFF7C3AED),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        loyalty.progressCalloutText,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '🎁 Đặc quyền hạng hiện tại: ${tier.benefitSummary}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF475569),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMilestoneChip({required String label, required bool reached}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          reached ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
          size: 14,
          color: reached ? const Color(0xFF16A34A) : const Color(0xFF94A3B8),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: reached ? FontWeight.w700 : FontWeight.w500,
            color: reached ? const Color(0xFF0F172A) : const Color(0xFF64748B),
          ),
        ),
      ],
    );
  }
}

class _TierBenefitsDialog extends StatelessWidget {
  const _TierBenefitsDialog({required this.loyalty});

  final CustomerLoyaltyProgress loyalty;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text(
        'Bảng Hạng Thành Viên & Đặc Quyền',
        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Tích lũy hiện tại của bạn: ${formatPrice(loyalty.validSpent)} (${loyalty.validOrders} đơn hợp lệ)',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF334155),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                loyalty.progressCalloutText,
                style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 14),
              for (final t in CustomerTier.values) ...[
                _buildTierRow(t, isCurrent: t == loyalty.currentTier),
                if (t != CustomerTier.values.last) const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ),
      actions: [
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.brand600,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Đã hiểu'),
        ),
      ],
    );
  }

  Widget _buildTierRow(CustomerTier t, {required bool isCurrent}) {
    final conditionText = t == CustomerTier.newbie
        ? 'Tài khoản mới đăng ký'
        : t == CustomerTier.member
            ? 'Có từ 1 đơn hàng hợp lệ trở lên'
            : 'Chi tiêu tích lũy từ ${formatPrice(t.minSpent)}';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isCurrent ? t.bgColor : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isCurrent ? t.color : const Color(0xFFE2E8F0),
          width: isCurrent ? 1.5 : 1.0,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: t.bgColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(t.badgeIcon, color: t.color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      t.label,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: t.color,
                      ),
                    ),
                    if (isCurrent)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: t.color,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'Hạng hiện tại',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Điều kiện: $conditionText',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF475569),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Quyền lợi: ${t.benefitSummary}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
