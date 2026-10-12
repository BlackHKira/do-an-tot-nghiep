// lib/features/catalog/catalog_providers.dart
// Provider nối catalog Firestore với UI. Tồn kho và sản phẩm là hai listener
// riêng, ghép ở `catalogItemsProvider` để mỗi lần tồn đổi chỉ render lại luồng
// tồn kho, không phải đọc lại toàn bộ doc sản phẩm.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../models/catalog_item.dart';
import '../../models/category.dart';
import '../../models/inventory_stock.dart';
import '../../models/product.dart';
import '../../models/product_spec.dart';
import '../../models/store_settings.dart';
import '../../models/user_profile.dart';
import '../../repositories/catalog_repository.dart';
import '../../core/firebase_providers.dart';

/// Repository singleton — dùng chung provider Firebase đã có ở core.
final catalogRepositoryProvider = Provider<CatalogRepository>((ref) {
  return CatalogRepository(ref.watch(firestoreProvider));
});

/// Danh mục sản phẩm (11 danh mục lớn theo đặc tả).
final categoriesProvider = StreamProvider<List<Category>>((ref) {
  return ref.watch(catalogRepositoryProvider).categoriesStream();
});

/// Toàn bộ sản phẩm đang bán — listener realtime.
final productsStreamProvider = StreamProvider<List<Product>>((ref) {
  return ref.watch(catalogRepositoryProvider).productsStream();
});

/// Tồn kho realtime toàn catalog, key theo productId.
final inventoryStreamProvider = StreamProvider<Map<String, InventoryStock>>(
    (ref) {
  return ref.watch(catalogRepositoryProvider).inventoryStream();
});

/// Product + stock đã ghép — nguồn duy nhất cho màn Home/Danh mục/Chatbot.
final catalogItemsProvider = Provider<AsyncValue<List<CatalogItem>>>((ref) {
  final products = ref.watch(productsStreamProvider);
  final stocks = ref.watch(inventoryStreamProvider);

  return products.whenData((list) {
    final stockMap = stocks.value ?? const <String, InventoryStock>{};
    final items = list
        .map((p) => CatalogItem(product: p, stock: stockMap[p.id]))
        .toList();
    items.sort((a, b) {
      final byName = normalizeSearch(a.product.name)
          .compareTo(normalizeSearch(b.product.name));
      return byName != 0 ? byName : a.product.id.compareTo(b.product.id);
    });
    return items;
  });
});

/// Hồ sơ người dùng đang đăng nhập (theo uid) — RouteGuard + màn Cá nhân.
final userProfileProvider =
    StreamProvider.family<UserProfile?, String>((ref, uid) {
  return ref.watch(catalogRepositoryProvider).userProfileStream(uid);
});

/// Chi tiết một sản phẩm — Future vì mỗi lần mở màn chỉ đọc đúng 1 doc, không
/// cần listener realtime cho thông tin tĩnh (tên/SKU/giá/ảnh).
final productProvider = FutureProvider.family<Product?, String>((ref, productId) {
  return ref.watch(catalogRepositoryProvider).fetchProduct(productId);
});

/// Thông số kỹ thuật của một sản phẩm — subcollection `products/{id}/specs`.
/// Cũng dùng để dựng cột RAM/Bộ nhớ của bảng so sánh nhanh.
final productSpecsProvider =
    FutureProvider.family<List<ProductSpec>, String>((ref, productId) {
  return ref.watch(catalogRepositoryProvider).fetchSpecs(productId);
});

/// Tồn kho realtime của một sản phẩm — 1 listener/doc cho màn chi tiết, để
/// số tồn và chip "Còn hàng/Sắp hết/Hết hàng" cập nhật ngay khi kho thay đổi.
final productStockProvider =
    StreamProvider.family<InventoryStock?, String>((ref, productId) {
  return ref.watch(catalogRepositoryProvider).stockStream(productId);
});

/// Cấu hình cửa hàng — doc cố định `settings/store`, đọc công khai.
/// Dùng cho cột "Thông tin cửa hàng" ở footer (thay cho chuỗi hardcode).
final storeSettingsProvider = StreamProvider<StoreSettings?>((ref) {
  return ref.watch(catalogRepositoryProvider).storeSettingsStream().map(
      (data) => data == null ? null : StoreSettings.fromFirestore(data));
});

/// Nhãn tiếng Việt cho khoá thông số — Firestore lưu khoá tiếng Anh
/// (`ram`, `rom`, `screen`…) như prototype hiển thị nhãn tiếng Việt.
const specKeyLabels = <String, String>{
  'ram': 'RAM',
  'rom': 'Bộ nhớ trong',
  'screen': 'Màn hình',
  'battery': 'Pin',
  'os': 'Hệ điều hành',
  'chip': 'Vi xử lý',
};

/// Sản phẩm cùng danh mục — dùng cho ảnh nhỏ và lưới "Sản phẩm cùng nhóm".
/// [limit] giữ số thẻ render vì mỗi thẻ giữ ảnh base64 trong bộ nhớ.
final relatedProductsProvider =
    Provider.family<List<CatalogItem>, ({String categoryId, String excludeId,
        int limit})>((ref, args) {
  final items = ref.watch(catalogItemsProvider).value ?? const <CatalogItem>[];
  final result = items
      .where((i) =>
          i.product.categoryId == args.categoryId &&
          i.product.id != args.excludeId)
      .take(args.limit)
      .toList();
  return result;
});
