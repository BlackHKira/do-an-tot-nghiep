// lib/features/catalog/home_screen.dart
// Trang chủ storefront — prototype §5.2 / CW.home.
//
// Thứ tự khối: banner Flash Sale → 4 trust badge → dải kêu gọi tạo tài
// khoản → 11 hàng carousel theo danh mục → dải cam kết cửa hàng.
//
// Nhãn nav và icon danh mục lấy từ `categories` (schema chỉ có name +
// sort_order); tab danh mục con chưa dựng vì api-spec §3.2 chưa có trường
// `parent_id`.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/firebase_providers.dart';
import '../../features/cart/cart_controller.dart';
import '../../models/catalog_item.dart';
import '../../models/category.dart';
import 'catalog_providers.dart';
import 'widgets/product_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesProvider);
    final items = ref.watch(catalogItemsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: ListView(
        padding: const EdgeInsets.only(top: 15, bottom: 40),
        children: [
          const _FlashSaleBanner(),
          const SizedBox(height: 15),
          const _TrustRow(),
          const SizedBox(height: 22),
          const _AccountCallToAction(),
          const SizedBox(height: 26),
          ...categories.when(
            data: (list) => [
              for (final category in list) ...[
                _CategoryRow(category: category, items: items.value ?? []),
                const SizedBox(height: 26),
              ],
            ],
            loading: () => const [
              Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
            error: (e, _) => [
              Padding(
                padding: const EdgeInsets.all(32),
                child: Center(
                  child: Text(
                    'Không tải được sản phẩm.\n$e',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFFB91C1C)),
                  ),
                ),
              ),
            ],
          ),
          const _StorePromiseBanner(),
        ],
      ),
    );
  }
}

/// Banner Flash Sale — gradient #1d4ed8 → #7c3aed, không có ảnh sản phẩm,
/// bên phải là emoji 🔥 mờ (prototype §5.2).
class _FlashSaleBanner extends StatelessWidget {
  const _FlashSaleBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 196),
      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 26),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1D4ED8), Color(0xFF7C3AED)],
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'FLASH SALE 12 GIỜ',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Giảm đến 40% linh kiện chính hãng',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.7,
                ),
              ),
              const SizedBox(height: 6),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 620),
                child: Text(
                  'iPhone 15 Pro Max giảm 3.000.000₫ · SSD WD SN850X còn '
                  '1.899.000₫ · RAM Corsair DDR5 giảm 20%',
                  style: TextStyle(
                    color: Color(0xFFE0E7FF),
                    fontSize: 15.5,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
          Positioned(
            right: 44,
            bottom: -26,
            child: Text(
              '🔥',
              style: TextStyle(
                fontSize: 104,
                color: Colors.white.withValues(alpha: 0.28),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Hàng 4 ô cam kết — Chính hãng / Giao 24h / COD / Đổi trả.
class _TrustRow extends StatelessWidget {
  const _TrustRow();

  @override
  Widget build(BuildContext context) {
    const badges = [
      ('✅', 'Chính hãng 100%', 'Tem bảo hành đầy đủ'),
      ('🚚', 'Giao trong 24h', 'Nội thành Hà Nội'),
      ('💵', 'COD', 'Thanh toán khi nhận hàng'),
      ('↩', 'Đổi trả 7 ngày', 'Không cần lý do'),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth < 1000 ? 2 : 4;
        return GridView.count(
          crossAxisCount: columns,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 11,
          crossAxisSpacing: 11,
          childAspectRatio: columns == 4 ? 1.6 : 2.4,
          children: [
            for (final badge in badges)
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  borderRadius: BorderRadius.circular(14),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(badge.$1, style: const TextStyle(fontSize: 25)),
                    const SizedBox(height: 5),
                    Text(
                      badge.$2,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      badge.$3,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11.5,
                        height: 1.4,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Dải "Chưa có tài khoản DHHShop?" — ẩn đi khi đã đăng nhập.
class _AccountCallToAction extends ConsumerWidget {
  const _AccountCallToAction();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoggedIn = ref.watch(authStateProvider).value != null;
    if (isLoggedIn) return const SizedBox.shrink();

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        border: Border.all(color: const Color(0xFFCBD5E1)),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 10,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Chưa có tài khoản DHHShop?',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Đăng nhập hoặc tạo tài khoản để theo dõi đơn hàng, lưu địa '
                  'chỉ giao hàng và nhận thông báo khi hàng về kho.',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton(
                onPressed: () => context.push('/login'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF0F172A),
                  minimumSize: const Size(0, 40),
                  side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text('Đăng nhập', style: TextStyle(fontSize: 14)),
              ),
              const SizedBox(width: 9),
              FilledButton(
                onPressed: () => context.push('/login'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF1D4ED8),
                  minimumSize: const Size(0, 40),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text('Đăng ký miễn phí',
                    style: TextStyle(fontSize: 14)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Một hàng carousel của 1 danh mục — tối đa 10 sản phẩm, 5 thẻ/vuông nhìn.
class _CategoryRow extends ConsumerWidget {
  const _CategoryRow({required this.category, required this.items});

  final Category category;
  final List<CatalogItem> items;

  /// Thêm 1 đơn vị vào giỏ rồi báo bằng SnackBar — cùng cách báo với màn chi
  /// tiết sản phẩm. Không cần chặn vượt tồn: `ProductCard` đã khoá nút khi
  /// `!item.inStock` (product_card.dart), mà sản phẩm có tồn thì cộng 1 vẫn
  /// nằm trong số đang bán.
  void _addToCart(BuildContext context, WidgetRef ref, CatalogItem item) {
    ref.read(cartProvider.notifier).add(item.product.id);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Đã thêm ${item.product.name} vào giỏ'),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = items
        .where((item) => item.product.categoryId == category.id)
        .take(10)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${category.icon ?? ''} ${category.name}'.trim(),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
            ),
            TextButton(
              onPressed: () =>
                  context.go('/category?cat=${Uri.encodeComponent(category.id)}'),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF1D4ED8),
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'XEM TẤT CẢ →',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 11),
        if (products.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFE2E8F0)),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text(
              'Danh mục này chưa có sản phẩm.',
              style: TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              // 5 thẻ mỗi khung nhìn, khe 13px như prototype.
              final cardWidth = (constraints.maxWidth - 13 * 4) / 5;
              return SizedBox(
                height: 300,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  itemCount: products.length,
                  separatorBuilder: (_, index) => const SizedBox(width: 13),
                  itemBuilder: (context, index) {
                    final item = products[index];
                    return ProductCard(
                      item: item,
                      width: cardWidth < 168 ? 168 : cardWidth,
                      onTap: () => context.push(
                        '/product/${Uri.encodeComponent(item.product.id)}',
                      ),
                      onAddToCart: () => _addToCart(context, ref, item),
                    );
                  },
                ),
              );
            },
          ),
      ],
    );
  }
}

/// Dải cam kết cuối trang — gradient #0f172a → #334155 (prototype §5.2).
class _StorePromiseBanner extends StatelessWidget {
  const _StorePromiseBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 22),
      constraints: const BoxConstraints(minHeight: 126),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0F172A), Color(0xFF334155)],
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'CAM KẾT CỬA HÀNG',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Hoàn tiền 100% nếu sai cam kết',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Đền bằng tiền thật trong 24 giờ, không cần trả lại sản phẩm '
                'trước.',
                style: TextStyle(
                  color: Color(0xFFE0E7FF),
                  fontSize: 13.5,
                  height: 1.5,
                ),
              ),
            ],
          ),
          Positioned(
            right: 11,
            bottom: -16,
            child: Text(
              '🛡',
              style: TextStyle(
                fontSize: 74,
                color: Colors.white.withValues(alpha: 0.28),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
