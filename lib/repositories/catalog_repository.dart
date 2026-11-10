// lib/repositories/catalog_repository.dart
// Lớp truy cập Firestore cho catalog — chỉ đọc (CRUD thuộc Seller Panel, GĐ2).
// Tồn kho đọc realtime từ collection `inventory` (public read theo Rules),
// ghép vào luồng sản phẩm ở tầng provider.
//
// Hạn chế đã biết: ảnh base64 ~54 KB/doc nên **không được** đọc toàn bộ
// collection `products` trong một listener. 500 doc ≈ 26 MB, vượt trần 10 MiB
// của một response Firestore → stream fail → màn hiện trống và không báo lỗi.
// Đọc theo từng danh mục, giới hạn số doc (xem [categoryShowcaseStream]).

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/format.dart';
import '../models/category.dart';
import '../models/inventory_stock.dart';
import '../models/product.dart';
import '../models/product_spec.dart';
import '../models/user_profile.dart';

class CatalogRepository {
  CatalogRepository(this._firestore);

  final FirebaseFirestore _firestore;

  static const Duration _searchCacheTtl = Duration(minutes: 5);
  List<Product>? _cachedCatalogProducts;
  DateTime? _catalogCacheTime;

  /// Xoá bộ nhớ đệm tìm kiếm sản phẩm (gọi khi Seller thêm/sửa sản phẩm hoặc người dùng bấm Thử lại).
  void invalidateProductCache() {
    _cachedCatalogProducts = null;
    _catalogCacheTime = null;
  }

  /// Tải danh sách sản phẩm phục vụ tìm kiếm với cơ chế In-Memory Cache (TTL 5 phút)
  /// để tránh đọc lại 200+ doc Firestore mỗi lần người dùng gõ từ khóa mới.
  Future<List<Product>> fetchAllProducts({
    int limit = 200,
    bool forceRefresh = false,
  }) async {
    final now = DateTime.now();
    if (!forceRefresh &&
        _cachedCatalogProducts != null &&
        _catalogCacheTime != null &&
        now.difference(_catalogCacheTime!) < _searchCacheTtl) {
      return _cachedCatalogProducts!;
    }

    final snapshot = await _firestore.collection('products').limit(limit).get();
    final list = snapshot.docs
        .map((doc) => Product.fromFirestore(doc.id, doc.data()))
        .where((p) => p.isAvailable)
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));

    _cachedCatalogProducts = list;
    _catalogCacheTime = now;
    return list;
  }

  /// Collection `categories` — danh mục hiển thị trên storefront.
  Stream<List<Category>> categoriesStream() {
    return _firestore
        .collection('categories')
        .orderBy('sort_order')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Category.fromFirestore(doc.id, doc.data()))
            .toList());
  }

  /// Nhóm sản phẩm theo danh mục — phục vụ dải trang chủ và lưới "sản phẩm cùng
  /// nhóm" ở màn chi tiết.
  ///
  /// Ba ràng buộc đã học được từ lỗi trang chủ trắng:
  ///
  /// 1. **Không có truy vấn "toàn bộ sản phẩm"**. 500 doc × ảnh base64 trung
  ///    bình 54 KB ≈ 26 MB, vượt trần 10 MiB của một response Firestore nên
  ///    `snapshots()` fail và trang hiện trống im lặng. Đọc *ít doc theo từng
  ///    danh mục* thì mỗi listener nhỏ và luôn an toàn.
  /// 2. **Không `orderBy`** — orderBy sẽ đòi composite index mới
  ///    (category_id + is_available + sort_order) mà `firestore.indexes.json`
  ///    chưa có, mà CD lại không deploy được index (thiếu Service Usage).
  ///    Hai điều kiện bằng thì Firestore tự ghép single-field index, nên sắp xếp
  ///    lại ở client trên tối đa [limit] doc — không tốn gì.
  /// 3. `excludeId` lọc ở client chứ không `.where('id','!=')`, vì cái đó cũng
  ///    kéo theo composite index. Vì vậy lấy dư một doc rồi cắt.
  Stream<List<Product>> categoryShowcaseStream(
    String categoryId, {
    int limit = 10,
    String? excludeId,
  }) {
    final fetch = excludeId == null ? limit : limit + 1;

    return _firestore
        .collection('products')
        .where('category_id', isEqualTo: categoryId)
        .where('is_available', isEqualTo: true)
        .limit(fetch)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Product.fromFirestore(doc.id, doc.data()))
            .where((p) => p.id != excludeId)
            .take(limit)
            .toList()
          ..sort((a, b) => a.name.compareTo(b.name)));
  }

  /// Ảnh của đúng một sản phẩm — dùng cho thẻ trong lưới, nơi cần ảnh hiện mà
  /// không kéo cả catalog về.
  /// Danh sách sản phẩm thuộc một danh mục — dùng cho màn Danh mục (GĐ2.1).
  ///
  /// respecting Firestore payload limits, returns up to [limit] docs then sort by name client-side.
  Stream<List<Product>> productsByCategoryStream(String categoryId, {int limit = 50}) {
    return _firestore
        .collection('products')
        .where('category_id', isEqualTo: categoryId)
        .where('is_available', isEqualTo: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => Product.fromFirestore(doc.id, doc.data()))
          .toList()
        ..sort((a, b) => a.name.compareTo(b.name));
      return list;
    });
  }

  /// Tìm kiếm sản phẩm theo từ khóa (tên/SKU) — sử dụng bộ nhớ đệm [fetchAllProducts]
  /// và chuẩn hoá tiếng Việt không dấu ([normalizeSearch]) để lọc tức thì ở client.
  Future<List<Product>> searchProducts(
    String query, {
    int limit = 200,
    bool forceRefresh = false,
  }) async {
    final allProducts = await fetchAllProducts(
      limit: limit,
      forceRefresh: forceRefresh,
    );
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return allProducts;
    }
    final lower = trimmed.toLowerCase();
    final normQuery = normalizeSearch(trimmed);

    return allProducts.where((p) {
      final nameLower = p.name.toLowerCase();
      final skuLower = p.sku.toLowerCase();
      if (nameLower.contains(lower) || skuLower.contains(lower)) {
        return true;
      }
      if (normQuery.isNotEmpty) {
        return normalizeSearch(p.name).contains(normQuery) ||
            normalizeSearch(p.sku).contains(normQuery);
      }
      return false;
    }).toList();
  }

  Stream<String?> productImageStream(String productId) {
    return _firestore
        .collection('products')
        .doc(productId)
        .snapshots()
        .map((doc) => doc.data()?['image_data'] as String?);
  }

  /// Chi tiết một sản phẩm.
  Future<Product?> fetchProduct(String productId) async {
    final doc = await _firestore.collection('products').doc(productId).get();
    if (!doc.exists) return null;
    return Product.fromFirestore(doc.id, doc.data()!);
  }

  /// Thông số kỹ thuật — subcollection `products/{id}/specs`.
  Future<List<ProductSpec>> fetchSpecs(String productId) async {
    final snapshot = await _firestore
        .collection('products')
        .doc(productId)
        .collection('specs')
        .get();
    return snapshot.docs
        .map((doc) => ProductSpec.fromFirestore(doc.id, doc.data()))
        .toList();
  }

  /// Tồn kho realtime toàn catalog — một listener cho mọi sản phẩm,
  /// ghép theo productId ở tầng provider (1 read/doc mỗi lần thay đổi).
  Stream<Map<String, InventoryStock>> inventoryStream() {
    return _firestore
        .collection('inventory')
        .snapshots()
        .map((snapshot) => {
              for (final doc in snapshot.docs)
                doc.id: InventoryStock.fromFirestore(doc.id, doc.data()),
            });
  }

  /// Tồn kho realtime của một sản phẩm — dùng ở màn chi tiết.
  Stream<InventoryStock?> stockStream(String productId) {
    return _firestore
        .collection('inventory')
        .doc(productId)
        .snapshots()
        .map((doc) =>
            doc.exists ? InventoryStock.fromFirestore(doc.id, doc.data()!) : null);
  }

  /// Hồ sơ người dùng — dùng cho RouteGuard và màn Cá nhân.
  Stream<UserProfile?> userProfileStream(String uid) {
    return _firestore.collection('users').doc(uid).snapshots().map(
        (doc) => doc.exists ? UserProfile.fromFirestore(doc.id, doc.data()!) : null);
  }

  /// Cấu hình cửa hàng (tên, tài khoản ngân hàng nhận tiền QR) — public read.
  Stream<Map<String, dynamic>?> storeSettingsStream() {
    return _firestore
        .collection('settings')
        .doc('store')
        .snapshots()
        .map((doc) => doc.data());
  }
}
