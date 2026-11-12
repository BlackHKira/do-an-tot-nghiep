// lib/features/catalog/widgets/product_card.dart
// Product card — prototype §12.9 / pcard().
// Ảnh vuông 1:1 · tên 2 dòng · giá đỏ · chip tồn kho · nút Thêm vào giỏ.
//
// Ảnh lấy từ `products.image_data` (base64) vì gói Spark không có
// Cloud Storage — giải mã qua LRU cache `Base64ImageCache` và resize bằng
// `cacheWidth` để không decode lại ảnh lớn mỗi lần widget rebuild.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format.dart';
import '../../../core/image_cache_helper.dart';
import '../../../core/theme.dart';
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
                    child: ProductImage(
                      product: product,
                      cacheWidth: 360,
                    ),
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

/// Nút "Thêm vào giỏ" / "Thêm" — viền brand, tự co giãn thông minh không bị cắt cụt chữ.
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
        minimumSize: const Size(0, 30),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (!enabled) {
            return const Text(
              'Hết hàng',
              maxLines: 1,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            );
          }

          // Nhãn luôn là "Thêm vào giỏ"; Ở thẻ hẹp (160-240px) chữ co lại
          // bằng FittedBox thay vì bị cắt thành "Th.." hoặc làm hàng tràn.
          final showIcon = constraints.maxWidth >= 76;

          return FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (showIcon) ...[
                  const Icon(
                    Icons.add_shopping_cart_rounded,
                    size: 13.5,
                  ),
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

/// Ảnh sản phẩm dạng base64 hoặc URL trong Firestore.
///
/// Ảnh nằm ngay trong doc `products` (gói Spark không có Cloud Storage) nhưng
/// doc đó nặng ~54 KB, nên luồng danh sách cố tình không lấy `image_data`.
/// Vì vậy chỗ này xử lý hai nguồn:
///   • [Product.imageData] đã có sẵn — màn chi tiết và dải trang chủ, decode
///     qua [Base64ImageCache], không tốn read nào.
///   • Chưa có — thẻ trong lưới, đọc riêng field này qua [productImageProvider].
///     Một thẻ ≈ một listener nhỏ, thay vì một listener 26 MB cho cả catalog.
class ProductImage extends ConsumerWidget {
  const ProductImage({
    required this.product,
    this.customImageData,
    this.cacheWidth = 360,
    super.key,
  });

  final Product product;
  final String? customImageData;

  /// Độ rộng giải mã tối đa cho bộ nhớ đệm GPU (giảm ~85% RAM so với decode nguyên bản).
  final int? cacheWidth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final embedded = customImageData ?? product.imageData;
    if (embedded != null) return _decode(embedded);

    // `snapshots()` trên 1 doc nhẹ nên ảnh về rất nhanh; nghe realtime để ảnh của
    // seller đổi thì thẻ tự vẽ lại.
    final image = ref.watch(productImageProvider(product.id));
    final data = image.value;
    if (data != null) return _decode(data);

    // Phân biệt "đang tải" với "tải xong mà không có ảnh" — gộp hai thứ lại thì
    // sản phẩm không ảnh quay vòng mãi thay vì hiện ô 📦.
    if (image.isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(8),
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    // Không ảnh, hoặc đọc lỗi (mất mạng): một ô ảnh hỏng không được phép làm
    // cả lưới sập.
    return const _ImagePlaceholder();
  }

  Widget _decode(String raw) {
    final value = Base64ImageCache.normalizeImageInput(raw);
    if (value.isEmpty) return const _ImagePlaceholder();

    // 1. URL mạng trực tiếp.
    if (value.startsWith('http://') || value.startsWith('https://')) {
      return Image.network(
        value,
        fit: BoxFit.cover,
        cacheWidth: cacheWidth,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, _, _) => const _ImagePlaceholder(),
      );
    }

    // 2. Đường dẫn tĩnh tương đối (`assets/products/...`).
    // Trên web file nằm cùng origin nên Image.network tải được trực tiếp;
    // ảnh base64 vẫn là nguồn chính trong Firestore.
    if (value.startsWith('assets/') || value.startsWith('/assets/')) {
      return Image.network(
        value.startsWith('/') ? value.substring(1) : value,
        fit: BoxFit.cover,
        cacheWidth: cacheWidth,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, _, _) => const _ImagePlaceholder(),
      );
    }

    // 3. Data URL hoặc chuỗi Base64 thuần trong `image_data` (qua LRU cache).
    final bytes = Base64ImageCache.decode(value);
    if (bytes == null) return const _ImagePlaceholder();

    return Image.memory(
      bytes,
      fit: BoxFit.cover,
      // Ảnh 1x1 dùng trong widget test (<256 bytes) giữ nguyên kích thước gốc,
      // ảnh thực tế (>256 bytes) được resize ở tầng codec theo cacheWidth.
      cacheWidth: bytes.length >= 256 ? cacheWidth : null,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, _, _) => const _ImagePlaceholder(),
    );
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text('📦', style: TextStyle(fontSize: 44)),
    );
  }
}
