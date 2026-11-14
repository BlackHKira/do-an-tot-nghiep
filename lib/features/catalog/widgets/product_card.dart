// lib/features/catalog/widgets/product_card.dart
// Product card — prototype §12.9 / pcard().
// Ảnh vuông 1:1 · tên 2 dòng · giá đỏ · chip tồn kho · nút Thêm vào giỏ.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../../../core/widgets/app_product_image.dart';
import '../../../models/catalog_item.dart';
import '../../../models/product.dart';
import '../catalog_providers.dart';

/// Chip tồn kho: hết hàng đỏ, sắp hết vàng, còn hàng xanh (prototype §12.9).
class StockChip extends StatelessWidget {
  const StockChip({required this.stockAvailable, super.key});

  final int stockAvailable;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, label) = switch (stockAvailable) {
      <= 0 => (AppColors.errLight, AppColors.errDark, 'Hết hàng'),
      <= 5 => (AppColors.warnLight, AppColors.warnDark, 'Sắp hết'),
      _ => (AppColors.okLight, AppColors.okDark, 'Còn hàng'),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class ProductCard extends StatelessWidget {
  const ProductCard({
    required this.item,
    required this.onTap,
    required this.onAddToCart,
    this.width,
    super.key,
  });

  final CatalogItem item;
  final VoidCallback onTap;
  final VoidCallback onAddToCart;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final product = item.product;

    return RepaintBoundary(
      child: SizedBox(
        width: width,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(AppTokens.radiusLarge),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: InkWell(
                  onTap: onTap,
                  child: ColoredBox(
                    color: const Color(0xFFF8FAFC),
                    child: ProductImage(product: product, cacheWidth: 360),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      onTap: onTap,
                      child: Text(
                        product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          height: 1.4,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink1,
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      formatPrice(product.price),
                      style: const TextStyle(
                        color: AppColors.errDark,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        StockChip(stockAvailable: item.stockAvailable),
                        const SizedBox(width: 4),
                        Flexible(
                          child: _AddToCartButton(
                            enabled: item.inStock,
                            onPressed: onAddToCart,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddToCartButton extends StatelessWidget {
  const _AddToCartButton({required this.enabled, required this.onPressed});

  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: enabled ? onPressed : null,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.brand600,
        disabledForegroundColor: AppColors.ink4,
        side: BorderSide(
          color: enabled ? AppColors.brand600 : AppColors.line2,
          width: 1.5,
        ),
        minimumSize: const Size(0, 30),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: LayoutBuilder(
        builder: (_, constraints) {
          if (!enabled) {
            return const Text(
              'Hết hàng',
              maxLines: 1,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
            );
          }
          return FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (constraints.maxWidth >= 76) ...[
                  const Icon(Icons.add_shopping_cart_rounded, size: 13.5),
                  const SizedBox(width: 4),
                ],
                const Text(
                  'Thêm vào giỏ',
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.1,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Ảnh sản phẩm từ [Product.imageData] hoặc stream [productImageProvider],
/// uỷ thác giải mã & bộ nhớ đệm cho [AppProductImage].
class ProductImage extends ConsumerWidget {
  const ProductImage({
    required this.product,
    this.customImageData,
    this.cacheWidth = 360,
    super.key,
  });

  final Product product;
  final String? customImageData;
  final int? cacheWidth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final embedded = customImageData ?? product.imageData;
    if (embedded != null) return _buildAppImage(embedded);

    final image = ref.watch(productImageProvider(product.id));
    final data = image.value;
    if (data != null) return _buildAppImage(data);

    if (image.isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(8),
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    return const _ImagePlaceholder();
  }

  Widget _buildAppImage(String raw) => AppProductImage(
        image: raw,
        fit: BoxFit.cover,
        cacheWidth: cacheWidth,
        fallback: const _ImagePlaceholder(),
      );
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder();

  @override
  Widget build(BuildContext context) =>
      const Center(child: Text('📦', style: TextStyle(fontSize: 44)));
}
