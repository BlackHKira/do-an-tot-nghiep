// lib/models/category.dart
// Danh mục sản phẩm — map collection `categories/{catId}` (api-spec §3.2).

class Category {
  final String id;
  final String name;
  final int sortOrder;

  const Category({
    required this.id,
    required this.name,
    this.sortOrder = 0,
  });

  factory Category.fromFirestore(String id, Map<String, dynamic> data) {
    return Category(
      id: id,
      name: data['name'] as String? ?? '',
      sortOrder: (data['sort_order'] as num?)?.toInt() ?? 0,
    );
  }
}
