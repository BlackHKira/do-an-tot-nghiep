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

import '../core/format.dart';
import '../core/vn_locations.dart';
import '../models/order.dart';

class DeliveryZone {
  const DeliveryZone({
    required this.id,
    required this.city,
    required this.district,
    required this.fee,
    this.isActive = true,
  });

  final String id;
  final String city;
  final String district;
  final num fee;
  final bool isActive;

  String get label =>
      district.trim().isNotEmpty ? '${district.trim()}, ${city.trim()}' : '${city.trim()} (Toàn TP/Tỉnh)';

  /// Khớp vùng giao hàng theo 4 cấp ưu tiên:
  /// 1. Đúng Tỉnh/TP + đúng tên Quận/Huyện cụ thể
  /// 2. Đúng Tỉnh/TP + phạm vi "Nội thành" hoặc "Ngoại thành" khớp với Quận/Huyện
  /// 3. Đúng Tỉnh/TP + vùng áp dụng toàn Tỉnh/TP (`district` rỗng)
  /// 4. Không khớp -> trả về `null` (áp dụng phí giao hàng liên tỉnh / ngoại tỉnh)
  static DeliveryZone? matchAddress({
    required String city,
    required String district,
    required List<DeliveryZone> zones,
  }) {
    final canonicalCity = VnLocations.canonicalProvinceName(city);
    final normCity = normalizeSearch(canonicalCity).trim();
    if (normCity.isEmpty) return null;

    final normDistrict = normalizeSearch(district).trim();
    final isInner = VnLocations.isInnerCityDistrict(canonicalCity, district);
    final targetScopeNorm = normalizeSearch(
      isInner ? VnLocations.innerCityScope : VnLocations.outerCityScope,
    ).trim();

    DeliveryZone? exactDistrictMatch;
    DeliveryZone? scopeMatch;
    DeliveryZone? wholeCityMatch;

    for (final z in zones) {
      if (!z.isActive) continue;
      final zCanonicalCity = VnLocations.canonicalProvinceName(z.city);
      final zCity = normalizeSearch(zCanonicalCity).trim();
      if (zCity.isEmpty || !(normCity == zCity || normCity.contains(zCity) || zCity.contains(normCity))) {
        continue;
      }

      final zDist = normalizeSearch(z.district).trim();
      if (zDist.isEmpty) {
        wholeCityMatch ??= z;
        continue;
      }

      if (zDist == targetScopeNorm) {
        scopeMatch ??= z;
        continue;
      }

      if (normDistrict.isNotEmpty &&
          (normDistrict == zDist || normDistrict.contains(zDist) || zDist.contains(normDistrict))) {
        exactDistrictMatch = z;
        break;
      }
    }

    return exactDistrictMatch ?? scopeMatch ?? wholeCityMatch;
  }
}

class OrderRepository {
  OrderRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _orders =>
      _db.collection('orders');

  /// Idempotency key — sinh MỘT lần khi mở màn checkout, bấm "Đặt" nhiều lần
  /// vẫn ghi vào cùng doc nên không ra hai đơn.
  String newOrderId() => _orders.doc().id;

  /// Kiểm tra tồn kho khả dụng (Anti-Overselling tầng 1) — thuần logic, dùng cho cả runtime và unit test.
  static void validateStockSufficiency({
    required Map<String, int> qtyByProduct,
    required Map<String, int> availableByProduct,
    required Map<String, String> nameByProduct,
  }) {
    for (final entry in qtyByProduct.entries) {
      final available = availableByProduct[entry.key];
      if (available == null) continue;
      if (available < entry.value) {
        final pName = nameByProduct[entry.key] ?? entry.key;
        throw StateError(
          'Sản phẩm "$pName" chỉ còn $available sản phẩm khả dụng trong kho '
          '(bạn đang đặt ${entry.value}). Vui lòng điều chỉnh giỏ hàng.',
        );
      }
    }
  }

  Future<void> placeOrder({
    required String orderId,
    required String uid,
    required List<OrderItem> items,
    required ShippingInfo shipping,
    required PaymentMethod paymentMethod,
    required num deliveryFee,
    num discountAmount = 0,
    String? voucherCode,
    InvoiceInfo? invoiceInfo,
    bool clearFromCart = true,
  }) async {
    if (items.isEmpty) throw StateError('Đơn hàng không có sản phẩm');

    // Chống bán vượt tồn kho (Anti-Overselling tầng 1): kiểm tra tồn kho khả dụng
    // mới nhất cho từng sản phẩm (gộp tổng số lượng các biến thể cùng productId).
    final qtyByProduct = <String, int>{};
    final nameByProduct = <String, String>{};
    for (final item in items) {
      qtyByProduct[item.productId] =
          (qtyByProduct[item.productId] ?? 0) + item.quantity;
      nameByProduct.putIfAbsent(item.productId, () => item.productName);
    }
    final availableByProduct = <String, int>{};
    for (final entry in qtyByProduct.entries) {
      final invDoc = await _db.collection('inventory').doc(entry.key).get();
      if (!invDoc.exists) continue;
      final invData = invDoc.data() ?? const <String, dynamic>{};
      availableByProduct[entry.key] =
          (invData['stock_available'] as num?)?.toInt() ?? 0;
    }
    validateStockSufficiency(
      qtyByProduct: qtyByProduct,
      availableByProduct: availableByProduct,
      nameByProduct: nameByProduct,
    );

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
      if (voucherCode != null && voucherCode.trim().isNotEmpty)
        'voucher_code': voucherCode.trim().toUpperCase(),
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
    if (clearFromCart) {
      final cartItems =
          _db.collection('users').doc(uid).collection('carts').doc('active');
      for (final item in items) {
        batch.delete(cartItems.collection('items').doc(item.effectiveKey));
      }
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

  /// Đánh dấu đơn VietQR đã thanh toán khi đối soát SePAY thành công.
  Future<void> markVietQrOrderPaid(String orderId) async {
    await _orders.doc(orderId).update({
      'payment_status': PaymentStatus.paid.name,
      'paid_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  static const String autoExpiredVietQrReason =
      'Tự động huỷ đơn hàng do quá thời hạn thanh toán VietQR 15 phút';

  /// Tự động huỷ 1 đơn VietQR nếu đã quá 15 phút chưa thanh toán.
  Future<bool> autoCancelIfVietQrExpired(
    Order order, {
    required String actorUid,
    String? customReason,
  }) async {
    if (!order.isVietQrExpired() || actorUid.trim().isEmpty) return false;
    await cancelOrder(
      orderId: order.id,
      uid: actorUid,
      reason: customReason ?? autoExpiredVietQrReason,
    );
    return true;
  }

  /// Quét danh sách đơn hàng và tự động huỷ các đơn VietQR quá hạn 15 phút chưa thanh toán.
  Future<int> autoCancelExpiredVietQrOrders(
    Iterable<Order> orders, {
    required String actorUid,
  }) async {
    if (actorUid.trim().isEmpty) return 0;
    var canceledCount = 0;
    for (final order in orders) {
      if (!order.isVietQrExpired()) continue;
      try {
        await cancelOrder(
          orderId: order.id,
          uid: actorUid,
          reason: autoExpiredVietQrReason,
        );
        canceledCount++;
      } catch (_) {
        // Bỏ qua nếu đơn vừa được cập nhật bởi thiết bị/phiên khác.
      }
    }
    return canceledCount;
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

  /// Khách gửi yêu cầu trả hàng / hoàn tiền trong thời hạn 7 ngày sau khi nhận hàng.
  Future<void> requestOrderReturn({
    required Order order,
    required String uid,
    required String reason,
  }) async {
    if (order.isReturnWindowExpired || !order.canCustomerRequestReturn) {
      throw StateError(
        'Đã quá thời hạn 7 ngày đổi trả/hoàn tiền kể từ khi nhận hàng.',
      );
    }
    final trimmedReason = reason.trim();
    final orderRef = _orders.doc(order.id);
    final batch = _db.batch();
    batch.update(orderRef, {
      'return_requested': true,
      'return_reason': trimmedReason,
      'return_requested_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    });
    batch.set(orderRef.collection('history').doc(), {
      'from_status': order.status.name,
      'to_status': order.status.name,
      'actor_id': uid,
      'reason': 'Yêu cầu trả hàng / hoàn tiền (7 ngày): $trimmedReason',
      'created_at': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  Future<List<DeliveryZone>> fetchDeliveryZones() async {
    final snap = await _db.collection('delivery_zones').get();
    return snap.docs
        .map((d) {
          final data = d.data();
          final deleted = data['deleted_at'] != null;
          final isActive = (data['is_active'] as bool? ?? true) && !deleted;
          return DeliveryZone(
            id: d.id,
            city: data['city'] as String? ?? '',
            district: data['district'] as String? ?? '',
            fee: (data['fee'] as num?) ?? (data['delivery_fee'] as num?) ?? 0,
            isActive: isActive,
          );
        })
        .where((z) => z.isActive && z.city.trim().isNotEmpty)
        .toList()
      ..sort((a, b) => a.label.compareTo(b.label));
  }
}
