// lib/features/account/account_screen.dart
// Màn hình Trang cá nhân của tôi — Thông tin người dùng, hạng thành viên,
// sổ địa chỉ nhận hàng (users/{uid}/addresses), thao tác nhanh và đăng xuất.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/customer_tier.dart';
import '../../core/firebase_providers.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/user_profile.dart';
import '../cart/cart_controller.dart';
import '../catalog/catalog_providers.dart';
import '../orders/order_providers.dart';
import '../shell/customer_ui.dart';
import '../shell/web_footer.dart';
import 'address_form.dart';

export 'address_form.dart' show SavedAddress;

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
    final confirmed = await AppFeedback.confirmDialog(
      context,
      title: 'Đăng xuất tài khoản',
      message: 'Bạn có chắc chắn muốn đăng xuất khỏi tài khoản không?',
      confirmLabel: 'Đăng xuất',
      isDestructive: true,
    );
    if (!confirmed) return;
    await ref.read(firebaseAuthProvider).signOut();
    if (context.mounted) context.go('/login');
  }

  Future<void> _openEditProfileDialog(
    BuildContext context,
    WidgetRef ref, {
    required String uid,
    required UserProfile? profile,
    required String fallbackEmail,
  }) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _EditProfileDialog(
        uid: uid,
        profile: profile,
        fallbackEmail: fallbackEmail,
        ref: ref,
      ),
    );
    if (saved == true && context.mounted) {
      AppFeedback.showSnackBar(
        context,
        'Đã cập nhật thông tin cá nhân thành công!',
        backgroundColor: AppColors.okDark,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;
    final uid = user?.uid ?? '';
    final profileAsync =
        uid.isNotEmpty ? ref.watch(userProfileProvider(uid)) : null;
    final addresses = uid.isNotEmpty
        ? (ref.watch(userAddressesProvider(uid)).value ?? const <SavedAddress>[])
        : const <SavedAddress>[];
    final orders = ref.watch(myOrdersProvider).value ?? const [];
    final cartCount = ref.watch(cartCountProvider);
    final storeSettings = ref.watch(storeSettingsProvider).value;
    final profile = profileAsync?.value;
    final loyalty = ref.watch(currentCustomerLoyaltyProvider);

    final menuItems = <Widget>[
      if (user != null)
        _MenuTile(
          icon: Icons.location_on_outlined,
          iconColor: AppColors.okDark,
          title: 'Sổ địa chỉ nhận hàng',
          subtitle: addresses.isEmpty
              ? 'Lưu sẵn địa chỉ để đặt hàng nhanh hơn'
              : 'Đang lưu ${addresses.length} địa chỉ nhận hàng',
          badge: addresses.isNotEmpty ? '${addresses.length} địa chỉ' : null,
          onTap: () => showDialog<void>(
            context: context,
            builder: (_) => _AddressBookDialog(uid: user.uid, profile: profile),
          ),
        ),
      _MenuTile(
        icon: Icons.receipt_long_outlined,
        iconColor: AppColors.brand600,
        title: 'Đơn hàng của tôi',
        subtitle: 'Theo dõi tiến trình và lịch sử mua hàng',
        badge: orders.isNotEmpty ? '${orders.length} đơn' : null,
        onTap: () => context.push('/orders'),
      ),
      _MenuTile(
        icon: Icons.shopping_cart_outlined,
        iconColor: const Color(0xFF0D9488),
        title: 'Giỏ hàng của tôi',
        subtitle: 'Xem và quản lý các sản phẩm đã lưu',
        badge: cartCount > 0 ? '$cartCount món' : null,
        onTap: () => context.push('/cart'),
      ),
      if (profile?.role == UserRole.seller || profile?.role == UserRole.admin)
        _MenuTile(
          icon: Icons.storefront_rounded,
          iconColor: AppColors.brand600,
          title: profile?.role == UserRole.admin
              ? 'Kênh Quản Trị & Người Bán'
              : 'Kênh Người Bán',
          subtitle: 'Quản lý đơn hàng, danh mục sản phẩm và kho',
          onTap: () => context.go(
            profile?.role == UserRole.admin
                ? '/admin/dashboard'
                : '/seller/dashboard',
          ),
        ),
      _MenuTile(
        icon: Icons.storefront_outlined,
        iconColor: const Color(0xFF7C3AED),
        title: 'Cửa hàng DHHShop',
        subtitle: 'Tiếp tục xem và mua sắm linh kiện điện tử',
        onTap: () => context.go('/'),
      ),
      if (storeSettings != null && storeSettings.hasInfo)
        _MenuTile(
          icon: Icons.support_agent_outlined,
          iconColor: const Color(0xFFEA580C),
          title: 'Hotline & Hỗ trợ kỹ thuật',
          subtitle: storeSettings.phone.isNotEmpty
              ? 'Hotline: ${storeSettings.phone}'
              : 'Hỗ trợ khách hàng 24/7',
          onTap: () => AppFeedback.showSnackBar(
            context,
            'Liên hệ hotline: ${storeSettings.phone} - ${storeSettings.address}',
          ),
        ),
    ];

    final avatarChar = (profile?.displayName.isNotEmpty ?? false)
        ? profile!.displayName[0].toUpperCase()
        : ((user?.email?.isNotEmpty ?? false)
            ? user!.email![0].toUpperCase()
            : 'U');

    final roleLabel = profile?.role == UserRole.admin
        ? 'Quản trị viên'
        : profile?.role == UserRole.seller
            ? 'Người bán hàng'
            : 'Khách hàng';

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: const Text('Tài khoản của tôi'), elevation: 0.5),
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
                    CustomerCard(
                      padding: const EdgeInsets.all(24),
                      radius: 16,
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
                              avatarChar,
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
                                          color: AppColors.ink1,
                                        ),
                                      ),
                                    ) ??
                                    Text(user?.email ?? 'Chưa đăng nhập'),
                                const SizedBox(height: 4),
                                Text(
                                  user?.email ?? '',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.ink3,
                                  ),
                                ),
                                if (profile != null &&
                                    profile.phone.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    'SĐT: ${profile.phone}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.ink2,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: [
                                    CustomerBadge(
                                      label: roleLabel,
                                      bgColor: AppColors.brand50,
                                      borderColor: AppColors.brand200,
                                      fgColor: AppColors.brand600,
                                      radius: 12,
                                    ),
                                    CustomerBadge(
                                      label: loyalty.currentTier.label,
                                      icon: loyalty.currentTier.badgeIcon,
                                      bgColor: loyalty.currentTier.bgColor,
                                      borderColor:
                                          loyalty.currentTier.borderColor,
                                      fgColor: loyalty.currentTier.color,
                                      radius: 12,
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
                                side: const BorderSide(color: AppColors.brand200),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _MembershipProgressCard(loyalty: loyalty),
                    const SizedBox(height: 20),
                    CustomerCard(
                      padding: EdgeInsets.zero,
                      radius: 16,
                      boxShadow: const [],
                      child: Column(
                        children: [
                          for (var i = 0; i < menuItems.length; i++) ...[
                            if (i > 0) const Divider(height: 1, indent: 60),
                            menuItems[i],
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    CustomerCard(
                      padding: EdgeInsets.zero,
                      radius: 16,
                      boxShadow: const [],
                      child: _MenuTile(
                        icon: Icons.logout_rounded,
                        iconColor: AppColors.err,
                        title: 'Đăng xuất',
                        titleColor: AppColors.err,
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
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.titleColor,
    this.badge,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Color? titleColor;
  final String? badge;

  @override
  Widget build(BuildContext context) {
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
                color: titleColor ?? AppColors.ink1,
              ),
            ),
            if (badge != null) ...[
              const SizedBox(width: 8),
              CustomerBadge(
                label: badge!,
                bgColor: AppColors.brand50,
                fgColor: AppColors.brand600,
                radius: 10,
              ),
            ],
          ],
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(fontSize: 12, color: AppColors.ink3),
        ),
        trailing: const Icon(Icons.chevron_right, color: AppColors.ink4),
      ),
    );
  }
}

class _EditProfileDialog extends StatefulWidget {
  const _EditProfileDialog({
    required this.uid,
    required this.profile,
    required this.fallbackEmail,
    required this.ref,
  });

  final String uid;
  final UserProfile? profile;
  final String fallbackEmail;
  final WidgetRef ref;

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.profile?.displayName ?? '');
    _phoneCtrl = TextEditingController(text: widget.profile?.phone ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    try {
      final db = widget.ref.read(firestoreProvider);
      final userRef = db.collection('users').doc(widget.uid);
      final doc = await userRef.get();
      if (doc.exists) {
        await userRef.update({
          'display_name': _nameCtrl.text.trim(),
          'phone': _phoneCtrl.text.trim(),
          'updated_at': FieldValue.serverTimestamp(),
        });
      } else {
        await userRef.set({
          'email': widget.fallbackEmail,
          'role': 'customer',
          'is_active': true,
          'display_name': _nameCtrl.text.trim(),
          'phone': _phoneCtrl.text.trim(),
          'created_at': FieldValue.serverTimestamp(),
        });
      }
      widget.ref.invalidate(userProfileProvider(widget.uid));
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        AppFeedback.showSnackBar(context, 'Lỗi lưu hồ sơ: $e', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = (widget.profile?.email.isNotEmpty ?? false)
        ? widget.profile!.email
        : widget.fallbackEmail;
    return AlertDialog(
      title: const Text('Cập nhật thông tin cá nhân'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                initialValue: email,
                enabled: false,
                decoration: const InputDecoration(
                  labelText: 'Email đăng nhập',
                  prefixIcon: Icon(Icons.email_outlined, size: 20),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _nameCtrl,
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
                controller: _phoneCtrl,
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
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Huỷ'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.brand600,
            foregroundColor: Colors.white,
          ),
          onPressed: _save,
          child: const Text('Lưu thay đổi'),
        ),
      ],
    );
  }
}

class _AddressBookDialog extends ConsumerWidget {
  const _AddressBookDialog({required this.uid, required this.profile});

  final String uid;
  final UserProfile? profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addressesAsync = ref.watch(userAddressesProvider(uid));

    void openForm([SavedAddress? existing]) => showAddressFormDialog(
          context,
          firestore: ref.read(firestoreProvider),
          uid: uid,
          existing: existing,
          defaultName: profile?.displayName ?? '',
          defaultPhone: profile?.phone ?? '',
        );

    final isMobile = MediaQuery.sizeOf(context).width < 600;

    return Dialog(
      insetPadding: isMobile
          ? const EdgeInsets.symmetric(horizontal: 14, vertical: 20)
          : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 640),
        child: Padding(
          padding: EdgeInsets.all(isMobile ? 16 : 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.location_on_rounded, color: AppColors.brand600),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Sổ địa chỉ nhận hàng',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.ink1,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const Divider(height: 20),
              Expanded(
                child: addressesAsync.when(
                  loading: () => const AppLoadingState(),
                  error: (e, _) => AppErrorState(message: 'Lỗi tải sổ địa chỉ: $e'),
                  data: (addresses) {
                    if (addresses.isEmpty) {
                      return const AppEmptyState(
                        icon: Icons.add_location_alt_outlined,
                        title: 'Chưa có địa chỉ nhận hàng nào',
                        subtitle:
                            'Thêm địa chỉ để tự động điền nhanh khi thanh toán đơn hàng.',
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
                                ? AppColors.okLight
                                : AppColors.bg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: addr.isDefault
                                  ? const Color(0xFF86EFAC)
                                  : AppColors.line,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: Wrap(
                                      spacing: 8,
                                      runSpacing: 6,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        CustomerBadge(
                                          label: addr.label,
                                          bgColor: Colors.white,
                                          borderColor: AppColors.line2,
                                          fgColor: AppColors.ink2,
                                          radius: 12,
                                        ),
                                        if (addr.isDefault)
                                          const CustomerBadge(
                                            label: 'Mặc định',
                                            bgColor: AppColors.okDark,
                                            borderColor: AppColors.okDark,
                                            fgColor: Colors.white,
                                            radius: 12,
                                          ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Sửa địa chỉ',
                                    constraints: const BoxConstraints(
                                      minWidth: 34,
                                      minHeight: 34,
                                    ),
                                    padding: EdgeInsets.zero,
                                    icon: const Icon(Icons.edit_outlined,
                                        size: 18, color: AppColors.brand600),
                                    onPressed: () => openForm(addr),
                                  ),
                                  IconButton(
                                    tooltip: 'Xoá địa chỉ',
                                    constraints: const BoxConstraints(
                                      minWidth: 34,
                                      minHeight: 34,
                                    ),
                                    padding: EdgeInsets.zero,
                                    icon: const Icon(Icons.delete_outline,
                                        size: 18, color: AppColors.err),
                                    onPressed: () => ref
                                        .read(firestoreProvider)
                                        .collection('users')
                                        .doc(uid)
                                        .collection('addresses')
                                        .doc(addr.id)
                                        .delete(),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${addr.receiverName} • ${addr.phone}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: AppColors.ink1,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                addr.fullAddress,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.ink2,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              const Divider(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Đóng'),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.brand600,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                      ),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Thêm địa chỉ mới'),
                      onPressed: () => openForm(),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MembershipProgressCard extends StatelessWidget {
  const _MembershipProgressCard({required this.loyalty});

  final CustomerLoyaltyProgress loyalty;

  @override
  Widget build(BuildContext context) {
    final tier = loyalty.currentTier;
    final nextTier = loyalty.nextSpendTier;
    final progressPct = (loyalty.bracketProgress * 100).round();
    final milestones = [
      ('Thành viên (>0 đơn)', loyalty.totalOrders > 0),
      ('Hạng Bạc (5tr)', loyalty.validSpent >= 5000000),
      ('Hạng Vàng (20tr)', loyalty.validSpent >= 20000000),
      ('VIP Kim Cương (50tr)', loyalty.validSpent >= 50000000),
    ];

    return CustomerCard(
      key: const ValueKey('account-membership-card'),
      padding: const EdgeInsets.all(20),
      radius: 16,
      borderColor: tier.borderColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
                            color: AppColors.ink3,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        CustomerBadge(
                          label: tier.label,
                          bgColor: tier.bgColor,
                          borderColor: tier.borderColor,
                          fgColor: tier.color,
                          radius: 12,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Đã tích lũy: ${formatPrice(loyalty.validSpent)} (${loyalty.validOrders} đơn hợp lệ)',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink1,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                key: const ValueKey('account-tier-benefits-btn'),
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => _TierBenefitsDialog(loyalty: loyalty),
                ),
                icon: const Icon(Icons.info_outline, size: 16),
                label: const Text('Quyền lợi'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.brand600,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  textStyle: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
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
                    color: AppColors.ink2,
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
              backgroundColor: AppColors.line,
              valueColor: AlwaysStoppedAnimation<Color>(
                nextTier?.color ?? tier.color,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final (label, reached) in milestones)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      reached
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked,
                      size: 14,
                      color: reached ? AppColors.okDark : AppColors.ink4,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: reached ? FontWeight.w700 : FontWeight.w500,
                        color: reached ? AppColors.ink1 : AppColors.ink3,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 12),
          CustomerBanner(
            bgColor: AppColors.bg,
            borderColor: AppColors.line,
            padding: const EdgeInsets.all(12),
            radius: 10,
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
                          color: AppColors.ink1,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '🎁 Đặc quyền hạng hiện tại: ${tier.benefitSummary}',
                  style: const TextStyle(fontSize: 12, color: AppColors.ink2),
                ),
              ],
            ),
          ),
        ],
      ),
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
                  color: AppColors.ink2,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                loyalty.progressCalloutText,
                style: const TextStyle(fontSize: 12, color: AppColors.ink3),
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
    final condition = t == CustomerTier.newbie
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
          color: isCurrent ? t.color : AppColors.line,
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
                      CustomerBadge(
                        label: 'Hạng hiện tại',
                        bgColor: t.color,
                        borderColor: t.color,
                        fgColor: Colors.white,
                        radius: 12,
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Điều kiện: $condition',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Quyền lợi: ${t.benefitSummary}',
                  style: const TextStyle(fontSize: 11.5, color: AppColors.ink3),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
