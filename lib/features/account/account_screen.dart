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


part 'account_screen_sections.dart';
part 'account_screen_dialogs.dart';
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
