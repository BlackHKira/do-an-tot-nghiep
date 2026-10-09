// lib/features/shell/app_header.dart
// Header storefront â€” prototype Â§3.1 / Â§12.5.
// Web: topbar (web_top_bar.dart) + header tráº¯ng (logo Â· dropdown danh má»¥c Â·
// Ã´ tÃ¬m kiáº¿m + nÃºt kÃ­nh lÃºp Â· hotline Â· giá» kÃ¨m badge) + hÃ ng 11 danh má»¥c.
// Mobile: header ná»n xanh Ä‘áº­m cÃ³ 3 gáº¡ch Â· logo Â· Ä‘Äƒng nháº­p Â· giá».
//
// Sá»‘ tÃ i khoáº£n ngÃ¢n hÃ ng khÃ´ng hiá»‡n á»Ÿ Ä‘Ã¢y (xem web_top_bar.dart).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/firebase_providers.dart';
import '../../core/theme.dart';
import '../../features/cart/cart_controller.dart';
import '../../features/catalog/catalog_providers.dart';
import '../../models/category.dart';

const _brand600 = Color(0xFF1D4ED8);
const _brand700 = Color(0xFF1E40AF);
const _ink1 = Color(0xFF0F172A);
const _line = Color(0xFFE2E8F0);
const _line2 = Color(0xFFCBD5E1);

/// Sá»‘ Ä‘iá»‡n thoáº¡i hotline (prototype Â§3.1: 088.697.6868 á»Ÿ header).
const storeHotline = '088.697.6868';

class WebHeader extends ConsumerWidget {
  const WebHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesProvider).value ?? [];

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Logo Â· tÃ¬m kiáº¿m Â· hotline Â· giá».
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
                    text: TextSpan(
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: _ink1,
                        letterSpacing: -0.6,
                      ),
                      children: const [
                        TextSpan(text: 'DHH'),
                        TextSpan(
                          text: 'Shop',
                          style: TextStyle(color: _brand600),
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

/// Ã” tÃ¬m kiáº¿m gá»“m 3 khá»‘i ná»‘i liá»n: dropdown danh má»¥c + input + nÃºt kÃ­nh lÃºp.
class _SearchBar extends StatefulWidget {
  const _SearchBar();

  @override
  State<_SearchBar> createState() => _SearchBarState();
}

class _SearchBarState extends State<_SearchBar> {
  final _controller = TextEditingController();
  String? _categoryId;

  void _submit() {
    final query = _controller.text.trim();
    final params = <String, String>{};
    if (query.isNotEmpty) params['q'] = query;
    if (_categoryId != null && _categoryId!.isNotEmpty) {
      params['cat'] = _categoryId!;
    }
    context.go('/category?${Uri(queryParameters: params).query}');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 560,
      child: Row(
        children: [
          // Dropdown "Táº¥t cáº£ danh má»¥c"
          Container(
            width: 168,
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                top: BorderSide(color: _line2, width: 1.5),
                bottom: BorderSide(color: _line2, width: 1.5),
                left: BorderSide(color: _line2, width: 1.5),
              ),
              borderRadius: BorderRadius.horizontal(left: Radius.circular(9)),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                isExpanded: true,
                isDense: true,
                value: _categoryId,
                hint: const Text('Táº¥t cáº£ danh má»¥c',
                    style: TextStyle(fontSize: 14)),
                items: const [
                  DropdownMenuItem(
                    value: '',
                    child: Text('Táº¥t cáº£ danh má»¥c',
                        style: TextStyle(fontSize: 14)),
                  ),
                ],
                onChanged: (_) {},
              ),
            ),
          ),
          // Ã” nháº­p tá»« khoÃ¡
          Expanded(
            child: SizedBox(
              height: 44,
              child: TextField(
                controller: _controller,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _submit(),
                style: const TextStyle(fontSize: 14),
                decoration: const InputDecoration(
                  hintText: 'TÃ¬m kiáº¿m sáº£n pháº©m...',
                  hintStyle: TextStyle(fontSize: 14),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: EdgeInsets.symmetric(horizontal: 13),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.only(
                      topRight: Radius.zero,
                      bottomRight: Radius.zero,
                    ),
                    borderSide: BorderSide(color: _line2, width: 1.5),
                  ),
                ),
              ),
            ),
          ),
          // NÃºt kÃ­nh lÃºp â€” mÃ u #1e40af theo prototype
          Material(
            color: _brand700,
            borderRadius:
                const BorderRadius.horizontal(right: Radius.circular(9)),
            child: InkWell(
              onTap: _submit,
              child: const SizedBox(
                width: 60,
                height: 44,
                child: Center(
                  child: Text('ðŸ”', style: TextStyle(fontSize: 17)),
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
            border: Border.all(color: _line2, width: 1.5),
          ),
          child: const Center(
            child: Text('ðŸ“ž', style: TextStyle(fontSize: 15)),
          ),
        ),
        const SizedBox(width: 9),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Hotline mua hÃ ng',
                style: TextStyle(fontSize: 13, color: _ink1)),
            Text(
              storeHotline,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: _ink1,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// HÃ ng 11 danh má»¥c â€” prototype: ná»n tráº¯ng, nÃºt â˜° ná»n #0f172a,
/// 11 nÃºt cÃ²n láº¡i chá»¯ hoa trong suá»‘t (KHÃ”NG pháº£i ná»n Ä‘en).
class WebCategoryNav extends StatelessWidget {
  const WebCategoryNav({required this.categories, super.key});

  final List<Category> categories;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: _line)),
      ),
      padding: const EdgeInsets.only(bottom: 11),
      child: Wrap(
        spacing: 7,
        runSpacing: 7,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          // NÃºt má»Ÿ menu bay (mega menu) â€” táº¡m má»Ÿ mÃ n danh má»¥c.
          Material(
            color: _ink1,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              onTap: () => context.go('/category'),
              borderRadius: BorderRadius.circular(8),
              child: const SizedBox(
                height: 40,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 15),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('â˜°',
                          style: TextStyle(
                              color: Colors.white, fontSize: 12.5)),
                      SizedBox(width: 7),
                      Text(
                        'DANH Má»¤C Sáº¢N PHáº¨M',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          for (final category in categories)
            _CategoryNavButton(category: category),
        ],
      ),
    );
  }
}

class _CategoryNavButton extends StatelessWidget {
  const _CategoryNavButton({required this.category});

  final Category category;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.go(
        '/category?cat=${Uri.encodeComponent(category.id)}',
      ),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 40,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Text(
          // NhÃ£n nav viáº¿t hoa â€” schema chÆ°a cÃ³ nhÃ£n riÃªng nÃªn dÃ¹ng name.
          category.name.toUpperCase(),
          style: const TextStyle(
            color: _ink1,
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.1,
          ),
        ),
      ),
    );
  }
}

/// NÃºt giá» hÃ ng kÃ¨m badge â€” dÃ¹ng chung cho header web vÃ  mobile.
class _CartButton extends ConsumerWidget {
  const _CartButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(cartCountProvider);

    return OutlinedButton(
      onPressed: () => context.push('/cart'),
      style: OutlinedButton.styleFrom(
        foregroundColor: _ink1,
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        side: const BorderSide(color: _line2, width: 1.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(9),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('ðŸ›’ Giá» hÃ ng', style: TextStyle(fontSize: 14)),
          if (count > 0) ...[
            const SizedBox(width: 7),
            Container(
              constraints: const BoxConstraints(minWidth: 21),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              height: 21,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFDC2626),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$count',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// â”€â”€â”€ Mobile â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

/// Header mobile â€” ná»n brand Ä‘áº­m, 3 gáº¡ch má»Ÿ drawer Â· logo Â· Ä‘Äƒng nháº­p Â· giá».
class MobileAppHeader extends ConsumerWidget {
  const MobileAppHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;
    final count = ref.watch(cartCountProvider);

    return Container(
      color: const Color(0xFF1E40AF),
      child: SafeArea(
        child: SizedBox(
          height: AppTokens.minTapTarget,
          child: Row(
            children: [
              Builder(
                builder: (context) => IconButton(
                  icon: const Icon(Icons.menu, color: Colors.white),
                  tooltip: 'Danh má»¥c sáº£n pháº©m',
                  onPressed: () => Scaffold.of(context).openDrawer(),
                ),
              ),
              const Expanded(
                child: Text(
                  'DHHShop',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (user == null)
                TextButton(
                  onPressed: () => context.push('/login'),
                  child: const Text(
                    'ÄÄƒng nháº­p / ÄÄƒng kÃ½',
                    style: TextStyle(color: Colors.white, fontSize: 13),
                  ),
                )
              else
                IconButton(
                  icon: const Icon(Icons.person_outline, color: Colors.white),
                  tooltip: 'TÃ i khoáº£n',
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
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          constraints:
                              const BoxConstraints(minWidth: 16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDC2626),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '$count',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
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


