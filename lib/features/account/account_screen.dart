// lib/features/account/account_screen.dart
// Màn hình Tài khoản & Hạng VIP (Stitch Screen 10 UC-10) —
// Desktop 2 cột (Sidebar hồ sơ + menu, Phải 4 card: Thẻ VIP navy #001453 -> #1E40AF,
// Lộ trình 5 mốc + Đặc quyền, Form sửa hồ sơ, Quản lý sổ địa chỉ) + WebFooter.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/customer_tier.dart';
import '../../core/firebase_providers.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/store_settings.dart';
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

class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  final _addressSectionKey = GlobalKey();

  Future<void> _handleSignOut(BuildContext context) async {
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

  void _scrollToAddresses() {
    final ctx = _addressSectionKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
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

    final screenWidth = MediaQuery.sizeOf(context).width;
    final isWide = screenWidth >= 900;
    final isMobile = screenWidth < 600;

    final displayName = (profile?.displayName.isNotEmpty ?? false)
        ? profile!.displayName
        : (user?.email?.split('@').first ?? 'Khách hàng DHHShop');
    final email = (profile?.email.isNotEmpty ?? false)
        ? profile!.email
        : (user?.email ?? 'Chưa đăng nhập');
    final avatarChar = displayName.isNotEmpty
        ? displayName[0].toUpperCase()
        : 'U';

    final sidebar = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SidebarProfileCard(
          avatarChar: avatarChar,
          displayName: displayName,
          email: email,
          phone: profile?.phone ?? '',
          uid: uid,
          tier: loyalty.currentTier,
          role: profile?.role ?? UserRole.customer,
          isSignedIn: user != null,
          onSignInTap: () => context.go('/login'),
        ),
        const SizedBox(height: 16),
        _SidebarNavCard(
          ordersCount: orders.length,
          addressesCount: addresses.length,
          cartCount: cartCount,
          role: profile?.role ?? UserRole.customer,
          isSignedIn: user != null,
          onAddressesTap: _scrollToAddresses,
          onSignOutTap: () => _handleSignOut(context),
        ),
      ],
    );

    final mainContent = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Card 1: VIP Membership & Progression
        _MembershipProgressCard(loyalty: loyalty),
        const SizedBox(height: 20),
        // Card 2: Personal Profile Form
        _ProfileEditCard(
          uid: uid,
          profile: profile,
          fallbackEmail: user?.email ?? '',
          isSignedIn: user != null,
        ),
        const SizedBox(height: 20),
        // Card 3: Saved Addresses Manager
        KeyedSubtree(
          key: _addressSectionKey,
          child: _SavedAddressesCard(
            uid: uid,
            profile: profile,
            addresses: addresses,
            isSignedIn: user != null,
          ),
        ),
        const SizedBox(height: 20),
        // Card 4: Support & Quick Links
        _SupportInfoCard(storeSettings: storeSettings),
      ],
    );

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: isWide
          ? null
          : AppBar(
              title: const Text(
                'Tài khoản của tôi',
                style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
              ),
              backgroundColor: Colors.white,
              foregroundColor: AppColors.onSurface,
              elevation: 0,
            ),
      body: ListView(
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  isMobile ? 12 : 20,
                  isMobile ? 14 : 22,
                  isMobile ? 12 : 20,
                  32,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildBreadcrumb(context),
                    SizedBox(height: isMobile ? 14 : 20),
                    if (isWide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(width: 310, child: sidebar),
                          const SizedBox(width: 24),
                          Expanded(child: mainContent),
                        ],
                      )
                    else ...[
                      sidebar,
                      const SizedBox(height: 20),
                      mainContent,
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          const WebFooter(),
        ],
      ),
    );
  }

  Widget _buildBreadcrumb(BuildContext context) {
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      runSpacing: 4,
      children: [
        InkWell(
          onTap: () => context.go('/'),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.home_outlined,
                size: 15,
                color: AppColors.onSurfaceVariant,
              ),
              SizedBox(width: 4),
              Text(
                'Trang chủ',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const Icon(Icons.chevron_right_rounded, size: 16, color: AppColors.outline),
        const Text(
          'Tài khoản của tôi',
          style: TextStyle(fontSize: 12.5, color: AppColors.onSurfaceVariant),
        ),
        const Icon(Icons.chevron_right_rounded, size: 16, color: AppColors.outline),
        const Text(
          'Hồ Sơ Cá Nhân & Hạng VIP',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: AppColors.navyPrimary,
          ),
        ),
      ],
    );
  }
}

class _SidebarProfileCard extends StatelessWidget {
  const _SidebarProfileCard({
    required this.avatarChar,
    required this.displayName,
    required this.email,
    required this.phone,
    required this.uid,
    required this.tier,
    required this.role,
    required this.isSignedIn,
    required this.onSignInTap,
  });

  final String avatarChar;
  final String displayName;
  final String email;
  final String phone;
  final String uid;
  final CustomerTier tier;
  final UserRole role;
  final bool isSignedIn;
  final VoidCallback onSignInTap;

  @override
  Widget build(BuildContext context) {
    final shortUid = uid.isNotEmpty
        ? 'UID: ${uid.substring(0, uid.length < 8 ? uid.length : 8).toUpperCase()}'
        : 'Khách vãng lai';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
        boxShadow: AppTokens.cardShadows,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomCenter,
            children: [
              Container(
                height: 82,
                width: double.infinity,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.onPrimaryFixed, AppColors.brand700],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
              ),
              Positioned(
                bottom: -36,
                child: Container(
                  width: 78,
                  height: 78,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.navyPrimary,
                    border: Border.all(color: Colors.white, width: 3.5),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1F000000),
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    avatarChar,
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 46),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
            child: Column(
              children: [
                Text(
                  displayName,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  email,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLow,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 6,
                    children: [
                      Text(
                        shortUid,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navyPrimary,
                        ),
                      ),
                      if (phone.isNotEmpty)
                        Text(
                          '• $phone',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: tier.bgColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: tier.borderColor),
                  ),
                  child: Row(
                    children: [
                      Icon(tier.badgeIcon, size: 18, color: tier.color),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tier.label,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: tier.color,
                              ),
                            ),
                            Text(
                              role == UserRole.admin
                                  ? 'Quản trị viên hệ thống'
                                  : role == UserRole.seller
                                      ? 'Quản lý cửa hàng'
                                      : 'Thành viên DHHShop',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (tier == CustomerTier.vip)
                        const CustomerBadge(
                          label: 'Cao Nhất',
                          bgColor: Color(0xFF92400E),
                          fgColor: Colors.white,
                          fontSize: 10,
                          padding: EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                        ),
                    ],
                  ),
                ),
                if (!isSignedIn) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: onSignInTap,
                      icon: const Icon(Icons.login_rounded, size: 17),
                      label: const Text('Đăng nhập tài khoản'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.navyPrimary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarNavCard extends StatelessWidget {
  const _SidebarNavCard({
    required this.ordersCount,
    required this.addressesCount,
    required this.cartCount,
    required this.role,
    required this.isSignedIn,
    required this.onAddressesTap,
    required this.onSignOutTap,
  });

  final int ordersCount;
  final int addressesCount;
  final int cartCount;
  final UserRole role;
  final bool isSignedIn;
  final VoidCallback onAddressesTap;
  final VoidCallback onSignOutTap;

  Widget _navItem({
    required IconData icon,
    required String label,
    bool active = false,
    String? badge,
    Color? badgeBg,
    Color? badgeFg,
    Color? iconColor,
    Color? textColor,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: active ? AppColors.surfaceLow : Colors.transparent,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(11),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 19,
                  color: iconColor ??
                      (active
                          ? AppColors.navyPrimary
                          : AppColors.onSurfaceVariant),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                      color: textColor ??
                          (active
                              ? AppColors.navyPrimary
                              : AppColors.onSurface),
                    ),
                  ),
                ),
                if (badge != null)
                  CustomerBadge(
                    label: badge,
                    bgColor: badgeBg ?? AppColors.primaryFixed,
                    fgColor: badgeFg ?? AppColors.navyPrimary,
                    fontSize: 10.5,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                  )
                else
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: active ? AppColors.navyPrimary : AppColors.outline,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CustomerCard(
      padding: const EdgeInsets.all(10),
      radius: 16,
      child: Column(
        children: [
          _navItem(
            icon: Icons.person_outline_rounded,
            label: 'Hồ Sơ Cá Nhân & Hạng VIP',
            active: true,
            onTap: () {},
          ),
          _navItem(
            icon: Icons.receipt_long_outlined,
            label: 'Đơn Hàng Của Tôi',
            badge: ordersCount > 0 ? '$ordersCount đơn' : null,
            badgeBg: AppColors.flameBright,
            badgeFg: Colors.white,
            onTap: () => context.push('/orders'),
          ),
          _navItem(
            icon: Icons.location_on_outlined,
            label: 'Sổ Địa Chỉ Nhận Hàng',
            badge: addressesCount > 0 ? '$addressesCount địa chỉ' : null,
            badgeBg: AppColors.primaryFixed,
            badgeFg: AppColors.navyPrimary,
            onTap: onAddressesTap,
          ),
          _navItem(
            icon: Icons.shopping_cart_outlined,
            label: 'Giỏ Hàng & Voucher',
            badge: cartCount > 0 ? '$cartCount món' : null,
            badgeBg: AppColors.amberBg,
            badgeFg: AppColors.amberWarn,
            onTap: () => context.push('/cart'),
          ),
          if (role == UserRole.seller || role == UserRole.admin)
            _navItem(
              icon: Icons.admin_panel_settings_outlined,
              label: role == UserRole.admin
                  ? 'Kênh Quản Trị & Seller'
                  : 'Kênh Người Bán',
              iconColor: AppColors.navyPrimary,
              onTap: () => context.go(
                role == UserRole.admin
                    ? '/admin/dashboard'
                    : '/seller/dashboard',
              ),
            ),
          _navItem(
            icon: Icons.storefront_outlined,
            label: 'Cửa Hàng DHHShop',
            onTap: () => context.go('/'),
          ),
          if (isSignedIn) ...[
            const Divider(height: 14),
            _navItem(
              icon: Icons.logout_rounded,
              label: 'Đăng Xuất',
              iconColor: AppColors.crimson,
              textColor: AppColors.crimson,
              onTap: onSignOutTap,
            ),
          ],
        ],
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
    final isMobile = MediaQuery.sizeOf(context).width < 600;

    final milestones = [
      ('Khách Mới', '0₫', true),
      ('Thành Viên', '1 đơn', loyalty.totalOrders > 0),
      ('Hạng Bạc', '5.000.000₫', loyalty.validSpent >= 5000000),
      ('Hạng Vàng', '20.000.000₫', loyalty.validSpent >= 20000000),
      ('VIP Kim Cương', '50.000.000₫', loyalty.validSpent >= 50000000),
    ];

    return CustomerCard(
      key: const ValueKey('account-membership-card'),
      padding: EdgeInsets.all(isMobile ? 16 : 22),
      radius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.workspace_premium_rounded,
                size: 20,
                color: AppColors.flame,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Đặc Quyền Hạng Thành Viên',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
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
                  foregroundColor: AppColors.navyPrimary,
                  backgroundColor: AppColors.surfaceLow,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Rich Dark-Navy #001453 -> #1E40AF VIP Card
          Container(
            padding: EdgeInsets.all(isMobile ? 16 : 22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  AppColors.onPrimaryFixed,
                  AppColors.navyPrimary,
                  AppColors.brand700,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x2B001453),
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFBBF24),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            tier.badgeIcon,
                            color: AppColors.onPrimaryFixed,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'HẠNG THÀNH VIÊN HIỆN TẠI',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.7,
                                  color: Color(0xFFFDE68A),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                tier.label,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: isMobile
                          ? CrossAxisAlignment.start
                          : CrossAxisAlignment.end,
                      children: [
                        const Text(
                          'Mã thẻ điện tử:',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFFA8B8FF),
                          ),
                        ),
                        Text(
                          'DHH-${tier.name.toUpperCase()}-2026',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.09),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final cols = constraints.maxWidth >= 420;
                      final stats = [
                        (
                          'Tổng chi tiêu hợp lệ',
                          formatPrice(loyalty.validSpent),
                          const Color(0xFFFBBF24),
                        ),
                        (
                          'Đơn hợp lệ',
                          '${loyalty.validOrders} đơn',
                          Colors.white,
                        ),
                        (
                          'Chiết khấu hạng',
                          tier.discountPercent > 0
                              ? 'Giảm ${tier.formattedDiscountPercent}'
                              : 'Cơ bản',
                          const Color(0xFF6EE7B7),
                        ),
                      ];
                      if (cols) {
                        return Row(
                          children: [
                            for (final (k, v, c) in stats)
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      k,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: Color(0xFFA8B8FF),
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      v,
                                      style: TextStyle(
                                        fontSize: 16.5,
                                        fontWeight: FontWeight.w900,
                                        color: c,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        );
                      }
                      return Wrap(
                        spacing: 18,
                        runSpacing: 10,
                        children: [
                          for (final (k, v, c) in stats)
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  k,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFFA8B8FF),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  v,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w900,
                                    color: c,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Lộ Trình Nâng Hạng Tích Lũy',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              Text(
                nextTier != null
                    ? '$progressPct% lên ${nextTier.label}'
                    : 'Đã đạt mức tối đa 100%',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.flame,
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
              backgroundColor: AppColors.surfaceHigh,
              valueColor: AlwaysStoppedAnimation<Color>(
                nextTier?.color ?? AppColors.flame,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < milestones.length; i++)
                _MilestoneBadge(
                  title: milestones[i].$1,
                  target: milestones[i].$2,
                  reached: milestones[i].$3,
                  isVipMilestone: i == milestones.length - 1,
                ),
            ],
          ),
          const SizedBox(height: 16),
          CustomerBanner(
            bgColor: AppColors.surfaceLow,
            borderColor: AppColors.surfaceHigh,
            padding: const EdgeInsets.all(14),
            radius: 12,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  nextTier != null
                      ? Icons.trending_up_rounded
                      : Icons.emoji_events_rounded,
                  size: 19,
                  color: nextTier != null
                      ? AppColors.amberWarn
                      : AppColors.navyPrimary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    loyalty.progressCalloutText,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Đặc Quyền Dành Riêng Cho ${tier.label} Đang Kích Hoạt',
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final twoCols = constraints.maxWidth >= 560;
              final perk1 = _PerkTile(
                icon: Icons.percent_rounded,
                iconBg: AppColors.primaryFixed,
                iconFg: AppColors.navyPrimary,
                title: tier.discountPercent > 0
                    ? 'Chiết khấu trực tiếp ${tier.formattedDiscountPercent}'
                    : 'Tích luỹ nâng hạng tự động',
                subtitle: tier.discountPercent > 0
                    ? 'Giảm tối đa ${formatPrice(tier.maxDiscountAmount)} trên mọi đơn hàng điện tử & phụ kiện.'
                    : 'Đặt đơn hàng đầu tiên để mở khoá ưu đãi Thành Viên giảm 0.5%.',
              );
              final perk2 = _PerkTile(
                icon: Icons.bolt_rounded,
                iconBg: AppColors.flameSoft,
                iconFg: AppColors.flame,
                title: tier.freeShipThreshold == 0
                    ? 'Freeship Hoả Tốc Mọi Đơn'
                    : 'Miễn phí vận chuyển',
                subtitle: tier.freeShipThreshold == 0
                    ? 'Miễn phí giao hàng toàn quốc không giới hạn giá trị đơn.'
                    : 'Miễn phí vận chuyển cho đơn từ ${formatPrice(tier.freeShipThreshold)}.',
              );
              if (twoCols) {
                return Row(
                  children: [
                    Expanded(child: perk1),
                    const SizedBox(width: 12),
                    Expanded(child: perk2),
                  ],
                );
              }
              return Column(
                children: [
                  perk1,
                  const SizedBox(height: 10),
                  perk2,
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MilestoneBadge extends StatelessWidget {
  const _MilestoneBadge({
    required this.title,
    required this.target,
    required this.reached,
    this.isVipMilestone = false,
  });

  final String title;
  final String target;
  final bool reached;
  final bool isVipMilestone;

  @override
  Widget build(BuildContext context) {
    final bgColor = reached
        ? (isVipMilestone ? const Color(0xFFFBBF24) : AppColors.emerald)
        : AppColors.surfaceContainer;
    final fgColor = reached
        ? (isVipMilestone ? AppColors.onPrimaryFixed : Colors.white)
        : AppColors.outline;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: bgColor,
            shape: BoxShape.circle,
          ),
          child: Icon(
            isVipMilestone
                ? Icons.star_rounded
                : (reached ? Icons.check_rounded : Icons.circle_outlined),
            size: 16,
            color: fgColor,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          title,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: reached ? FontWeight.w800 : FontWeight.w600,
            color: reached
                ? (isVipMilestone ? AppColors.flame : AppColors.onSurface)
                : AppColors.onSurfaceVariant,
          ),
        ),
        Text(
          target,
          style: TextStyle(
            fontSize: 10.5,
            color: reached && isVipMilestone
                ? AppColors.flame
                : AppColors.outline,
            fontWeight: reached ? FontWeight.w700 : FontWeight.normal,
          ),
        ),
      ],
    );
  }
}

class _PerkTile extends StatelessWidget {
  const _PerkTile({
    required this.icon,
    required this.iconBg,
    required this.iconFg,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconFg;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.surfaceHigh),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 19, color: iconFg),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.onSurfaceVariant,
                    height: 1.35,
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

class _ProfileEditCard extends ConsumerStatefulWidget {
  const _ProfileEditCard({
    required this.uid,
    required this.profile,
    required this.fallbackEmail,
    required this.isSignedIn,
  });

  final String uid;
  final UserProfile? profile;
  final String fallbackEmail;
  final bool isSignedIn;

  @override
  ConsumerState<_ProfileEditCard> createState() => _ProfileEditCardState();
}

class _ProfileEditCardState extends ConsumerState<_ProfileEditCard> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  bool _seeded = false;
  bool _saving = false;

  void _syncFromProfile() {
    if (_seeded) return;
    if (widget.profile != null) {
      _nameCtrl.text = widget.profile!.displayName;
      _phoneCtrl.text = widget.profile!.phone;
      _seeded = true;
    }
  }

  @override
  void initState() {
    super.initState();
    _syncFromProfile();
  }

  @override
  void didUpdateWidget(covariant _ProfileEditCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.uid != widget.uid) {
      _seeded = false;
    }
    _syncFromProfile();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || widget.uid.isEmpty) return;
    setState(() => _saving = true);
    try {
      final db = ref.read(firestoreProvider);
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
      ref.invalidate(userProfileProvider(widget.uid));
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          'Đã cập nhật thông tin cá nhân thành công!',
          backgroundColor: AppColors.emerald,
        );
      }
    } catch (e) {
      if (mounted) {
        AppFeedback.showSnackBar(context, 'Lỗi lưu hồ sơ: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = (widget.profile?.email.isNotEmpty ?? false)
        ? widget.profile!.email
        : widget.fallbackEmail;

    return CustomerCard(
      padding: const EdgeInsets.all(20),
      radius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.badge_outlined, size: 20, color: AppColors.navyPrimary),
              SizedBox(width: 8),
              Text(
                'Thông Tin Cá Nhân',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.onSurface,
                ),
              ),
            ],
          ),
          const Divider(height: 22),
          if (!widget.isSignedIn)
            const Text(
              'Đăng nhập để xem và chỉnh sửa thông tin cá nhân, số điện thoại liên hệ.',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.onSurfaceVariant,
              ),
            )
          else
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    key: ValueKey('profile-email-$email'),
                    initialValue: email,
                    enabled: false,
                    decoration: InputDecoration(
                      labelText: 'Email đăng nhập',
                      prefixIcon: const Icon(Icons.email_outlined, size: 19),
                      filled: true,
                      fillColor: AppColors.surfaceLow,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: AppColors.surfaceHigh),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final twoCols = constraints.maxWidth >= 520;
                      final nameField = TextFormField(
                        controller: _nameCtrl,
                        decoration: InputDecoration(
                          labelText: 'Họ và tên hiển thị *',
                          hintText: 'Nhập họ và tên của bạn...',
                          prefixIcon: const Icon(
                            Icons.person_outline,
                            size: 19,
                            color: AppColors.navyPrimary,
                          ),
                          filled: true,
                          fillColor: AppColors.surfaceLow,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Vui lòng nhập họ và tên'
                            : null,
                      );
                      final phoneField = TextFormField(
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: 'Số điện thoại liên hệ',
                          hintText: 'VD: 0987654321',
                          prefixIcon: const Icon(
                            Icons.phone_outlined,
                            size: 19,
                            color: AppColors.navyPrimary,
                          ),
                          filled: true,
                          fillColor: AppColors.surfaceLow,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      );
                      if (twoCols) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: nameField),
                            const SizedBox(width: 12),
                            Expanded(child: phoneField),
                          ],
                        );
                      }
                      return Column(
                        children: [
                          nameField,
                          const SizedBox(height: 12),
                          phoneField,
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: _saving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save_outlined, size: 18),
                      label: const Text(
                        'Lưu thay đổi hồ sơ',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.navyPrimary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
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

class _SavedAddressesCard extends ConsumerWidget {
  const _SavedAddressesCard({
    required this.uid,
    required this.profile,
    required this.addresses,
    required this.isSignedIn,
  });

  final String uid;
  final UserProfile? profile;
  final List<SavedAddress> addresses;
  final bool isSignedIn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void openForm([SavedAddress? existing]) => showAddressFormDialog(
          context,
          firestore: ref.read(firestoreProvider),
          uid: uid,
          existing: existing,
          defaultName: profile?.displayName ?? '',
          defaultPhone: profile?.phone ?? '',
        );

    return CustomerCard(
      padding: const EdgeInsets.all(20),
      radius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 20,
                    color: AppColors.navyPrimary,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Sổ Địa Chỉ Nhận Hàng',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.onSurface,
                    ),
                  ),
                  if (addresses.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    CustomerBadge(
                      label: '${addresses.length}',
                      bgColor: AppColors.primaryFixed,
                      fgColor: AppColors.navyPrimary,
                      fontSize: 11,
                    ),
                  ],
                ],
              ),
              if (isSignedIn)
                ElevatedButton.icon(
                  onPressed: () => openForm(),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text(
                    'Thêm địa chỉ mới',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.navyPrimary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
            ],
          ),
          const Divider(height: 22),
          if (!isSignedIn)
            const Text(
              'Đăng nhập để lưu và quản lý các địa chỉ nhận hàng mặc định.',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.onSurfaceVariant,
              ),
            )
          else if (addresses.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Bạn chưa lưu địa chỉ nhận hàng nào. Thêm địa chỉ để thanh toán nhanh chỉ với 1 chạm.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            )
          else
            Column(
              children: [
                for (var i = 0; i < addresses.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _AddressItemRow(
                    addr: addresses[i],
                    onEdit: () => openForm(addresses[i]),
                    onDelete: () => ref
                        .read(firestoreProvider)
                        .collection('users')
                        .doc(uid)
                        .collection('addresses')
                        .doc(addresses[i].id)
                        .delete(),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _AddressItemRow extends StatelessWidget {
  const _AddressItemRow({
    required this.addr,
    required this.onEdit,
    required this.onDelete,
  });

  final SavedAddress addr;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: addr.isDefault ? AppColors.surfaceLow : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: addr.isDefault ? AppColors.navyPrimary : AppColors.line,
          width: addr.isDefault ? 1.3 : 1.0,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    CustomerBadge(
                      label: addr.label,
                      bgColor: Colors.white,
                      borderColor: AppColors.line2,
                      fgColor: AppColors.onSurface,
                      radius: 6,
                    ),
                    if (addr.isDefault)
                      const CustomerBadge(
                        label: 'MẶC ĐỊNH',
                        bgColor: AppColors.navyPrimary,
                        fgColor: Colors.white,
                        fontSize: 10,
                        radius: 6,
                        padding: EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${addr.receiverName} • ${addr.phone}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  addr.fullAddress,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Sửa địa chỉ',
            icon: const Icon(
              Icons.edit_outlined,
              size: 18,
              color: AppColors.navyPrimary,
            ),
            onPressed: onEdit,
          ),
          IconButton(
            tooltip: 'Xoá địa chỉ',
            icon: const Icon(
              Icons.delete_outline,
              size: 18,
              color: AppColors.crimson,
            ),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

class _SupportInfoCard extends StatelessWidget {
  const _SupportInfoCard({required this.storeSettings});

  final StoreSettings? storeSettings;

  @override
  Widget build(BuildContext context) {
    final hotline = (storeSettings?.phone.isNotEmpty ?? false)
        ? storeSettings!.phone
        : '1900 6868';
    final hours = (storeSettings?.openingHours.isNotEmpty ?? false)
        ? storeSettings!.openingHours
        : '08:00 - 21:30 (Tất cả các ngày)';

    return CustomerCard(
      padding: const EdgeInsets.all(20),
      radius: 16,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 14,
        runSpacing: 12,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.flameSoft,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.support_agent_outlined,
                  color: AppColors.flame,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hotline Hỗ Trợ VIP: $hotline',
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.onSurface,
                      ),
                    ),
                    Text(
                      'Thời gian phục vụ: $hours',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => context.go('/info/warranty'),
                icon: const Icon(Icons.verified_user_outlined, size: 16),
                label: const Text('Chính sách bảo hành'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.navyPrimary,
                  side: const BorderSide(color: AppColors.primaryFixed),
                  backgroundColor: AppColors.surfaceLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => context.go('/orders'),
                icon: const Icon(Icons.receipt_long_outlined, size: 16),
                label: const Text('Lịch sử đơn hàng'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.onSurface,
                  side: const BorderSide(color: AppColors.line2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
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
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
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
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                loyalty.progressCalloutText,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.onSurfaceVariant,
                ),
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
            backgroundColor: AppColors.navyPrimary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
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
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Quyền lợi: ${t.benefitSummary}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.onSurfaceVariant,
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
