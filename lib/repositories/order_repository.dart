// lib/repositories/order_repository.dart
// Đặt hàng / đọc đơn / huỷ đơn của khách.
//
// Đặt hàng là MỘT batch: đơn + items + dòng history đầu + xoá các dòng đã mua
// khỏi giỏ. Rules dùng getAfter() cho items/history nên ghi cùng batch được;
// mất mạng giữa chừng thì không có đơn thiếu items.
//
// Khách KHÔNG giữ chỗ tồn kho ở đây: rules `inventory` chỉ cho staff ghi.
// Seller giữ/trừ kho khi xác nhận đơn (khối Seller).

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;

import '../models/order.dart';

class DeliveryZone {
  const DeliveryZone({
    required this.id,
    required this.city,
    required this.district,
    required this.fee,
  });

  final String id;
  final String city;
  final String district;
  final num fee;

  String get label => '$district, $city';
}

class OrderRepository {
  OrderRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _orders =>
      _db.collection('orders');

  /// Idempotency key — sinh MỘT lần khi mở màn checkout, bấm "Đặt" nhiều lần
  /// vẫn ghi vào cùng doc nên không ra hai đơn.
  String newOrderId() => _orders.doc().id;

  Future<void> placeOrder({
    required String orderId,
    required String uid,
    required List<OrderItem> items,
    required ShippingInfo shipping,
    required PaymentMethod paymentMethod,
    required num deliveryFee,
    num discountAmount = 0,
    InvoiceInfo? invoiceInfo,
  }) async {
    if (items.isEmpty) throw StateError('Đơn hàng không có sản phẩm');
    final rawSubtotal = items.fold<num>(0, (s, i) => s + i.lineTotal);
    final subtotal = (rawSubtotal - discountAmount) > 0
        ? (rawSubtotal - discountAmount)
        : 0;
    final orderRef = _orders.doc(orderId);
    final batch = _db.batch();

    batch.set(orderRef, {
      'user_id': uid,
      'status': OrderStatus.pending.name,
      'payment_method': paymentMethod.value,
      'payment_status': PaymentStatus.unpaid.name,
      'subtotal': subtotal,
      'delivery_fee': deliveryFee,
      'total': subtotal + deliveryFee,
      'receiver_name': shipping.receiverName,
      'phone': shipping.phone,
      'address_line': shipping.addressLine,
      'district': shipping.district,
      'city': shipping.city,
      'note': shipping.note,
      'item_count': items.fold<int>(0, (s, i) => s + i.quantity),
      'first_item_name': items.first.productName,
      'created_at': FieldValue.serverTimestamp(),
      if (invoiceInfo != null && invoiceInfo.required)
        ...invoiceInfo.toFirestore(),
    });
    for (final item in items) {
      batch.set(orderRef.collection('items').doc(item.effectiveKey),
          item.toFirestore());
    }
    batch.set(orderRef.collection('history').doc(), {
      'from_status': '',
      'to_status': OrderStatus.pending.name,
      'actor_id': uid,
      'created_at': FieldValue.serverTimestamp(),
    });
    final cartItems =
        _db.collection('users').doc(uid).collection('carts').doc('active');
    for (final item in items) {
      batch.delete(cartItems.collection('items').doc(item.effectiveKey));
    }
    await batch.commit();
  }

  /// Đơn của khách, mới nhất trước. Bắt buộc lọc user_id — rules từ chối
  /// query không lọc. Dùng index (user_id, created_at desc) đã khai báo.
  Stream<List<Order>> myOrdersStream(String uid) {
    return _orders
        .where('user_id', isEqualTo: uid)
        .orderBy('created_at', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => Order.fromFirestore(d.id, d.data()))
            .toList());
  }

  Stream<Order?> orderStream(String orderId) {
    return _orders.doc(orderId).snapshots().map((d) {
      final data = d.data();
      return data == null ? null : Order.fromFirestore(d.id, data);
    });
  }

  Future<List<OrderItem>> fetchItems(String orderId) async {
    final snap = await _orders.doc(orderId).collection('items').get();
    return snap.docs
        .map((d) => OrderItem.fromFirestore(d.id, d.data()))
        .toList();
  }

  /// Khách huỷ đơn pending — rules bắt buộc có lý do + canceled_by.
  Future<void> cancelOrder({
    required String orderId,
    required String uid,
    required String reason,
  }) async {
    final orderRef = _orders.doc(orderId);
    final batch = _db.batch();
    batch.update(orderRef, {
      'status': OrderStatus.canceled.name,
      'cancel_reason': reason,
      'canceled_by': uid,
    });
    batch.set(orderRef.collection('history').doc(), {
      'from_status': OrderStatus.pending.name,
      'to_status': OrderStatus.canceled.name,
      'actor_id': uid,
      'reason': reason,
      'created_at': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  Future<List<DeliveryZone>> fetchDeliveryZones() async {
    final snap = await _db.collection('delivery_zones').get();
    return snap.docs.map((d) {
      final data = d.data();
      return DeliveryZone(
        id: d.id,
        city: data['city'] as String? ?? '',
        district: data['district'] as String? ?? '',
        fee: (data['fee'] as num?) ?? 0,
      );
    }).toList()
      ..sort((a, b) => a.label.compareTo(b.label));
  }
}
