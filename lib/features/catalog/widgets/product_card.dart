// lib/features/catalog/widgets/product_card.dart
// Product card — Stitch Tech Commerce Minimal.
// Khung nền #FFFFFF + viền #E2E8F0 + vùng ảnh #F2F3FF + badge + StockChip + nút Thêm vào giỏ.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../../../core/widgets/app_product_image.dart';
import '../../../models/catalog_item.dart';
import '../../../models/product.dart';
import '../catalog_providers.dart';

/// Chip tồn kho chuẩn Stitch: còn hàng xanh ngọc, sắp hết hổ phách, hết hàng đỏ thẫm.
class StockChip extends StatelessWidget {
  const StockChip({required this.stockAvailable, super.key});

  final int stockAvailable;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, label) = switch (stockAvailable) {
      <= 0 => (const Color(0xFFFEE2E2), AppColors.crimson, 'Hết hàng'),
      <= 5 => (AppColors.amberBg, AppColors.amberWarn, 'Sắp hết'),
      _ => (AppColors.emeraldBg, AppColors.emerald, 'Còn hàng'),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5.5,
            height: 5.5,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: fg,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ProductCard extends StatefulWidget {
  const ProductCard({
    required this.item,
    required this.onTap,
    required this.onAddToCart,
    this.width,
    this.isFeatured = false,
    this.badgeLabel,
    super.key,
  });

  final CatalogItem item;
  final VoidCallback onTap;
  final VoidCallback onAddToCart;
  final double? width;
  final bool isFeatured;
  final String? badgeLabel;

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  bool _isCardHovered = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final product = item.product;
    final isFeatured = widget.isFeatured;
    final rawBadge = widget.badgeLabel?.trim();
    final topBadge = (rawBadge != null && rawBadge.isNotEmpty)
        ? rawBadge
        : (product.sku.trim().isNotEmpty ? product.sku.trim() : null);

    return RepaintBoundary(
      child: SizedBox(
        width: widget.width,
        child: MouseRegion(
          onEnter: (_) {
            if (!_isCardHovered) setState(() => _isCardHovered = true);
          },
          onExit: (_) {
            if (_isCardHovered) setState(() => _isCardHovered = false);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeInOut,
            decoration: BoxDecoration(
              color: AppColors.card,
              border: Border.all(
                color: _isCardHovered
                    ? AppColors.navyPrimary.withOpacity(0.35)
                    : (isFeatured ? AppColors.primaryFixed : AppColors.line),
                width: _isCardHovered ? 1.2 : 1.0,
              ),
              borderRadius: BorderRadius.circular(AppTokens.radiusLarge),
              boxShadow: _isCardHovered
                  ? const [
                      BoxShadow(
                        color: Color(0x140F172A),
                        blurRadius: 14,
                        offset: Offset(0, 4),
                      ),
                    ]
                  : AppTokens.cardShadows,
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: InkWell(
                    onTap: widget.onTap,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.surfaceLow,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ProductImage(product: product, cacheWidth: 360),
                            if (topBadge != null)
                              Positioned(
                                top: 6,
                                left: 6,
                                right: 6,
                                child: Align(
                                  alignment: Alignment.topLeft,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isFeatured
                                          ? AppColors.flame
                                          : AppColors.navyPrimary,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      topBadge,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.2,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      LayoutBuilder(
                        builder: (_, constraints) => Row(
                          children: [
                            Flexible(
                              child: StockChip(stockAvailable: item.stockAvailable),
                            ),
                            if (constraints.maxWidth >= 165) ...[
                              const SizedBox(width: 6),
                              const Flexible(
                                child: Align(
                                  alignment: Alignment.centerRight,
                                  child: Text(
                                    'Chính hãng',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 5),
                      InkWell(
                        onTap: widget.onTap,
                        child: Text(
                          product.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.3,
                            fontWeight: FontWeight.w700,
                            color: isFeatured
                                ? AppColors.navyPrimary
                                : AppColors.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatPrice(product.price),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.flame,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 7),
                      _AddToCartButton(
                        enabled: item.inStock,
                        isFeatured: isFeatured,
                        onPressed: widget.onAddToCart,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AddToCartButton extends StatefulWidget {
  const _AddToCartButton({
    required this.enabled,
    required this.isFeatured,
    required this.onPressed,
  });

  final bool enabled;
  final bool isFeatured;
  final VoidCallback onPressed;

  @override
  State<_AddToCartButton> createState() => _AddToCartButtonState();
}

class _AddToCartButtonState extends State<_AddToCartButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.enabled;
    final isHovered = _isHovered && enabled;

    final bgColor = !enabled
        ? AppColors.surfaceLow
        : (isHovered ? AppColors.navyPrimary : AppColors.surfaceContainer);
    final fgColor = !enabled
        ? AppColors.outline
        : (isHovered ? Colors.white : AppColors.navyPrimary);

    return MouseRegion(
      onEnter: (_) {
        if (!_isHovered) setState(() => _isHovered = true);
      },
      onExit: (_) {
        if (_isHovered) setState(() => _isHovered = false);
      },
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeInOut,
        width: double.infinity,
        height: 32,
        child: TextButton(
          onPressed: enabled ? widget.onPressed : null,
          style: TextButton.styleFrom(
            backgroundColor: bgColor,
            disabledBackgroundColor: AppColors.surfaceLow,
            foregroundColor: fgColor,
            disabledForegroundColor: AppColors.outline,
            minimumSize: const Size(0, 32),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: enabled && !isHovered
                  ? const BorderSide(color: AppColors.primaryFixed)
                  : (isHovered
                      ? const BorderSide(color: AppColors.navyPrimary)
                      : BorderSide.none),
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (enabled) ...[
                  Icon(
                    Icons.add_shopping_cart_rounded,
                    size: 13.5,
                    color: fgColor,
                  ),
                  const SizedBox(width: 5),
                ],
                Text(
                  enabled ? 'Thêm vào giỏ' : 'Hết hàng',
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.1,
                    color: fgColor,
                  ),
                ),
              ],
            ),
          ),
        ),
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
