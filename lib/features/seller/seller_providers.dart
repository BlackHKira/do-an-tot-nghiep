// lib/features/seller/seller_providers.dart
// Riverpod providers cho Phân hệ Người bán (Seller Module).

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase_providers.dart';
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

/// Stream danh sách đơn hàng đã được lọc theo tab và từ khóa.
final filteredSellerOrdersProvider = Provider<AsyncValue<List<Order>>>((ref) {
  final ordersAsync = ref.watch(sellerOrdersStreamProvider);
  final filterStatus = ref.watch(sellerOrderFilterStatusProvider);
  final query = ref.watch(sellerOrderSearchQueryProvider).trim().toLowerCase();

  return ordersAsync.whenData((orders) {
    return orders.where((order) {
      if (filterStatus != null && order.status != filterStatus) {
        return false;
      }
      if (query.isNotEmpty) {
        final matchesCode = order.id.toLowerCase().contains(query) ||
            order.shortCode.toLowerCase().contains(query);
        final matchesRecipient =
            order.shipping.receiverName.toLowerCase().contains(query);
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

/// Stream danh sách sản phẩm đã lọc theo danh mục và từ khóa.
final filteredSellerProductsProvider =
    Provider<AsyncValue<List<SellerStockItem>>>((ref) {
  final productsAsync = ref.watch(sellerProductsStreamProvider);
  final categoryFilter = ref.watch(sellerProductCategoryFilterProvider);
  final query = ref.watch(sellerProductSearchQueryProvider).trim().toLowerCase();

  return productsAsync.whenData((products) {
    return products.where((item) {
      if (categoryFilter != null && item.categoryId != categoryFilter) {
        return false;
      }
      if (query.isNotEmpty) {
        final matchesName = item.productName.toLowerCase().contains(query);
        final matchesSku = item.sku.toLowerCase().contains(query);
        if (!matchesName && !matchesSku) return false;
      }
      return true;
    }).toList();
  });
});
