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

/// Stream danh sách các phiếu nhập xuất kho (stock_movements)
final stockMovementsStreamProvider = StreamProvider<List<StockMovement>>((ref) {
  return ref.watch(sellerRepositoryProvider).stockMovementsStream();
});

/// Notifier lưu tab trạng thái lọc đơn hàng.
class OrderFilterStatusNotifier extends Notifier<OrderStatus?> {
  @override
  OrderStatus? build() => null;

  @override
  set state(OrderStatus? value) => super.state = value;
  void set(OrderStatus? value) => super.state = value;
}

/// Tab trạng thái đơn hàng đang chọn để lọc.
final sellerOrderFilterStatusProvider =
    NotifierProvider<OrderFilterStatusNotifier, OrderStatus?>(
        OrderFilterStatusNotifier.new);

/// Notifier lưu từ khóa tìm kiếm đơn hàng.
class OrderSearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  @override
  set state(String value) => super.state = value;
  void set(String value) => super.state = value;
}

/// Từ khóa tìm kiếm đơn hàng (theo mã đơn, tên người nhận, SĐT).
final sellerOrderSearchQueryProvider =
    NotifierProvider<OrderSearchQueryNotifier, String>(
        OrderSearchQueryNotifier.new);

/// Stream danh sách đơn hàng đã được lọc theo tab và từ khóa (hỗ trợ cả tiếng Việt không dấu).
final filteredSellerOrdersProvider = Provider<AsyncValue<List<Order>>>((ref) {
  final ordersAsync = ref.watch(sellerOrdersStreamProvider);
  final filterStatus = ref.watch(sellerOrderFilterStatusProvider);
  final rawQuery = ref.watch(sellerOrderSearchQueryProvider).trim();
  final query = rawQuery.toLowerCase();
  final normQuery = normalizeSearch(rawQuery);

  return ordersAsync.whenData((orders) {
    return orders.where((order) {
      if (filterStatus != null && order.status != filterStatus) {
        return false;
      }
      if (query.isNotEmpty) {
        final matchesCode = order.id.toLowerCase().contains(query) ||
            order.shortCode.toLowerCase().contains(query);
        final matchesRecipient =
            order.shipping.receiverName.toLowerCase().contains(query) ||
                (normQuery.isNotEmpty &&
                    normalizeSearch(order.shipping.receiverName)
                        .contains(normQuery));
        final matchesPhone =
            order.shipping.phone.toLowerCase().contains(query);
        if (!matchesCode && !matchesRecipient && !matchesPhone) {
          return false;
        }
      }
      return true;
    }).toList();
  });
});

/// Notifier lưu từ khóa tìm kiếm sản phẩm cho Seller.
class ProductSearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  @override
  set state(String value) => super.state = value;
  void set(String value) => super.state = value;
}

/// Từ khóa tìm kiếm sản phẩm cho Seller.
final sellerProductSearchQueryProvider =
    NotifierProvider<ProductSearchQueryNotifier, String>(
        ProductSearchQueryNotifier.new);

/// Notifier lưu danh mục lọc sản phẩm.
class ProductCategoryFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  @override
  set state(String? value) => super.state = value;
  void set(String? value) => super.state = value;
}

/// Danh mục đang chọn để lọc sản phẩm Seller.
final sellerProductCategoryFilterProvider =
    NotifierProvider<ProductCategoryFilterNotifier, String?>(
        ProductCategoryFilterNotifier.new);

/// Enum bộ lọc trạng thái kinh doanh / tồn kho của sản phẩm
enum SellerProductStatusFilter {
  all('Tất cả trạng thái'),
  available('Đang bán'),
  hidden('Tạm ẩn'),
  outOfStock('Hết hàng'),
  lowStock('Sắp hết hàng (≤ 5)');

  const SellerProductStatusFilter(this.label);
  final String label;
}

/// Notifier lưu trạng thái lọc sản phẩm
class ProductStatusFilterNotifier extends Notifier<SellerProductStatusFilter> {
  @override
  SellerProductStatusFilter build() => SellerProductStatusFilter.all;

  @override
  set state(SellerProductStatusFilter value) => super.state = value;
  void set(SellerProductStatusFilter value) => super.state = value;
}

/// Bộ lọc trạng thái sản phẩm đang chọn
final sellerProductStatusFilterProvider =
    NotifierProvider<ProductStatusFilterNotifier, SellerProductStatusFilter>(
        ProductStatusFilterNotifier.new);

/// Provider thống kê tổng số lượng đã bán của từng sản phẩm (theo các phiếu xuất sale_online)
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
      switch (statusFilter) {
        case SellerProductStatusFilter.all:
          break;
        case SellerProductStatusFilter.available:
          if (!item.isAvailable) return false;
          break;
        case SellerProductStatusFilter.hidden:
          if (item.isAvailable) return false;
          break;
        case SellerProductStatusFilter.outOfStock:
          if (!item.isOutOfStock) return false;
          break;
        case SellerProductStatusFilter.lowStock:
          if (!item.isLowStock) return false;
          break;
      }
      if (query.isNotEmpty) {
        final matchesName = item.productName.toLowerCase().contains(query) ||
            (normQuery.isNotEmpty &&
                normalizeSearch(item.productName).contains(normQuery));
        final matchesSku = item.sku.toLowerCase().contains(query);
        final matchesId = item.productId.toLowerCase().contains(query);
        if (!matchesName && !matchesSku && !matchesId) return false;
      }
      return true;
    }).toList();
  });
});
