// lib/features/shell/app_header.dart
// Header storefront — prototype §3.1 / §12.5 (WebHeader, WebCategoryNav, MobileAppHeader).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/firebase_providers.dart';
import '../../core/theme.dart';
import '../../features/cart/cart_controller.dart';
import '../../features/catalog/catalog_providers.dart';
import '../../models/category.dart';

/// Số điện thoại hotline (prototype §3.1: 088.697.6868 ở header).
const storeHotline = '088.697.6868';

class WebHeader extends ConsumerWidget {
  const WebHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(activeCategoriesProvider).value ?? [];

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 20,
            runSpacing: 12,
            children: [
              MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: () => context.go('/'),
                  child: RichText(
                    text: const TextSpan(
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink1,
                        letterSpacing: -0.6,
                      ),
                      children: [
                        TextSpan(text: 'DHH'),
                        TextSpan(
                          text: 'Shop',
                          style: TextStyle(color: AppColors.brand600),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const _SearchBar(),
              const _HotlineBlock(),
              const _CartButton(),
            ],
          ),
          const SizedBox(height: 11),
          WebCategoryNav(categories: categories),
        ],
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
  String? _categoryId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    try {
      final uri = GoRouterState.of(context).uri;
      if (uri.path == '/category') {
        final q = uri.queryParameters['q'] ?? '';
        final cat = uri.queryParameters['cat'];
        if (_controller.text != q) _controller.text = q;
        if (_categoryId != cat) _categoryId = cat;
      }
    } catch (_) {}
  }

  void _submit(String? categoryId) {
    final query = _controller.text.trim();
    final params = <String, String>{};
    if (query.isNotEmpty) params['q'] = query;
    if (categoryId != null && categoryId.isNotEmpty) params['cat'] = categoryId;
    try {
      context.go('/category?${Uri(queryParameters: params).query}');
    } catch (_) {}
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  OutlineInputBorder _searchInputBorder([Color color = AppColors.line2]) =>
      OutlineInputBorder(
        borderRadius: const BorderRadius.only(
          topRight: Radius.zero,
          bottomRight: Radius.zero,
        ),
        borderSide: BorderSide(color: color, width: 1.5),
      );

  @override
  Widget build(BuildContext context) {
    final categories =
        ref.watch(activeCategoriesProvider).value ?? const <Category>[];
    final selected = _categoryId != null &&
            _categoryId!.isNotEmpty &&
            categories.any((c) => c.id == _categoryId)
        ? _categoryId!
        : '';

    const inputTextStyle = TextStyle(
      fontSize: 14,
      color: AppColors.ink1,
      fontWeight: FontWeight.w600,
    );
    const borderSide = BorderSide(color: AppColors.line2, width: 1.5);

    return SizedBox(
      width: 560,
      child: Row(
        children: [
          Container(
            width: 168,
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: borderSide, bottom: borderSide, left: borderSide),
              borderRadius: BorderRadius.horizontal(left: Radius.circular(9)),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                isExpanded: true,
                isDense: true,
                value: selected,
                style: inputTextStyle,
                hint: const Text('Tất cả danh mục', style: inputTextStyle),
                items: [
                  const DropdownMenuItem(
                    value: '',
                    child: Text('Tất cả danh mục', style: inputTextStyle),
                  ),
                  for (final category in categories)
                    DropdownMenuItem(
                      value: category.id,
                      child: Text(
                        category.name,
                        style: inputTextStyle,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) {
                  final newCat =
                      (value != null && value.isNotEmpty) ? value : null;
                  setState(() => _categoryId = newCat);
                  try {
                    if (GoRouterState.of(context).matchedLocation == '/category') {
                      _submit(newCat);
                    }
                  } catch (_) {}
                },
              ),
            ),
          ),
          Expanded(
            child: SizedBox(
              height: 44,
              child: Theme(
                data: AppTokens.light(),
                child: TextField(
                  controller: _controller,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _submit(selected.isEmpty ? null : selected),
                  cursorColor: AppColors.brand700,
                  style: inputTextStyle,
                  decoration: InputDecoration(
                    hintText: 'Tìm kiếm sản phẩm...',
                    hintStyle: const TextStyle(
                      fontSize: 14,
                      color: AppColors.ink3,
                      fontWeight: FontWeight.normal,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 13),
                    border: _searchInputBorder(),
                    enabledBorder: _searchInputBorder(),
                    focusedBorder: _searchInputBorder(AppColors.brand700),
                  ),
                ),
              ),
            ),
          ),
          Material(
            color: AppColors.brand700,
            borderRadius:
                const BorderRadius.horizontal(right: Radius.circular(9)),
            child: InkWell(
              onTap: () => _submit(selected.isEmpty ? null : selected),
              child: const SizedBox(
                width: 60,
                height: 44,
                child: Center(
                  child: Text('🔍', style: TextStyle(fontSize: 17)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HotlineBlock extends StatelessWidget {
  const _HotlineBlock();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.line2, width: 1.5),
          ),
          child: const Center(child: Text('📞', style: TextStyle(fontSize: 15))),
        ),
        const SizedBox(width: 9),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Hotline mua hàng',
                style: TextStyle(fontSize: 13, color: AppColors.ink1)),
            Text(
              storeHotline,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: AppColors.ink1,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class WebCategoryNav extends StatelessWidget {
  const WebCategoryNav({required this.categories, super.key});

  final List<Category> categories;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      padding: const EdgeInsets.only(bottom: 11),
      child: Wrap(
        spacing: 7,
        runSpacing: 7,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final category in categories)
            InkWell(
              onTap: () => context
                  .go('/category?cat=${Uri.encodeComponent(category.id)}'),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: SizedBox(
                  height: 40,
                  child: Align(
                    widthFactor: 1,
                    child: Text(
                      category.name.toUpperCase(),
                      style: const TextStyle(
                        color: AppColors.ink1,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.1,
                      ),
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

Widget _cartCountBadge(int count, {bool compact = false}) => Container(
      constraints: BoxConstraints(minWidth: compact ? 16 : 21),
      padding: compact
          ? const EdgeInsets.all(3)
          : const EdgeInsets.symmetric(horizontal: 6),
      height: compact ? null : 21,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.err,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '$count',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Colors.white,
          fontSize: compact ? 10 : 12,
          fontWeight: compact ? FontWeight.bold : FontWeight.w800,
        ),
      ),
    );

class _CartButton extends ConsumerWidget {
  const _CartButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(cartCountProvider);

    return OutlinedButton(
      onPressed: () => context.push('/cart'),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.ink1,
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        side: const BorderSide(color: AppColors.line2, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('🛒 Giỏ hàng', style: TextStyle(fontSize: 14)),
          if (count > 0) ...[
            const SizedBox(width: 7),
            _cartCountBadge(count),
          ],
        ],
      ),
    );
  }
}

/// Header mobile — nền brand đậm, 3 gạch mở drawer · logo · đăng nhập · giỏ.
class MobileAppHeader extends ConsumerWidget {
  const MobileAppHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;
    final count = ref.watch(cartCountProvider);

    return Container(
      color: AppColors.brand700,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: AppTokens.minTapTarget,
          child: Row(
            children: [
              Builder(
                builder: (ctx) => IconButton(
                  icon: const Icon(Icons.menu, color: Colors.white),
                  tooltip: 'Danh mục sản phẩm',
                  onPressed: () => Scaffold.of(ctx).openDrawer(),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () => context.go('/'),
                  child: const Text(
                    'DHHShop',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              if (user == null)
                TextButton(
                  onPressed: () => context.push('/login'),
                  child: const Text(
                    'Đăng nhập / Đăng ký',
                    style: TextStyle(color: Colors.white, fontSize: 13),
                  ),
                )
              else
                IconButton(
                  icon: const Icon(Icons.person_outline, color: Colors.white),
                  tooltip: 'Tài khoản',
                  onPressed: () => context.push('/account'),
                ),
              IconButton(
                icon: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Icon(Icons.shopping_cart_outlined,
                        color: Colors.white),
                    if (count > 0)
                      Positioned(
                        right: -4,
                        top: -4,
                        child: _cartCountBadge(count, compact: true),
                      ),
                  ],
                ),
                onPressed: () => context.push('/cart'),
              ),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }
}
