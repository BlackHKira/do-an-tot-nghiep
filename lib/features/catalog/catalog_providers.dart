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
