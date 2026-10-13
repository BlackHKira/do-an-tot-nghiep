// lib/models/product.dart
// Sản phẩm — map collection `products/{productId}` (api-spec §3.2).
// Lưu ý: tồn kho KHÔNG nằm trong doc này (bị Rules chặn tuyệt đối) —
// đọc ở collection `inventory/{productId}` (xem InventoryStock).

class Product {
  final String id;
  final String name;
  final String sku;
  final double price;
  final String categoryId;
  final bool isAvailable;
  /// Ảnh base64 (JPEG nén, ≤ 700 KB) — gói Spark không có Cloud Storage.
  final String? imageData;
  /// Mô tả dạng Markdown, seller nhập (≤ 5000 ký tự, chặn ở Rules).
  /// Null khi sản phẩm chưa có mô tả — Firestore không tạo field thừa.
  final String? description;

  const Product({
    required this.id,
    required this.name,
    required this.sku,
    required this.price,
    required this.categoryId,
    required this.isAvailable,
    this.imageData,
    this.description,
  });

  factory Product.fromFirestore(String id, Map<String, dynamic> data) {
    return Product(
      id: id,
      name: data['name'] as String? ?? '',
      sku: data['sku'] as String? ?? '',
      price: (data['price'] as num?)?.toDouble() ?? 0,
      categoryId: data['category_id'] as String? ?? '',
      isAvailable: data['is_available'] as bool? ?? false,
      imageData: data['image_data'] as String?,
      description: data['description'] is String ? data['description'] as String : null,
    );
  }
}
