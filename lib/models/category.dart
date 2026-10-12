// lib/models/category.dart
// Danh mục sản phẩm — map collection `categories/{catId}` (api-spec §3.2).
//
// Schema bắt buộc chỉ có `name` + `sort_order`. Ba trường dưới là **tuỳ chọn**:
// prototype cần nhãn nav, emoji icon và danh mục con, nhưng api-spec §3.2
// chưa khai báo. Nếu thiếu thì UI tự lấy `name` thay thế.

class Category {
  final String id;
  final String name;
  final int sortOrder;

  /// Slug dùng cho route `/category?cat=<slug>` — tuỳ chọn.
  final String? slug;

  /// Emoji icon hiện trên nav và tiêu đề hàng carousel — tuỳ chọn.
  final String? icon;

  /// Danh mục cha (để dựng menu 2 cấp) — tuỳ chọn, schema chưa có.
  final String? parentId;

  const Category({
    required this.id,
    required this.name,
    this.sortOrder = 0,
    this.slug,
    this.icon,
    this.parentId,
  });

  factory Category.fromFirestore(String id, Map<String, dynamic> data) {
    return Category(
      id: id,
      name: data['name'] as String? ?? '',
      sortOrder: (data['sort_order'] as num?)?.toInt() ?? 0,
      slug: data['slug'] as String?,
      icon: data['icon'] as String?,
      parentId: data['parent_id'] as String?,
    );
  }
}
