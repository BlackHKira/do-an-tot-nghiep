// lib/features/catalog/catalog_providers.dart
// Provider nối catalog Firestore với UI. Tồn kho và sản phẩm là hai listener
// riêng, ghép ở `catalogItemsProvider` để mỗi lần tồn đổi chỉ render lại luồng
// tồn kho, không phải đọc lại toàn bộ doc sản phẩm.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/catalog_item.dart';
import '../../models/category.dart';
import '../../models/inventory_stock.dart';
import '../../models/product.dart';
import '../../models/product_review.dart';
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
  'ai_chip': 'Chip AI',
  'os': 'Hệ điều hành',
  'brand': 'Thương hiệu',
  'chip': 'Chipset',
  'cpu': 'Loại CPU',
  'gpu': 'Card đồ họa / GPU',
  'ram': 'RAM',
  'ram_type': 'Loại RAM',
  'ram_slots': 'Số khe RAM',
  'rom': 'Bộ nhớ trong',
  'screen': 'Kích thước màn hình',
  'refresh_rate': 'Tần số quét',
  'panel': 'Chất liệu tấm nền',
  'screen_tech': 'Công nghệ màn hình',
  'resolution': 'Độ phân giải màn hình',
  'screen_features': 'Tính năng màn hình',
  'camera_rear': 'Camera sau',
  'camera_front': 'Camera trước',
  'audio': 'Công nghệ âm thanh',
  'battery': 'Pin & công nghệ sạc',
  'card_reader': 'Khe đọc thẻ nhớ',
  'ports': 'Cổng giao tiếp',
  'network': 'Hỗ trợ mạng',
  'wifi': 'Wi-Fi',
  'bluetooth': 'Bluetooth',
  'connectivity': 'Kết nối không dây',
  'sim': 'Thẻ SIM',
  'nfc': 'Công nghệ NFC',
  'material': 'Chất liệu',
  'keyboard_light': 'Loại đèn bàn phím',
  'security': 'Bảo mật',
  'webcam': 'Webcam',
  'dimensions': 'Kích thước',
  'weight': 'Trọng lượng',
  'release_date': 'Thời điểm ra mắt',
};

const specGroupOrder = <String>[
  'Cấu hình & Bộ nhớ',
  'Màn hình',
  'Camera & Âm thanh',
  'Pin & Sạc',
  'Cổng kết nối & Giao tiếp',
  'Thiết kế & Tính năng khác',
  'Thông số khác',
];

String specGroupTitle(String key) {
  switch (key) {
    case 'ai_chip':
    case 'os':
    case 'brand':
    case 'chip':
    case 'cpu':
    case 'gpu':
    case 'ram':
    case 'ram_type':
    case 'ram_slots':
    case 'rom':
      return 'Cấu hình & Bộ nhớ';
    case 'screen':
    case 'refresh_rate':
    case 'panel':
    case 'screen_tech':
    case 'resolution':
    case 'screen_features':
      return 'Màn hình';
    case 'camera_rear':
    case 'camera_front':
    case 'audio':
    case 'webcam':
      return 'Camera & Âm thanh';
    case 'battery':
      return 'Pin & Sạc';
    case 'card_reader':
    case 'ports':
    case 'network':
    case 'wifi':
    case 'bluetooth':
    case 'connectivity':
    case 'sim':
    case 'nfc':
      return 'Cổng kết nối & Giao tiếp';
    case 'material':
    case 'keyboard_light':
    case 'security':
    case 'dimensions':
    case 'weight':
    case 'release_date':
      return 'Thiết kế & Tính năng khác';
    default:
      return 'Thông số khác';
  }
}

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

/// Danh sách đánh giá thật của sản phẩm (`products/{productId}/reviews`).
final productReviewsProvider =
    StreamProvider.family<List<ProductReview>, String>((ref, productId) {
  return ref.watch(catalogRepositoryProvider).productReviewsStream(productId);
});

/// Danh mục phụ kiện / sản phẩm mua kèm gợi ý theo nhóm sản phẩm hiện tại.
String companionAddonCategory(String categoryId) =>
    categoryId == 'phu-kien' ? 'gaming-gear' : 'phu-kien';

/// Tối đa 4 món phụ kiện / sản phẩm mua kèm còn hàng.
final companionAddonsProvider = Provider.family<AsyncValue<List<CatalogItem>>,
    ({String categoryId, String excludeId})>((ref, args) {
  final targetCat = companionAddonCategory(args.categoryId);
  return ref
      .watch(categoryShowcaseProvider((
        categoryId: targetCat,
        excludeId: args.excludeId,
      )))
      .whenData(
        (items) => items
            .where((item) => item.stockAvailable > 0)
            .take(4)
            .toList(),
      );
});
