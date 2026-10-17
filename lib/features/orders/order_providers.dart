// lib/features/orders/order_providers.dart
// Riverpod providers cho Đơn hàng, Checkout và Vùng giao hàng.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase_providers.dart';
import '../../models/order.dart';
import '../../repositories/order_repository.dart';

final orderRepositoryProvider = Provider<OrderRepository>((ref) {
  return OrderRepository(ref.watch(firestoreProvider));
});

/// Danh sách vùng giao hàng (delivery_zones) đọc từ Firestore.
final deliveryZonesProvider = FutureProvider<List<DeliveryZone>>((ref) {
  return ref.watch(orderRepositoryProvider).fetchDeliveryZones();
});

/// Stream danh sách đơn hàng của khách hàng hiện tại (sắp xếp mới nhất trước).
final myOrdersProvider = StreamProvider<List<Order>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return const Stream.empty();
  return ref.watch(orderRepositoryProvider).myOrdersStream(user.uid);
});

/// Stream chi tiết 1 đơn hàng theo orderId (realtime).
final orderStreamProvider =
    StreamProvider.family<Order?, String>((ref, orderId) {
  return ref.watch(orderRepositoryProvider).orderStream(orderId);
});

/// Danh sách items của 1 đơn hàng (snapshot giá lúc mua).
final orderItemsProvider =
    FutureProvider.family<List<OrderItem>, String>((ref, orderId) {
  return ref.watch(orderRepositoryProvider).fetchItems(orderId);
});
