// lib/features/catalog/widgets/product_card.dart
// Product card — prototype §12.9 / pcard().
// Ảnh vuông 1:1 · tên 2 dòng · giá đỏ · chip tồn kho · nút Thêm vào giỏ.
//
// Ảnh lấy từ `products.image_data` (base64) vì gói Spark không có
// Cloud Storage — resize bằng cacheWidth để không decode ảnh 700 KB mỗi lần.

import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../models/catalog_item.dart';
import '../../../models/product.dart';
import '../../../core/theme.dart';

/// Chip tồn kho: hết hàng đỏ, sắp hết vàng, còn hàng xanh (prototype §12.9).
class StockChip extends StatelessWidget {
  const StockChip({required this.stockAvailable, super.key});

  final int stockAvailable;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, label) = switch (stockAvailable) {
      <= 0 => (const Color(0xFFFEE2E2), const Color(0xFFB91C1C), 'Hết hàng'),
      <= 5 => (const Color(0xFFFEF3C7), const Color(0xFFA16207), 'Sắp hết'),
      _ => (const Color(0xFFDCFCE7), const Color(0xFF15803D), 'Còn hàng'),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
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

  /// Bề rộng cố định — hàng carousel cần thẻ rộng đúng 1/5 khung nhìn.
  final double? width;

  @override
  Widget build(BuildContext context) {
    final product = item.product;

    return SizedBox(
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
                  child: ProductImage(product: product),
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
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    formatPrice(product.price),
                    style: const TextStyle(
                      color: Color(0xFFB91C1C),
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      StockChip(stockAvailable: item.stockAvailable),
                      const Spacer(),
                      _AddToCartButton(
                        enabled: item.inStock,
                        onPressed: onAddToCart,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Nút "Thêm vào giỏ" — viền brand, chữ hoa, co lại khi hết hàng.
class _AddToCartButton extends StatelessWidget {
  const _AddToCartButton({required this.enabled, required this.onPressed});

  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: enabled ? onPressed : null,
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF1D4ED8),
        disabledForegroundColor: const Color(0xFF94A3B8),
        side: BorderSide(
          color: enabled ? const Color(0xFF1D4ED8) : const Color(0xFFCBD5E1),
          width: 1.5,
        ),
        minimumSize: const Size(0, 28),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      child: Text(
        enabled ? '🛒 Thêm vào giỏ' : 'Hết hàng',
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

/// Ảnh sản phẩm dạng base64 trong Firestore.
class ProductImage extends StatelessWidget {
  const ProductImage({required this.product, super.key});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final raw = product.imageData;
    if (raw == null || raw.isEmpty) {
      return const Center(
        child: Text('📦', style: TextStyle(fontSize: 44)),
      );
    }

    ImageProvider provider;
    try {
      provider = MemoryImage(base64Decode(raw));
    } catch (_) {
      return const Center(child: Text('📦', style: TextStyle(fontSize: 44)));
    }

    return Image(
      image: ResizeImage(provider, width: 400),
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) =>
          const Center(child: Text('📦', style: TextStyle(fontSize: 44))),
    );
  }
}
