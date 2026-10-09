// lib/repositories/catalog_repository.dart
// Lớp truy cập Firestore cho catalog — chỉ đọc (CRUD thuộc Seller Panel, GĐ2).
// Tồn kho đọc realtime từ collection `inventory` (public read theo Rules),
// ghép vào luồng product ở tầng provider.
//
// Hạn chế đã biết: ảnh base64 ~200-300 KB/doc nên mọi truy vấn danh sách đều
// giới hạn số lượng doc mỗi lần đọc và phân trang bằng DocumentSnapshot.

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/category.dart';
import '../models/inventory_stock.dart';
import '../models/product.dart';
import '../models/product_spec.dart';
import '../models/user_profile.dart';

class CatalogRepository {
  CatalogRepository(this._firestore);

  final FirebaseFirestore _firestore;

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

  /// Collection `products` — chỉ lấy sản phẩm đang bán. Lọc/sắp xếp/tìm kiếm
  /// theo danh mục làm phía client để tránh phát sinh composite index.
  Stream<List<Product>> productsStream() {
    return _firestore
        .collection('products')
        .where('is_available', isEqualTo: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Product.fromFirestore(doc.id, doc.data()))
            .toList());
  }

  /// Một trang sản phẩm — dùng cho danh mục/tìm kiếm cần phân trang.
  /// [startAfter] là doc cuối của trang trước (null = trang đầu).
  Future<List<Product>> fetchProductsPage({
    required int limit,
    DocumentSnapshot? startAfter,
  }) async {
    Query<Map<String, dynamic>> query = _firestore
        .collection('products')
        .where('is_available', isEqualTo: true)
        .orderBy('name')
        .limit(limit);
    if (startAfter != null) query = query.startAfterDocument(startAfter);
    final snapshot = await query.get();
    return snapshot.docs
        .map((doc) => Product.fromFirestore(doc.id, doc.data()))
        .toList();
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
