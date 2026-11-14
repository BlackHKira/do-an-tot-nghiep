// lib/features/seller/seller_providers.dart
// Riverpod providers cho Phân hệ Người bán (Seller Module).

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase_providers.dart';
import '../../core/format.dart';
import '../../models/order.dart';
import '../../models/stock_movement.dart';
import '../../repositories/seller_repository.dart';

/// Provider cung cấp instance SellerRepository.
final sellerRepositoryProvider = Provider<SellerRepository>((ref) {
  return SellerRepository(ref.watch(firestoreProvider));
});

/// Stream danh sách tất cả đơn hàng cho Seller.
final sellerOrdersStreamProvider = StreamProvider<List<Order>>((ref) {
  return ref.watch(sellerRepositoryProvider).allOrdersStream();
});

/// Stream danh sách sản phẩm kèm dữ liệu tồn kho tổng hợp cho Seller.
final sellerProductsStreamProvider = StreamProvider<List<SellerStockItem>>((ref) {
  return ref.watch(sellerRepositoryProvider).sellerProductsStream();
});

/// Stream danh sách các phiếu nhập xuất kho (stock_movements).
final stockMovementsStreamProvider = StreamProvider<List<StockMovement>>((ref) {
  return ref.watch(sellerRepositoryProvider).stockMovementsStream();
});

/// Notifier nền giảm lặp cho các filter state đơn giản.
abstract class _SellerStateNotifier<T> extends Notifier<T> {
  _SellerStateNotifier(this._initial);
  final T _initial;

  @override
  T build() => _initial;

  @override
  set state(T value) => super.state = value;
  void set(T value) => super.state = value;
}

/// Notifier lưu tab trạng thái lọc đơn hàng.
class OrderFilterStatusNotifier extends _SellerStateNotifier<OrderStatus?> {
  OrderFilterStatusNotifier() : super(null);
}

/// Tab trạng thái đơn hàng đang chọn để lọc.
final sellerOrderFilterStatusProvider =
    NotifierProvider<OrderFilterStatusNotifier, OrderStatus?>(
        OrderFilterStatusNotifier.new);

/// Notifier lưu từ khóa tìm kiếm đơn hàng.
class OrderSearchQueryNotifier extends _SellerStateNotifier<String> {
  OrderSearchQueryNotifier() : super('');
}

/// Từ khóa tìm kiếm đơn hàng (theo mã đơn, tên người nhận, SĐT).
final sellerOrderSearchQueryProvider =
    NotifierProvider<OrderSearchQueryNotifier, String>(
        OrderSearchQueryNotifier.new);

bool _matchesNormalized(String source, String lowerQuery, String normQuery) {
  if (lowerQuery.isEmpty) return true;
  if (source.toLowerCase().contains(lowerQuery)) return true;
  return normQuery.isNotEmpty && normalizeSearch(source).contains(normQuery);
}

/// Kiểm tra có ít nhất 1 trường trong [fields] khớp từ khoá (hỗ trợ tiếng Việt không dấu).
bool matchesSellerQuery(String rawQuery, Iterable<String> fields) {
  final trimmed = rawQuery.trim();
  if (trimmed.isEmpty) return true;
  final lowerQuery = trimmed.toLowerCase();
  final normQuery = normalizeSearch(trimmed);
  return fields.any((f) => _matchesNormalized(f, lowerQuery, normQuery));
}

/// Stream danh sách đơn hàng đã được lọc theo tab và từ khóa (hỗ trợ cả tiếng Việt không dấu).
final filteredSellerOrdersProvider = Provider<AsyncValue<List<Order>>>((ref) {
  final ordersAsync = ref.watch(sellerOrdersStreamProvider);
  final filterStatus = ref.watch(sellerOrderFilterStatusProvider);
  final rawQuery = ref.watch(sellerOrderSearchQueryProvider).trim();
  final query = rawQuery.toLowerCase();
  final normQuery = normalizeSearch(rawQuery);

  return ordersAsync.whenData((orders) {
    return orders.where((order) {
      if (filterStatus != null && order.status != filterStatus) return false;
      if (query.isEmpty) return true;
      return order.id.toLowerCase().contains(query) ||
          order.shortCode.toLowerCase().contains(query) ||
          _matchesNormalized(order.shipping.receiverName, query, normQuery) ||
          order.shipping.phone.toLowerCase().contains(query);
    }).toList();
  });
});

/// Notifier lưu từ khóa tìm kiếm sản phẩm cho Seller.
class ProductSearchQueryNotifier extends _SellerStateNotifier<String> {
  ProductSearchQueryNotifier() : super('');
}

/// Từ khóa tìm kiếm sản phẩm cho Seller.
final sellerProductSearchQueryProvider =
    NotifierProvider<ProductSearchQueryNotifier, String>(
        ProductSearchQueryNotifier.new);

/// Notifier lưu danh mục lọc sản phẩm.
class ProductCategoryFilterNotifier extends _SellerStateNotifier<String?> {
  ProductCategoryFilterNotifier() : super(null);
}

/// Danh mục đang chọn để lọc sản phẩm Seller.
final sellerProductCategoryFilterProvider =
    NotifierProvider<ProductCategoryFilterNotifier, String?>(
        ProductCategoryFilterNotifier.new);

/// Enum bộ lọc trạng thái kinh doanh / tồn kho của sản phẩm.
enum SellerProductStatusFilter {
  all('Tất cả trạng thái'),
  available('Đang bán'),
  hidden('Tạm ẩn'),
  outOfStock('Hết hàng'),
  lowStock('Sắp hết hàng (≤ 5)');

  const SellerProductStatusFilter(this.label);
  final String label;
}

/// Notifier lưu trạng thái lọc sản phẩm.
class ProductStatusFilterNotifier
    extends _SellerStateNotifier<SellerProductStatusFilter> {
  ProductStatusFilterNotifier() : super(SellerProductStatusFilter.all);
}

/// Bộ lọc trạng thái sản phẩm đang chọn.
final sellerProductStatusFilterProvider =
    NotifierProvider<ProductStatusFilterNotifier, SellerProductStatusFilter>(
        ProductStatusFilterNotifier.new);

/// Provider thống kê tổng số lượng đã bán của từng sản phẩm (theo các phiếu xuất sale_online).
final productSalesCountMapProvider = Provider<Map<String, int>>((ref) {
  final movementsAsync = ref.watch(stockMovementsStreamProvider);
  return movementsAsync.maybeWhen(
    data: (movements) {
      final map = <String, int>{};
      for (final m in movements) {
        if (m.type == 'sale_online') {
          map[m.productId] = (map[m.productId] ?? 0) + m.quantity.abs();
        }
      }
      return map;
    },
    orElse: () => const <String, int>{},
  );
});

/// Stream danh sách sản phẩm đã lọc theo danh mục, trạng thái và từ khóa (hỗ trợ tiếng Việt không dấu).
final filteredSellerProductsProvider =
    Provider<AsyncValue<List<SellerStockItem>>>((ref) {
  final productsAsync = ref.watch(sellerProductsStreamProvider);
  final categoryFilter = ref.watch(sellerProductCategoryFilterProvider);
  final statusFilter = ref.watch(sellerProductStatusFilterProvider);
  final rawQuery = ref.watch(sellerProductSearchQueryProvider).trim();
  final query = rawQuery.toLowerCase();
  final normQuery = normalizeSearch(rawQuery);

  return productsAsync.whenData((products) {
    return products.where((item) {
      if (categoryFilter != null && item.categoryId != categoryFilter) {
        return false;
      }
      final statusMatches = switch (statusFilter) {
        SellerProductStatusFilter.all => true,
        SellerProductStatusFilter.available => item.isAvailable,
        SellerProductStatusFilter.hidden => !item.isAvailable,
        SellerProductStatusFilter.outOfStock => item.isOutOfStock,
        SellerProductStatusFilter.lowStock => item.isLowStock,
      };
      if (!statusMatches) return false;
      if (query.isEmpty) return true;
      return _matchesNormalized(item.productName, query, normQuery) ||
          item.sku.toLowerCase().contains(query) ||
          item.productId.toLowerCase().contains(query);
    }).toList();
  });
});
