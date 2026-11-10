// lib/models/order.dart
// Đơn online — map `orders/{idempotencyKey}` + `orders/{id}/items/{productId}`.
// Tên trường và tập giá trị khớp `validOrder()` trong firestore.rules.

import 'package:cloud_firestore/cloud_firestore.dart';

enum OrderStatus {
  pending('Chờ xác nhận'),
  confirmed('Đã xác nhận'),
  packing('Đang đóng gói'),
  shipped('Đang giao'),
  delivered('Đã giao'),
  completed('Hoàn tất'),
  canceled('Đã huỷ');

  const OrderStatus(this.label);
  final String label;

  static OrderStatus fromValue(String? value) => OrderStatus.values.firstWhere(
        (s) => s.name == value,
        orElse: () => OrderStatus.pending,
      );
}

enum PaymentMethod {
  cod('cod', 'Thanh toán khi nhận hàng (COD)'),
  bankTransfer('bank_transfer', 'Chuyển khoản VietQR');

  const PaymentMethod(this.value, this.label);
  final String value;
  final String label;

  static PaymentMethod fromValue(String? value) => value == 'bank_transfer'
      ? PaymentMethod.bankTransfer
      : PaymentMethod.cod;
}

enum PaymentStatus {
  unpaid('Chưa thanh toán'),
  paid('Đã thanh toán'),
  refunded('Đã hoàn tiền');

  const PaymentStatus(this.label);
  final String label;

  static PaymentStatus fromValue(String? value) => PaymentStatus.values
      .firstWhere((s) => s.name == value, orElse: () => PaymentStatus.unpaid);
}

/// Thông tin người nhận nhập ở màn checkout.
class ShippingInfo {
  const ShippingInfo({
    required this.receiverName,
    required this.phone,
    required this.addressLine,
    required this.district,
    required this.city,
    this.note = '',
  });

  final String receiverName;
  final String phone;
  final String addressLine;
  final String district;
  final String city;
  final String note;
}

class OrderItem {
  const OrderItem({
    required this.productId,
    required this.productName,
    required this.unitPrice,
    required this.quantity,
    this.itemKey,
  });

  final String productId;
  /// Khóa định danh dòng hàng (cartKey khi có biến thể, mặc định là productId).
  final String? itemKey;
  /// Snapshot lúc đặt — sản phẩm đổi tên/giá sau đó không ảnh hưởng đơn cũ.
  final String productName;
  final num unitPrice;
  final int quantity;

  String get effectiveKey =>
      (itemKey != null && itemKey!.isNotEmpty) ? itemKey! : productId;

  num get lineTotal => unitPrice * quantity;

  factory OrderItem.fromFirestore(String id, Map<String, dynamic> data) {
    final rawPid = data['product_id'] as String?;
    final baseProductId = (rawPid != null && rawPid.isNotEmpty)
        ? rawPid
        : (id.contains('::') ? id.split('::').first : id);
    return OrderItem(
      productId: baseProductId,
      itemKey: id,
      productName: data['product_name'] as String? ?? '',
      unitPrice: (data['unit_price'] as num?) ?? 0,
      quantity: (data['quantity'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'product_id': productId,
        'product_name': productName,
        'unit_price': unitPrice,
        'quantity': quantity,
      };
}

class Order {
  const Order({
    required this.id,
    required this.userId,
    required this.status,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.subtotal,
    required this.deliveryFee,
    required this.total,
    required this.shipping,
    this.itemCount = 0,
    this.firstItemName = '',
    this.cancelReason,
    this.createdAt,
  });

  final String id;
  final String userId;
  final OrderStatus status;
  final PaymentMethod paymentMethod;
  final PaymentStatus paymentStatus;
  final num subtotal;
  final num deliveryFee;
  final num total;
  final ShippingInfo shipping;
  /// Tóm tắt để vẽ card danh sách đơn mà không phải đọc subcollection items.
  final int itemCount;
  final String firstItemName;
  final String? cancelReason;
  final DateTime? createdAt;

  /// Mã ngắn hiện cho khách và dùng làm nội dung chuyển khoản.
  String get shortCode => 'DHH${id.substring(0, id.length < 8 ? id.length : 8).toUpperCase()}';

  bool get canCustomerCancel => status == OrderStatus.pending;

  bool get awaitingTransfer =>
      paymentMethod == PaymentMethod.bankTransfer &&
      paymentStatus == PaymentStatus.unpaid &&
      status != OrderStatus.canceled;

  factory Order.fromFirestore(String id, Map<String, dynamic> data) {
    return Order(
      id: id,
      userId: data['user_id'] as String? ?? '',
      status: OrderStatus.fromValue(data['status'] as String?),
      paymentMethod: PaymentMethod.fromValue(data['payment_method'] as String?),
      paymentStatus: PaymentStatus.fromValue(data['payment_status'] as String?),
      subtotal: (data['subtotal'] as num?) ?? 0,
      deliveryFee: (data['delivery_fee'] as num?) ?? 0,
      total: (data['total'] as num?) ?? 0,
      shipping: ShippingInfo(
        receiverName: data['receiver_name'] as String? ?? '',
        phone: data['phone'] as String? ?? '',
        addressLine: data['address_line'] as String? ?? '',
        district: data['district'] as String? ?? '',
        city: data['city'] as String? ?? '',
        note: data['note'] as String? ?? '',
      ),
      itemCount: (data['item_count'] as num?)?.toInt() ?? 0,
      firstItemName: data['first_item_name'] as String? ?? '',
      cancelReason: data['cancel_reason'] as String?,
      createdAt: data['created_at'] is Timestamp
          ? (data['created_at'] as Timestamp).toDate()
          : null,
    );
  }
}
