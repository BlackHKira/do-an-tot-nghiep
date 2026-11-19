// lib/features/shell/app_header.dart
// Header storefront — Stitch Tech Commerce Minimal (WebHeader, WebCategoryNav, MobileAppHeader).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/customer_tier.dart';
import '../../core/firebase_providers.dart';
import '../../core/theme.dart';
import '../../features/cart/cart_controller.dart';
import '../../features/catalog/catalog_providers.dart';
import '../../models/category.dart';
import '../../models/user_profile.dart';

/// Số điện thoại hotline mặc định trên header.
const storeHotline = '1900 6868';

class WebHeader extends ConsumerWidget {
  const WebHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(activeCategoriesProvider).value ?? [];

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            child: LayoutBuilder(
              builder: (context, constraints) {
                const brand = _BrandLockup();
                const actions = Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _HotlineBlock(),
                    SizedBox(width: 14),
                    _CartButton(),
                    SizedBox(width: 12),
                    _AccountPill(),
                  ],
                );

                if (constraints.maxWidth >= 1180) {
                  return Row(
                    children: [
                      brand,
                      const SizedBox(width: 24),
                      Expanded(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 480),
                            child: const _SearchBar(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 24),
                      actions,
                    ],
                  );
                }

                return Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 16,
                  runSpacing: 12,
                  children: [
                    brand,
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: const _SearchBar(),
                    ),
                    const Wrap(
                      spacing: 14,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _HotlineBlock(),
                        _CartButton(),
                        _AccountPill(),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.line),
          WebCategoryNav(categories: categories),
        ],
      ),
    );
  }
}

class _BrandLockup extends StatelessWidget {
  const _BrandLockup();

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => context.go('/'),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.navyPrimary, AppColors.brand700],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(10),
                boxShadow: AppTokens.cardShadows,
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.memory_rounded, color: Colors.white, size: 17),
                  SizedBox(width: 6),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'DHHSHOP',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                          height: 1.1,
                        ),
                      ),
                      Text(
                        'TECH & ELECTRONICS',
                        style: TextStyle(
                          color: AppColors.primaryFixed,
                          fontSize: 7,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.4,
                          height: 1.15,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            const Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DHHShop',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navyPrimary,
                    letterSpacing: -0.6,
                    height: 1.05,
                  ),
                ),
                Text(
                  'SMART ELECTRONICS',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.flame,
                    letterSpacing: 1.1,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchBar extends ConsumerStatefulWidget {
  const _SearchBar();

  @override
  ConsumerState<_SearchBar> createState() => _SearchBarState();
}

class _SearchBarState extends ConsumerState<_SearchBar> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  String? _categoryId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    try {
      final uri = GoRouterState.of(context).uri;
      if (uri.path == '/category') {
        final q = uri.queryParameters['q'] ?? '';
        final cat = uri.queryParameters['cat'];
        if (!_focusNode.hasFocus && _controller.text != q) {
          _controller.text = q;
        }
        if (_categoryId != cat) _categoryId = cat;
      }
    } catch (_) {}
  }

  void _submit() {
    final query = _controller.text.trim();
    final params = <String, String>{};
    if (query.isNotEmpty) params['q'] = query;
    if (_categoryId != null && _categoryId!.isNotEmpty) {
      params['cat'] = _categoryId!;
    }
    try {
      context.go('/category?${Uri(queryParameters: params).query}');
    } catch (_) {}
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 46,
      padding: const EdgeInsets.only(left: 14, right: 5, top: 4, bottom: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.search_rounded,
            size: 20,
            color: AppColors.outline,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Theme(
              data: AppTokens.light(),
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _submit(),
                cursorColor: AppColors.navyPrimary,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.onSurface,
                  fontWeight: FontWeight.w500,
                ),
                decoration: const InputDecoration(
                  hintText:
                      'Bạn cần tìm gì hôm nay? (MacBook, iPhone 16 Pro, Tai nghe...)',
                  hintStyle: TextStyle(
                    fontSize: 13,
                    color: AppColors.outline,
                    fontWeight: FontWeight.w400,
                  ),
                  filled: false,
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 8),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: AppColors.navyPrimary,
            borderRadius: BorderRadius.circular(9),
            child: InkWell(
              borderRadius: BorderRadius.circular(9),
              onTap: _submit,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                child: Text(
                  'Tìm kiếm',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HotlineBlock extends ConsumerWidget {
  const _HotlineBlock();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(storeSettingsProvider).value;
    final hotline =
        store?.phone.isNotEmpty == true ? store!.phone : storeHotline;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: const BoxDecoration(
            color: AppColors.flameSoft,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.support_agent_rounded,
            size: 19,
            color: AppColors.flame,
          ),
        ),
        const SizedBox(width: 9),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Tư vấn mua hàng',
              style: TextStyle(
                fontSize: 11.5,
                color: AppColors.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              hotline,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.flame,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _CartButton extends ConsumerWidget {
  const _CartButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(cartCountProvider);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.push('/cart'),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.line),
            boxShadow: AppTokens.cardShadows,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(
                    Icons.shopping_bag_outlined,
                    size: 21,
                    color: AppColors.navyPrimary,
                  ),
                  if (count > 0)
                    Positioned(
                      right: -6,
                      top: -5,
                      child: _cartCountBadge(count, compact: true),
                    ),
                ],
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Giỏ hàng',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    '$count món',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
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

class _AccountPill extends ConsumerWidget {
  const _AccountPill();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;
    final profile =
        user != null ? ref.watch(userProfileProvider(user.uid)).value : null;
    final loyalty =
        user != null ? ref.watch(currentCustomerLoyaltyProvider) : null;

    final String title;
    final String subtitle;
    final bool isVip;

    if (user == null) {
      title = 'Đăng nhập';
      subtitle = 'Tài khoản & Đơn hàng';
      isVip = false;
    } else {
      title = profile?.displayName.isNotEmpty == true
          ? profile!.displayName
          : (user.email?.split('@').first ?? 'Tài khoản');
      if (profile?.role == UserRole.admin) {
        subtitle = 'Admin System';
        isVip = false;
      } else if (profile?.role == UserRole.seller) {
        subtitle = 'Seller Hub';
        isVip = false;
      } else {
        subtitle = loyalty?.currentTier.label ?? 'Thành viên';
        isVip = true;
      }
    }

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.push(user == null ? '/login' : '/account'),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: AppColors.navyPrimary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.person_outline_rounded,
                  size: 20,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 9),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 130),
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isVip) ...[
                        const Icon(
                          Icons.stars_rounded,
                          size: 12,
                          color: AppColors.flame,
                        ),
                        const SizedBox(width: 3),
                      ],
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: isVip
                              ? AppColors.flame
                              : AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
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

class WebCategoryNav extends StatelessWidget {
  const WebCategoryNav({required this.categories, super.key});

  final List<Category> categories;

  @override
  Widget build(BuildContext context) {
    String? activeCat;
    try {
      final uri = GoRouterState.of(context).uri;
      if (uri.path == '/category') {
        activeCat = uri.queryParameters['cat'];
      }
    } catch (_) {}

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final category in categories)
            _CategoryNavItem(
              category: category,
              isActive: activeCat == category.id,
            ),
        ],
      ),
    );
  }
}

class _CategoryNavItem extends StatelessWidget {
  const _CategoryNavItem({
    required this.category,
    required this.isActive,
  });

  final Category category;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isActive ? AppColors.navyPrimary : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: () =>
            context.go('/category?cat=${Uri.encodeComponent(category.id)}'),
        borderRadius: BorderRadius.circular(8),
        hoverColor: AppColors.surfaceLow,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          child: Text(
            category.name.toUpperCase(),
            style: TextStyle(
              color: isActive ? Colors.white : AppColors.onSurface,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.1,
            ),
          ),
        ),
      ),
    );
  }
}

Widget _cartCountBadge(int count, {bool compact = false}) => Container(
      constraints: BoxConstraints(minWidth: compact ? 18 : 21),
      padding: compact
          ? const EdgeInsets.symmetric(horizontal: 4, vertical: 1)
          : const EdgeInsets.symmetric(horizontal: 6),
      height: compact ? 18 : 21,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.flameBright,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white, width: 1.5),
      ),
      child: Text(
        '$count',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Colors.white,
          fontSize: compact ? 10 : 11.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );

/// Header mobile — nền Navy #00288E, 3 gạch mở drawer · logo chính giữa · tìm kiếm & giỏ.
class MobileAppHeader extends ConsumerWidget {
  const MobileAppHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;
    final count = ref.watch(cartCountProvider);

    return Container(
      color: AppColors.navyPrimary,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: AppTokens.minTapTarget,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Row(
                children: [
                  Builder(
                    builder: (ctx) => IconButton(
                      icon: const Icon(Icons.menu_rounded, color: Colors.white),
                      tooltip: 'Danh mục sản phẩm',
                      onPressed: () => Scaffold.of(ctx).openDrawer(),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.search_rounded, color: Colors.white),
                    tooltip: 'Tìm kiếm sản phẩm',
                    onPressed: () => context.go('/category'),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      user == null ? Icons.login_rounded : Icons.person_outline,
                      color: Colors.white,
                    ),
                    tooltip: user == null ? 'Đăng nhập / Đăng ký' : 'Tài khoản',
                    onPressed: () =>
                        context.push(user == null ? '/login' : '/account'),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        const Icon(
                          Icons.shopping_cart_outlined,
                          color: Colors.white,
                        ),
                        if (count > 0)
                          Positioned(
                            right: -5,
                            top: -5,
                            child: _cartCountBadge(count, compact: true),
                          ),
                      ],
                    ),
                    tooltip: 'Giỏ hàng',
                    onPressed: () => context.push('/cart'),
                  ),
                  const SizedBox(width: 4),
                ],
              ),
              GestureDetector(
                onTap: () => context.go('/'),
                child: const Text(
                  'DHHShop',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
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
