import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:flutter_test/flutter_test.dart';

import 'package:do_an_tot_nghiem/models/order.dart';

Order _buildOrder({
  String id = 'ord-refund-001',
  OrderStatus status = OrderStatus.pending,
  PaymentMethod paymentMethod = PaymentMethod.bankTransfer,
  PaymentStatus paymentStatus = PaymentStatus.unpaid,
  DateTime? createdAt,
  DateTime? deliveredAt,
  bool returnRequested = false,
  String? returnReason,
  DateTime? returnRequestedAt,
  String? cancelReason,
}) {
  return Order(
    id: id,
    userId: 'user-1',
    status: status,
    paymentMethod: paymentMethod,
    paymentStatus: paymentStatus,
    subtotal: 2500000,
    deliveryFee: 0,
    total: 2500000,
    shipping: const ShippingInfo(
      receiverName: 'Nguyễn Văn A',
      phone: '0901234567',
      addressLine: '123 Cầu Giấy',
      district: 'Cầu Giấy',
      city: 'Hà Nội',
    ),
    createdAt: createdAt ?? DateTime.now().subtract(const Duration(days: 3)),
    deliveredAt: deliveredAt,
    returnRequested: returnRequested,
    returnReason: returnReason,
    returnRequestedAt: returnRequestedAt,
    cancelReason: cancelReason,
  );
}

void main() {
  group('Order Unpaid, Cancel & 7-Day Refund Flow', () {
    group('TH0: Pending unpaid orders', () {
      test('Pending VietQR unpaid awaits transfer and does not need refund', () {
        final order = _buildOrder(
          status: OrderStatus.pending,
          paymentMethod: PaymentMethod.bankTransfer,
          paymentStatus: PaymentStatus.unpaid,
        );

        expect(order.canCustomerCancel, isTrue);
        expect(order.awaitingTransfer, isTrue);
        expect(order.isCanceledUnpaid, isFalse);
        expect(order.needsRefund, isFalse);
        expect(order.canCustomerRequestReturn, isFalse);
        expect(order.displayPaymentStatusLabel, 'Chưa thanh toán (Chờ CK)');
      });

      test('Pending COD unpaid does not await transfer and shows COD label', () {
        final order = _buildOrder(
          status: OrderStatus.pending,
          paymentMethod: PaymentMethod.cod,
          paymentStatus: PaymentStatus.unpaid,
        );

        expect(order.canCustomerCancel, isTrue);
        expect(order.awaitingTransfer, isFalse);
        expect(order.isCanceledUnpaid, isFalse);
        expect(order.needsRefund, isFalse);
        expect(order.displayPaymentStatusLabel, 'Chưa thanh toán (Thu hộ COD)');
      });

      test('Pending VietQR already paid is not awaiting transfer', () {
        final order = _buildOrder(
          status: OrderStatus.pending,
          paymentMethod: PaymentMethod.bankTransfer,
          paymentStatus: PaymentStatus.paid,
        );

        expect(order.awaitingTransfer, isFalse);
        expect(order.needsRefund, isFalse);
        expect(order.displayPaymentStatusLabel, 'Đã thanh toán');
      });
    });

    group('TH1: Canceled + Paid', () {
      test('flags needsRefund and displays pending refund label', () {
        final order = _buildOrder(
          status: OrderStatus.canceled,
          paymentMethod: PaymentMethod.bankTransfer,
          paymentStatus: PaymentStatus.paid,
          cancelReason: 'Đổi ý • STK: 0123456789 VCB',
        );

        expect(order.canCustomerCancel, isFalse);
        expect(order.awaitingTransfer, isFalse);
        expect(order.isCanceledUnpaid, isFalse);
        expect(order.needsRefund, isTrue);
        expect(order.canCustomerRequestReturn, isFalse);
        expect(order.displayPaymentStatusLabel, 'Chờ hoàn tiền');
      });
    });

    group('TH2: Canceled + Unpaid', () {
      test('VietQR canceled while unpaid sets isCanceledUnpaid without refund', () {
        final order = _buildOrder(
          status: OrderStatus.canceled,
          paymentMethod: PaymentMethod.bankTransfer,
          paymentStatus: PaymentStatus.unpaid,
          cancelReason: 'Khách tự huỷ trước khi CK',
        );

        expect(order.awaitingTransfer, isFalse);
        expect(order.isCanceledUnpaid, isTrue);
        expect(order.needsRefund, isFalse);
        expect(order.displayPaymentStatusLabel, 'Huỷ khi chưa TT');
      });

      test('COD canceled while unpaid sets isCanceledUnpaid without refund', () {
        final order = _buildOrder(
          status: OrderStatus.canceled,
          paymentMethod: PaymentMethod.cod,
          paymentStatus: PaymentStatus.unpaid,
        );

        expect(order.awaitingTransfer, isFalse);
        expect(order.isCanceledUnpaid, isTrue);
        expect(order.needsRefund, isFalse);
        expect(order.displayPaymentStatusLabel, 'Huỷ khi chưa TT');
      });
    });

    group('TH3-A: Delivered within 7-day return window', () {
      test('Delivered 2 days ago + Paid allows return with 5 remaining days', () {
        final deliveredAt =
            DateTime.now().subtract(const Duration(days: 2, hours: 1));
        final order = _buildOrder(
          status: OrderStatus.delivered,
          paymentMethod: PaymentMethod.bankTransfer,
          paymentStatus: PaymentStatus.paid,
          createdAt: DateTime.now().subtract(const Duration(days: 5)),
          deliveredAt: deliveredAt,
        );

        expect(order.isDeliveredOrCompleted, isTrue);
        expect(order.effectiveDeliveredAt, deliveredAt);
        expect(order.daysSinceDelivered, 2);
        expect(order.remainingReturnDays, 5);
        expect(order.isReturnWindowExpired, isFalse);
        expect(order.canCustomerRequestReturn, isTrue);
        expect(order.needsRefund, isFalse);
        expect(order.displayPaymentStatusLabel, 'Đã thanh toán');
      });

      test('Completed 2 days ago + Paid also allows return', () {
        final order = _buildOrder(
          status: OrderStatus.completed,
          paymentMethod: PaymentMethod.cod,
          paymentStatus: PaymentStatus.paid,
          deliveredAt:
              DateTime.now().subtract(const Duration(days: 2, hours: 1)),
        );

        expect(order.isDeliveredOrCompleted, isTrue);
        expect(order.isReturnWindowExpired, isFalse);
        expect(order.canCustomerRequestReturn, isTrue);
        expect(order.remainingReturnDays, 5);
      });

      test('After returnRequested == true, cannot re-request and needs refund', () {
        final requestedAt = DateTime.now().subtract(const Duration(hours: 2));
        final order = _buildOrder(
          status: OrderStatus.delivered,
          paymentMethod: PaymentMethod.bankTransfer,
          paymentStatus: PaymentStatus.paid,
          deliveredAt:
              DateTime.now().subtract(const Duration(days: 2, hours: 1)),
          returnRequested: true,
          returnReason: 'Lỗi điểm chết màn hình • STK: 99998888 MB',
          returnRequestedAt: requestedAt,
        );

        expect(order.isReturnWindowExpired, isFalse);
        expect(order.canCustomerRequestReturn, isFalse);
        expect(order.needsRefund, isTrue);
        expect(order.displayPaymentStatusLabel, 'Trả hàng • Chờ hoàn tiền');
      });

      test('Delivered 2 days ago + Unpaid cannot request return', () {
        final order = _buildOrder(
          status: OrderStatus.delivered,
          paymentMethod: PaymentMethod.cod,
          paymentStatus: PaymentStatus.unpaid,
          deliveredAt:
              DateTime.now().subtract(const Duration(days: 2, hours: 1)),
        );

        expect(order.isReturnWindowExpired, isFalse);
        expect(order.canCustomerRequestReturn, isFalse);
        expect(order.needsRefund, isFalse);
      });

      test('Falls back to createdAt when deliveredAt is null', () {
        final createdAt =
            DateTime.now().subtract(const Duration(days: 2, hours: 1));
        final order = _buildOrder(
          status: OrderStatus.delivered,
          paymentStatus: PaymentStatus.paid,
          createdAt: createdAt,
          deliveredAt: null,
        );

        expect(order.effectiveDeliveredAt, createdAt);
        expect(order.isReturnWindowExpired, isFalse);
        expect(order.canCustomerRequestReturn, isTrue);
        expect(order.remainingReturnDays, 5);
      });
    });

    group('TH3-B: Delivered past 7-day return window', () {
      test('Delivered 8 days ago + Paid expires return window', () {
        final order = _buildOrder(
          status: OrderStatus.delivered,
          paymentMethod: PaymentMethod.bankTransfer,
          paymentStatus: PaymentStatus.paid,
          deliveredAt:
              DateTime.now().subtract(const Duration(days: 8, hours: 1)),
        );

        expect(order.isDeliveredOrCompleted, isTrue);
        expect(order.daysSinceDelivered, 8);
        expect(order.remainingReturnDays, 0);
        expect(order.isReturnWindowExpired, isTrue);
        expect(order.canCustomerRequestReturn, isFalse);
        expect(order.needsRefund, isFalse);
      });

      test('Delivered 7 days and 1 minute ago is expired', () {
        final order = _buildOrder(
          status: OrderStatus.completed,
          paymentStatus: PaymentStatus.paid,
          deliveredAt:
              DateTime.now().subtract(const Duration(days: 7, minutes: 1)),
        );

        expect(order.isReturnWindowExpired, isTrue);
        expect(order.canCustomerRequestReturn, isFalse);
        expect(order.remainingReturnDays, 0);
      });
    });

    group('Refunded state', () {
      test('Canceled + Refunded no longer needs refund and shows Đã hoàn tiền', () {
        final order = _buildOrder(
          status: OrderStatus.canceled,
          paymentMethod: PaymentMethod.bankTransfer,
          paymentStatus: PaymentStatus.refunded,
          cancelReason: 'Hết hàng',
        );

        expect(order.needsRefund, isFalse);
        expect(order.isCanceledUnpaid, isFalse);
        expect(order.awaitingTransfer, isFalse);
        expect(order.displayPaymentStatusLabel, 'Đã hoàn tiền');
      });

      test('Delivered + returnRequested + Refunded no longer needs refund', () {
        final order = _buildOrder(
          status: OrderStatus.delivered,
          paymentMethod: PaymentMethod.bankTransfer,
          paymentStatus: PaymentStatus.refunded,
          deliveredAt:
              DateTime.now().subtract(const Duration(days: 2, hours: 1)),
          returnRequested: true,
          returnReason: 'Đổi trả trong 7 ngày',
        );

        expect(order.needsRefund, isFalse);
        expect(order.canCustomerRequestReturn, isFalse);
        expect(order.displayPaymentStatusLabel, 'Đã hoàn tiền');
      });
    });

    group('Order.fromFirestore parsing', () {
      test('parses delivered_at, return_requested, return_reason, return_requested_at', () {
        final createdAt = DateTime.now().subtract(const Duration(days: 4));
        final deliveredAt =
            DateTime.now().subtract(const Duration(days: 2, hours: 1));
        final returnRequestedAt =
            DateTime.now().subtract(const Duration(hours: 3));

        final order = Order.fromFirestore('order_fs_1', {
          'user_id': 'uid-42',
          'status': 'delivered',
          'payment_method': 'bank_transfer',
          'payment_status': 'paid',
          'subtotal': 5000000,
          'delivery_fee': 30000,
          'total': 5030000,
          'receiver_name': 'Trần Thị B',
          'phone': '0912345678',
          'address_line': '45 Xuân Thủy',
          'district': 'Cầu Giấy',
          'city': 'Hà Nội',
          'created_at': Timestamp.fromDate(createdAt),
          'delivered_at': Timestamp.fromDate(deliveredAt),
          'return_requested': true,
          'return_reason': 'Sản phẩm không đúng mô tả • STK: 11223344 TCB',
          'return_requested_at': Timestamp.fromDate(returnRequestedAt),
        });

        expect(order.id, 'order_fs_1');
        expect(order.status, OrderStatus.delivered);
        expect(order.paymentMethod, PaymentMethod.bankTransfer);
        expect(order.paymentStatus, PaymentStatus.paid);
        expect(
          order.deliveredAt!.millisecondsSinceEpoch,
          deliveredAt.millisecondsSinceEpoch,
        );
        expect(order.returnRequested, isTrue);
        expect(
          order.returnReason,
          'Sản phẩm không đúng mô tả • STK: 11223344 TCB',
        );
        expect(
          order.returnRequestedAt!.millisecondsSinceEpoch,
          returnRequestedAt.millisecondsSinceEpoch,
        );
        expect(order.isReturnWindowExpired, isFalse);
        expect(order.canCustomerRequestReturn, isFalse);
        expect(order.needsRefund, isTrue);
        expect(order.displayPaymentStatusLabel, 'Trả hàng • Chờ hoàn tiền');
      });

      test('defaults return fields when absent in Firestore document', () {
        final order = Order.fromFirestore('order_fs_2', {
          'user_id': 'uid-99',
          'status': 'pending',
          'payment_method': 'bank_transfer',
          'payment_status': 'unpaid',
          'subtotal': 1200000,
          'delivery_fee': 0,
          'total': 1200000,
        });

        expect(order.deliveredAt, isNull);
        expect(order.returnRequested, isFalse);
        expect(order.returnReason, isNull);
        expect(order.returnRequestedAt, isNull);
        expect(order.awaitingTransfer, isTrue);
        expect(order.needsRefund, isFalse);
        expect(order.displayPaymentStatusLabel, 'Chưa thanh toán (Chờ CK)');
      });

      test('parses TH1 canceled paid and refunded statuses from Firestore', () {
        final canceledPaid = Order.fromFirestore('order_fs_3', {
          'user_id': 'uid-10',
          'status': 'canceled',
          'payment_method': 'bank_transfer',
          'payment_status': 'paid',
          'cancel_reason': 'Khách huỷ sau khi CK',
        });
        expect(canceledPaid.needsRefund, isTrue);
        expect(canceledPaid.isCanceledUnpaid, isFalse);
        expect(canceledPaid.displayPaymentStatusLabel, 'Chờ hoàn tiền');

        final canceledUnpaid = Order.fromFirestore('order_fs_4', {
          'user_id': 'uid-10',
          'status': 'canceled',
          'payment_method': 'cod',
          'payment_status': 'unpaid',
        });
        expect(canceledUnpaid.isCanceledUnpaid, isTrue);
        expect(canceledUnpaid.needsRefund, isFalse);
        expect(canceledUnpaid.displayPaymentStatusLabel, 'Huỷ khi chưa TT');

        final refunded = Order.fromFirestore('order_fs_5', {
          'user_id': 'uid-10',
          'status': 'canceled',
          'payment_method': 'bank_transfer',
          'payment_status': 'refunded',
        });
        expect(refunded.needsRefund, isFalse);
        expect(refunded.displayPaymentStatusLabel, 'Đã hoàn tiền');
      });

      test('parses TH3-B expired delivered order from Firestore', () {
        final delivered8DaysAgo =
            DateTime.now().subtract(const Duration(days: 8, hours: 2));
        final order = Order.fromFirestore('order_fs_6', {
          'user_id': 'uid-10',
          'status': 'delivered',
          'payment_method': 'bank_transfer',
          'payment_status': 'paid',
          'delivered_at': Timestamp.fromDate(delivered8DaysAgo),
        });

        expect(order.isReturnWindowExpired, isTrue);
        expect(order.canCustomerRequestReturn, isFalse);
        expect(order.remainingReturnDays, 0);
      });
    });
  });
}
