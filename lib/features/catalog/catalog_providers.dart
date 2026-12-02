// lib/features/catalog/catalog_providers.dart
// Provider nối catalog Firestore với UI. Tồn kho và sản phẩm là hai listener
// riêng, ghép ở `catalogItemsProvider` để mỗi lần tồn đổi chỉ render lại luồng
// tồn kho, không phải đọc lại toàn bộ doc sản phẩm.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/catalog_item.dart';
import '../../models/category.dart';
import '../../models/inventory_stock.dart';
import '../../models/product.dart';
import '../../models/product_spec.dart';
import '../../models/user_profile.dart';
import '../../repositories/catalog_repository.dart';
import '../../core/firebase_providers.dart';
export '../../core/settings_providers.dart' show storeSettingsProvider;


/// Repository singleton — dùng chung provider Firebase đã có ở core.
final catalogRepositoryProvider = Provider<CatalogRepository>((ref) {
  return CatalogRepository(ref.watch(firestoreProvider));
});

/// Bộ nhớ đệm danh sách sản phẩm phục vụ tìm kiếm toàn cục — tải 1 lần và tái sử dụng
/// cho mọi truy vấn từ khóa thay vì gọi `.get()` 200 doc mỗi lần gõ phím.
final allCatalogProductsProvider = FutureProvider<List<Product>>((ref) {
  return ref.watch(catalogRepositoryProvider).fetchAllProducts();
});

/// Danh mục sản phẩm (bao gồm cả danh mục đang tạm ẩn cho Seller/Admin).
final categoriesProvider = StreamProvider<List<Category>>((ref) {
  return ref.watch(catalogRepositoryProvider).categoriesStream();
});

/// Danh mục đang bật hiển thị trên storefront (lọc `isActive == true`).
final activeCategoriesProvider = Provider<AsyncValue<List<Category>>>((ref) {
  return ref
      .watch(categoriesProvider)
      .whenData((list) => list.where((c) => c.isActive).toList());
});

/// Toàn bộ tồn kho realtime — một listener cho mọi sản phẩm đang hiện.
/// Collection `inventory` không có ảnh nên đọc cùng lúc 500 doc vẫn nhẹ.
final inventoryStreamProvider = StreamProvider<Map<String, InventoryStock>>(
    (ref) {
  return ref.watch(catalogRepositoryProvider).inventoryStream();
});

/// 10 sản phẩm đầu của một danh mục, **có ảnh** — nguồn cho dải trang chủ và
/// lưới "sản phẩm cùng nhóm".
///
/// Cố ý KHÔNG có provider "toàn bộ catalog": ảnh base64 ~54 KB/doc nên đọc cả
/// 500 doc trong một listener là 26 MB, vượt trần 10 MiB của Firestore. Mọi màn
/// đều đi qua đây, mỗi lần một danh mục, tối đa 10 doc.
final categoryShowcaseStreamProvider =
    StreamProvider.family<List<Product>, ({String categoryId, String? excludeId})>(
        (ref, args) {
  return ref.watch(catalogRepositoryProvider).categoryShowcaseStream(
        args.categoryId,
        excludeId: args.excludeId,
      );
});

/// [categoryShowcaseStreamProvider] đã ghép tồn kho, dạng `CatalogItem`.
final categoryShowcaseProvider = Provider.family<AsyncValue<List<CatalogItem>>,
    ({String categoryId, String? excludeId})>((ref, args) {
  final products = ref.watch(categoryShowcaseStreamProvider(args));
  final stocks = ref.watch(inventoryStreamProvider);

  return products.whenData((list) {
    final stockMap = stocks.value ?? const <String, InventoryStock>{};
    return list
        .map((p) => CatalogItem(product: p, stock: stockMap[p.id]))
        .toList();
  });
});

/// Ảnh của một sản phẩm — đọc riêng field `image_data` cho từng thẻ trong lưới.
/// Không có ảnh thì trả `null` để widget hiện ô 📦, không phải báo lỗi.
final productImageProvider =
    StreamProvider.family<String?, String>((ref, productId) {
  return ref.watch(catalogRepositoryProvider).productImageStream(productId);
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

/// Nhãn tiếng Việt cho khoá thông số — Firestore lưu khoá tiếng Anh
/// (`ram`, `rom`, `screen`…) như prototype hiển thị nhãn tiếng Việt.
const specKeyLabels = <String, String>{
  'os': 'Hệ điều hành',
  'brand': 'Thương hiệu',
  'chip': 'Chipset',
  'cpu': 'Loại CPU',
  'gpu': 'GPU',
  'ram': 'RAM',
  'rom': 'Bộ nhớ trong',
  'screen': 'Kích thước màn hình',
  'screen_tech': 'Công nghệ màn hình',
  'resolution': 'Độ phân giải màn hình',
  'screen_features': 'Tính năng màn hình',
  'camera_rear': 'Camera sau',
  'camera_front': 'Camera trước',
  'battery': 'Pin',
  'network': 'Hỗ trợ mạng',
  'sim': 'Thẻ SIM',
  'nfc': 'Công nghệ NFC',
  'release_date': 'Thời điểm ra mắt',
  'ports': 'Cổng kết nối',
  'connectivity': 'Kết nối không dây',
  'weight': 'Trọng lượng',
};

/// Sản phẩm cùng danh mục — dùng cho ảnh nhỏ và lưới "Sản phẩm cùng nhóm".
/// [limit] giữ số thẻ render vì mỗi thẻ giữ ảnh base64 trong bộ nhớ.
/// Danh sách sản phẩm thuộc một danh mục (GĐ2.1) — realtime stream.
final categoryProductsStreamProvider =
    StreamProvider.family<List<Product>, String>((ref, categoryId) {
  return ref.watch(catalogRepositoryProvider).productsByCategoryStream(categoryId);
});

/// Provider variant cho UI: ghép thông tin tồn kho realtime vào CatalogItem.
final categoryProductsProvider = Provider.family<AsyncValue<List<CatalogItem>>,
    String>((ref, categoryId) {
  final products = ref.watch(categoryProductsStreamProvider(categoryId));
  final stocks = ref.watch(inventoryStreamProvider);

  return products.whenData((list) {
    final stockMap = stocks.value ?? const <String, InventoryStock>{};
    return list
        .map((p) => CatalogItem(product: p, stock: stockMap[p.id]))
        .toList();
  });
});

/// Tìm kiếm sản phẩm theo từ khóa (GĐ2.1) — sử dụng cache từ `CatalogRepository`
/// để lọc tức thì trên RAM, không tải lại Firestore mỗi lần đổi từ khoá.
final productSearchFutureProvider =
    FutureProvider.family<List<Product>, String>((ref, query) async {
  // Đảm bảo cache catalog được khởi tạo và quản lý vòng đời qua allCatalogProductsProvider
  await ref.watch(allCatalogProductsProvider.future);
  return ref.watch(catalogRepositoryProvider).searchProducts(query);
});

/// Kết quả tìm kiếm dưới dạng CatalogItem với tồn kho hiện tại.
final productSearchItemsProvider = Provider.family<AsyncValue<List<CatalogItem>>,
    String>((ref, query) {
  final products = ref.watch(productSearchFutureProvider(query));
  final stocks = ref.watch(inventoryStreamProvider);

  return products.whenData((list) {
    final stockMap = stocks.value ?? const <String, InventoryStock>{};
    return list
        .map((p) => CatalogItem(product: p, stock: stockMap[p.id]))
        .toList();
  });
});

final relatedProductsProvider = Provider.family<AsyncValue<List<CatalogItem>>,
    ({String categoryId, String excludeId, int limit})>((ref, args) {
  return ref.watch(categoryShowcaseProvider((
    categoryId: args.categoryId,
    excludeId: args.excludeId,
  ))).whenData((items) => items.take(args.limit).toList());
});
