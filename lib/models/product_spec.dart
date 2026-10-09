// lib/models/product_spec.dart
// Thông số kỹ thuật — map subcollection `products/{id}/specs/{specKey}`.

class ProductSpec {
  final String key;
  final String value;

  const ProductSpec({required this.key, required this.value});

  factory ProductSpec.fromFirestore(String key, Map<String, dynamic> data) {
    return ProductSpec(
      key: key,
      value: data['value'] as String? ?? '',
    );
  }
}
