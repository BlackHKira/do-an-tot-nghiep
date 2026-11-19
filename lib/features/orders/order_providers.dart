// lib/features/orders/order_providers.dart
// Riverpod providers & helper màu trạng thái cho Đơn hàng, Checkout và Vùng giao hàng.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase_providers.dart';
import '../../core/theme.dart';
import '../../models/order.dart';
import '../../repositories/order_repository.dart';

/// Màu badge dùng chung theo trạng thái đơn hàng.
Color orderStatusColor(OrderStatus status) => switch (status) {
      OrderStatus.pending => const Color(0xFFEA580C),
      OrderStatus.confirmed || OrderStatus.packing => const Color(0xFF0284C7),
      OrderStatus.shipped => const Color(0xFF7C3AED),
      OrderStatus.delivered || OrderStatus.completed => AppColors.ok,
      OrderStatus.canceled => AppColors.ink4,
    };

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

/// Danh sách mã voucher khách đã sử dụng trong các đơn chưa huỷ (mỗi TK chỉ dùng 1 lần/mã).
final usedVoucherCodesProvider = Provider<Set<String>>((ref) {
  final orders = ref.watch(myOrdersProvider).value ?? const <Order>[];
  return orders
      .where((o) =>
          o.status != OrderStatus.canceled &&
          o.voucherCode != null &&
          o.voucherCode!.trim().isNotEmpty)
      .map((o) => o.voucherCode!.trim().toUpperCase())
      .toSet();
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
