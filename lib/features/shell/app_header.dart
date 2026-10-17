// lib/features/shell/app_header.dart
// Header storefront — prototype §3.1 / §12.5.
// Web: topbar (web_top_bar.dart) + header trắng (logo · dropdown danh mục ·
// ô tìm kiếm + nút kính lúp · hotline · giỏ kèm badge) + hàng 11 danh mục.
// Mobile: header nền xanh đậm có 3 gạch · logo · đăng nhập · giỏ.
//
// Số tài khoản ngân hàng không hiện ở đây (xem web_top_bar.dart).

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

/// Số điện thoại hotline (prototype §3.1: 088.697.6868 ở header).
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
          // Logo · tìm kiếm · hotline · giỏ.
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

/// Ô tìm kiếm gồm 3 khối nối liền: dropdown danh mục + input + nút kính lúp.
///
/// Dropdown lấy danh sách thật từ `categoriesProvider` — trước đó chỉ có một
/// item "Tất cả danh mục" nên không lọc được. Chọn xong bấm kính lúp thì
/// `_submit()` ghép `cat` vào URL của `/category`.
class _SearchBar extends ConsumerStatefulWidget {
  const _SearchBar();

  @override
  ConsumerState<_SearchBar> createState() => _SearchBarState();
}

class _SearchBarState extends ConsumerState<_SearchBar> {
  final _controller = TextEditingController();

  /// `null` = chưa chọn (xem tất cả). Rỗng = chọn "Tất cả danh mục".
  String? _categoryId;

  void _submit(String? categoryId) {
    final query = _controller.text.trim();
    final params = <String, String>{};
    if (query.isNotEmpty) params['q'] = query;
    if (categoryId != null && categoryId.isNotEmpty) {
      params['cat'] = categoryId;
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
    final categories = ref.watch(categoriesProvider).value ?? const <Category>[];

    // Danh mục đang chọn có thể không còn trong kho mới (đổi danh mục chẳng
    // hạn) — lỡ thì `value` không khớp item nào và DropdownButton ném assert.
    // Rút về `null` nghĩa là xem tất cả, cũng khớp với dữ liệu đang có.
    final selected = _categoryId != null &&
            categories.any((c) => c.id == _categoryId)
        ? _categoryId
        : null;

    return SizedBox(
      width: 560,
      child: Row(
        children: [
          // Dropdown "Tất cả danh mục"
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
                value: selected,
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF0F172A),
                  fontWeight: FontWeight.w600,
                ),
                hint: const Text('Tất cả danh mục',
                    style: TextStyle(
                      fontSize: 14,
                      color: Color(0xFF0F172A),
                      fontWeight: FontWeight.w600,
                    )),
                items: [
                  DropdownMenuItem(
                    value: selected ?? '',
                    child: const Text('Tất cả danh mục',
                        style: TextStyle(
                          fontSize: 14,
                          color: Color(0xFF0F172A),
                          fontWeight: FontWeight.w600,
                        )),
                  ),
                  for (final category in categories)
                    DropdownMenuItem(
                      value: category.id,
                      child: Text(
                        category.name,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF0F172A),
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) => setState(() => _categoryId = value),
              ),
            ),
          ),
          // Ô nhập từ khoá
          Expanded(
            child: SizedBox(
              height: 44,
              child: Theme(
                data: AppTokens.light(),
                child: TextField(
                  controller: _controller,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _submit(selected),
                  cursorColor: _brand700,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF0F172A),
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Tìm kiếm sản phẩm...',
                    hintStyle: TextStyle(
                      fontSize: 14,
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.normal,
                    ),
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
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.only(
                        topRight: Radius.zero,
                        bottomRight: Radius.zero,
                      ),
                      borderSide: BorderSide(color: _line2, width: 1.5),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.only(
                        topRight: Radius.zero,
                        bottomRight: Radius.zero,
                      ),
                      borderSide: BorderSide(color: _brand700, width: 1.5),
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Nút kính lúp — màu #1e40af theo prototype
          Material(
            color: _brand700,
            borderRadius:
                const BorderRadius.horizontal(right: Radius.circular(9)),
            child: InkWell(
              onTap: () => _submit(selected),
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
            border: Border.all(color: _line2, width: 1.5),
          ),
          child: const Center(
            child: Text('📞', style: TextStyle(fontSize: 15)),
          ),
        ),
        const SizedBox(width: 9),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Hotline mua hàng',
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

/// Hàng 11 danh mục — prototype: nền trắng, nút ☰ nền #0f172a,
/// 11 nút còn lại chữ hoa trong suốt (KHÔNG phải nền đen).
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
          // Nút mở menu bay (mega menu) — tạm mở màn danh mục.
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
                      Text('☰',
                          style: TextStyle(
                              color: Colors.white, fontSize: 12.5)),
                      SizedBox(width: 7),
                      Text(
                        'DANH MỤC SẢN PHẨM',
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
      // KHÔNG đặt `alignment` ở đây. Container có alignment mà không có
      // width/height sẽ giãn hết bề rộng cho — trong `Wrap` nghĩa là mỗi
      // danh mục một dòng, hàng cao lệch ~440px và đẩy hết nội dung màn ra
      // ngoài khung nhìn. Bỏ alignment thì Container ôm sát chữ, đúng như
      // nút ☰ ngay bên cạnh (dùng Row + MainAxisSize.min).
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Text(
          // Nhãn nav viết hoa — schema chưa có nhãn riêng nên dùng name.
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

/// Nút giỏ hàng kèm badge — dùng chung cho header web và mobile.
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
          const Text('🛒 Giỏ hàng', style: TextStyle(fontSize: 14)),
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

// ─── Mobile ───────────────────────────────────────────────────────────────

/// Header mobile — nền brand đậm, 3 gạch mở drawer · logo · đăng nhập · giỏ.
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
                  tooltip: 'Danh mục sản phẩm',
                  onPressed: () => Scaffold.of(context).openDrawer(),
                ),
              ),
              Expanded(
                // Logo phải bấm được như logo web (`WebHeader` dòng 48) —
                // trước đây đây là `Text` trần nên chạm vô không có phản hồi.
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


