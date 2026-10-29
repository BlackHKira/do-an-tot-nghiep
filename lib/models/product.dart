// lib/models/product.dart
// Sản phẩm — map collection `products/{productId}` (api-spec §3.2).
// Lưu ý: tồn kho KHÔNG nằm trong doc này (bị Rules chặn tuyệt đối) —
// đọc ở collection `inventory/{productId}` (xem InventoryStock).

class ProductOptionChoice {
  final String label;
  final double priceDiff;
  final String? imageData;

  const ProductOptionChoice({
    required this.label,
    this.priceDiff = 0.0,
    this.imageData,
  });

  factory ProductOptionChoice.fromMap(Map<String, dynamic> map) {
    final rawDiff = map['price_diff'];
    double diff = 0.0;
    if (rawDiff is num) {
      diff = rawDiff.toDouble();
    } else if (rawDiff is String) {
      diff = double.tryParse(rawDiff.replaceAll('.', '')) ?? 0.0;
    }
    return ProductOptionChoice(
      label: map['label'] as String? ?? '',
      priceDiff: diff,
      imageData: map['image_data'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
        'label': label,
        'price_diff': priceDiff,
        if (imageData != null && imageData!.isNotEmpty) 'image_data': imageData,
      };
}

class ProductOption {
  final String name;
  final String? type; // 'color', 'storage', 'ram', 'spec', etc.
  final List<ProductOptionChoice> choices;

  const ProductOption({
    required this.name,
    this.type,
    required this.choices,
  });

  factory ProductOption.fromMap(Map<String, dynamic> map) {
    final list = <ProductOptionChoice>[];
    if (map['choices'] is List) {
      for (final item in map['choices'] as List) {
        if (item is Map<String, dynamic>) {
          list.add(ProductOptionChoice.fromMap(item));
        } else if (item is Map) {
          list.add(ProductOptionChoice.fromMap(Map<String, dynamic>.from(item)));
        }
      }
    }
    return ProductOption(
      name: map['name'] as String? ?? '',
      type: map['type'] as String?,
      choices: list,
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        if (type != null) 'type': type,
        'choices': choices.map((c) => c.toMap()).toList(),
      };
}

class Product {
  final String id;
  final String name;
  final String sku;
  final double price;
  final String categoryId;
  final bool isAvailable;
  /// Ảnh chính base64 (JPEG nén, ≤ 700 KB) — gói Spark không có Cloud Storage.
  final String? imageData;
  /// Ảnh minh hoạ thứ 2 (nếu có).
  final String? imageData2;
  /// Danh sách tất cả ảnh minh hoạ của sản phẩm.
  final List<String> images;
  /// Mô tả dạng Markdown, seller nhập (≤ 5000 ký tự, chặn ở Rules).
  /// Null khi sản phẩm chưa có mô tả — Firestore không tạo field thừa.
  final String? description;
  /// Các nhóm tùy chọn / biến thể nâng cấp (màu sắc, RAM, ổ cứng SSD...).
  final List<ProductOption> options;

  const Product({
    required this.id,
    required this.name,
    required this.sku,
    required this.price,
    required this.categoryId,
    required this.isAvailable,
    this.imageData,
    this.imageData2,
    this.images = const <String>[],
    this.description,
    this.options = const <ProductOption>[],
  });

  factory Product.fromFirestore(String id, Map<String, dynamic> data) {
    final img1 = data['image_data'] as String?;
    final img2 = data['image_data_2'] as String?;
    final list = <String>[];
    if (img1 != null && img1.isNotEmpty) list.add(img1);
    if (img2 != null && img2.isNotEmpty && img2 != img1) list.add(img2);
    if (data['images'] is List) {
      for (final item in data['images'] as List) {
        if (item is String && item.isNotEmpty && !list.contains(item)) {
          list.add(item);
        }
      }
    }

    final optionsList = <ProductOption>[];
    if (data['options'] is List) {
      for (final item in data['options'] as List) {
        if (item is Map<String, dynamic>) {
          optionsList.add(ProductOption.fromMap(item));
        } else if (item is Map) {
          optionsList.add(ProductOption.fromMap(Map<String, dynamic>.from(item)));
        }
      }
    }

    return Product(
      id: id,
      name: data['name'] as String? ?? '',
      sku: data['sku'] as String? ?? '',
      price: (data['price'] as num?)?.toDouble() ?? 0,
      categoryId: data['category_id'] as String? ?? '',
      isAvailable: data['is_available'] as bool? ?? false,
      imageData: img1 ?? (list.isNotEmpty ? list.first : null),
      imageData2: img2 ?? (list.length > 1 ? list[1] : null),
      images: list,
      description: data['description'] is String ? data['description'] as String : null,
      options: optionsList,
    );
  }
}
