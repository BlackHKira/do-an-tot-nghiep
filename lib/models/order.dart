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

/// Thông tin hoá đơn GTGT (VAT) do khách yêu cầu lúc checkout.
class InvoiceInfo {
  const InvoiceInfo({
    this.required = false,
    this.taxCode = '',
    this.companyName = '',
    this.companyAddress = '',
    this.email = '',
    this.issued = false,
    this.invoiceNumber = '',
    this.issuedAt,
    this.issuedBy = '',
  });

  final bool required;
  final String taxCode;
  final String companyName;
  final String companyAddress;
  final String email;
  final bool issued;
  final String invoiceNumber;
  final DateTime? issuedAt;
  final String issuedBy;

  factory InvoiceInfo.fromFirestore(Map<String, dynamic> data) {
    return InvoiceInfo(
      required: data['invoice_required'] as bool? ?? false,
      taxCode: data['tax_code'] as String? ?? '',
      companyName: data['company_name'] as String? ?? '',
      companyAddress: data['company_address'] as String? ?? '',
      email: data['invoice_email'] as String? ?? '',
      issued: data['invoice_issued'] as bool? ?? false,
      invoiceNumber: data['invoice_number'] as String? ?? '',
      issuedAt: data['invoice_issued_at'] is Timestamp
          ? (data['invoice_issued_at'] as Timestamp).toDate()
          : null,
      issuedBy: data['invoice_issued_by'] as String? ?? '',
    );
  }

  Map<String, dynamic> toFirestore() => {
        'invoice_required': required,
        if (required) ...{
          'tax_code': taxCode.trim(),
          'company_name': companyName.trim(),
          'company_address': companyAddress.trim(),
          'invoice_email': email.trim(),
          'invoice_issued': issued,
        },
      };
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
  static const int returnWindowDays = 7;
  static const Duration vietQrPaymentWindow = Duration(minutes: 15);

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
    this.invoiceInfo,
    this.itemCount = 0,
    this.firstItemName = '',
    this.cancelReason,
    this.voucherCode,
    this.createdAt,
    this.deliveredAt,
    this.returnRequested = false,
    this.returnReason,
    this.returnRequestedAt,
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
  final InvoiceInfo? invoiceInfo;
  /// Tóm tắt để vẽ card danh sách đơn mà không phải đọc subcollection items.
  final int itemCount;
  final String firstItemName;
  final String? cancelReason;
  final String? voucherCode;
  final DateTime? createdAt;
  final DateTime? deliveredAt;
  final bool returnRequested;
  final String? returnReason;
  final DateTime? returnRequestedAt;

  /// Mã ngắn hiện cho khách và dùng làm nội dung chuyển khoản.
  String get shortCode => 'DHH${id.substring(0, id.length < 8 ? id.length : 8).toUpperCase()}';

  bool get canCustomerCancel => status == OrderStatus.pending;

  bool get awaitingTransfer =>
      paymentMethod == PaymentMethod.bankTransfer &&
      paymentStatus == PaymentStatus.unpaid &&
      status != OrderStatus.canceled;

  /// Mốc hết hạn thanh toán VietQR (15 phút kể từ thời điểm đặt đơn).
  DateTime? get vietQrDeadline => createdAt?.add(vietQrPaymentWindow);

  /// Thời gian còn lại để thanh toán VietQR theo đồng hồ thực tế.
  Duration remainingVietQrDuration({DateTime? now}) {
    final deadline = vietQrDeadline;
    if (deadline == null) return vietQrPaymentWindow;
    final diff = deadline.difference(now ?? DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }

  /// Đơn VietQR đang chờ xác nhận nhưng đã quá 15 phút chưa thanh toán.
  bool isVietQrExpired({DateTime? now}) =>
      status == OrderStatus.pending &&
      paymentMethod == PaymentMethod.bankTransfer &&
      paymentStatus == PaymentStatus.unpaid &&
      vietQrDeadline != null &&
      (now ?? DateTime.now()).isAfter(vietQrDeadline!);

  DateTime? get effectiveDeliveredAt => deliveredAt ?? createdAt;

  bool get isDeliveredOrCompleted =>
      status == OrderStatus.delivered || status == OrderStatus.completed;

  int get daysSinceDelivered {
    final base = effectiveDeliveredAt;
    if (base == null) return 0;
    final diff = DateTime.now().difference(base).inDays;
    return diff < 0 ? 0 : diff;
  }

  int get remainingReturnDays {
    final rem = returnWindowDays - daysSinceDelivered;
    if (rem < 0) return 0;
    if (rem > returnWindowDays) return returnWindowDays;
    return rem;
  }

  bool get isReturnWindowExpired =>
      isDeliveredOrCompleted &&
      effectiveDeliveredAt != null &&
      DateTime.now().difference(effectiveDeliveredAt!) >
          const Duration(days: returnWindowDays);

  bool get canCustomerRequestReturn =>
      isDeliveredOrCompleted &&
      paymentStatus == PaymentStatus.paid &&
      !returnRequested &&
      !isReturnWindowExpired;

  bool get isCanceledUnpaid =>
      status == OrderStatus.canceled && paymentStatus == PaymentStatus.unpaid;

  bool get needsRefund =>
      paymentStatus == PaymentStatus.paid &&
      (status == OrderStatus.canceled || returnRequested);

  String get displayPaymentStatusLabel {
    if (paymentStatus == PaymentStatus.refunded) return 'Đã hoàn tiền';
    if (returnRequested && paymentStatus == PaymentStatus.paid) {
      return 'Trả hàng • Chờ hoàn tiền';
    }
    if (status == OrderStatus.canceled && paymentStatus == PaymentStatus.paid) {
      return 'Chờ hoàn tiền';
    }
    if (isCanceledUnpaid) return 'Huỷ khi chưa TT';
    if (awaitingTransfer) return 'Chưa thanh toán (Chờ CK)';
    if (paymentStatus == PaymentStatus.unpaid &&
        paymentMethod == PaymentMethod.cod) {
      return 'Chưa thanh toán (Thu hộ COD)';
    }
    return paymentStatus.label;
  }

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
      invoiceInfo: data['invoice_required'] == true
          ? InvoiceInfo.fromFirestore(data)
          : null,
      itemCount: (data['item_count'] as num?)?.toInt() ?? 0,
      firstItemName: data['first_item_name'] as String? ?? '',
      cancelReason: data['cancel_reason'] as String?,
      voucherCode: data['voucher_code'] as String?,
      createdAt: data['created_at'] is Timestamp
          ? (data['created_at'] as Timestamp).toDate()
          : null,
      deliveredAt: data['delivered_at'] is Timestamp
          ? (data['delivered_at'] as Timestamp).toDate()
          : null,
      returnRequested: data['return_requested'] as bool? ?? false,
      returnReason: data['return_reason'] as String?,
      returnRequestedAt: data['return_requested_at'] is Timestamp
          ? (data['return_requested_at'] as Timestamp).toDate()
          : null,
    );
  }
}
