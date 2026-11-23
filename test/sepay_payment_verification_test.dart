import 'package:do_an_tot_nghiem/core/sepay_service.dart';
import 'package:do_an_tot_nghiem/models/order.dart';
import 'package:flutter_test/flutter_test.dart';

Order _sampleVietQrOrder({
  String id = 'vec0qmurbfartibvda8x',
  num total = 26196700,
  OrderStatus status = OrderStatus.pending,
  PaymentStatus paymentStatus = PaymentStatus.unpaid,
  DateTime? createdAt,
}) {
  return Order(
    id: id,
    userId: 'uid_customer_1',
    status: status,
    paymentMethod: PaymentMethod.bankTransfer,
    paymentStatus: paymentStatus,
    subtotal: total,
    deliveryFee: 0,
    total: total,
    shipping: const ShippingInfo(
      receiverName: 'Customer',
      phone: '0987654321',
      addressLine: '123 Phố Huế',
      district: 'Ba Đình',
      city: 'Hà Nội',
    ),
    createdAt: createdAt ?? DateTime.now(),
  );
}

void main() {
  group('Order VietQR 15-minute payment deadline', () {
    test('not expired within 15 minutes and computes remaining duration', () {
      final now = DateTime(2026, 11, 23, 10, 10, 0);
      final order = _sampleVietQrOrder(
        createdAt: DateTime(2026, 11, 23, 10, 0, 0),
      );
      expect(order.isVietQrExpired(now: now), isFalse);
      expect(order.remainingVietQrDuration(now: now), const Duration(minutes: 5));
    });

    test('expired after 15 minutes when still pending and unpaid', () {
      final now = DateTime(2026, 11, 23, 10, 16, 0);
      final order = _sampleVietQrOrder(
        createdAt: DateTime(2026, 11, 23, 10, 0, 0),
      );
      expect(order.isVietQrExpired(now: now), isTrue);
      expect(order.remainingVietQrDuration(now: now), Duration.zero);
    });

    test('already paid or canceled orders are never marked expired', () {
      final now = DateTime(2026, 11, 23, 12, 0, 0);
      final paidOrder = _sampleVietQrOrder(
        createdAt: DateTime(2026, 11, 23, 10, 0, 0),
        paymentStatus: PaymentStatus.paid,
      );
      final canceledOrder = _sampleVietQrOrder(
        createdAt: DateTime(2026, 11, 23, 10, 0, 0),
        status: OrderStatus.canceled,
      );
      expect(paidOrder.isVietQrExpired(now: now), isFalse);
      expect(canceledOrder.isVietQrExpired(now: now), isFalse);
    });
  });

  group('SepayService.evaluateTransactions (Unpaid, Underpaid, Exact, Overpaid)', () {
    final order = _sampleVietQrOrder(total: 26196700);

    test('returns none when no transaction matches order shortCode', () {
      final result = SepayService.evaluateTransactions(
        order: order,
        targetAccountNumber: '0918433866',
        transactions: const [
          SepayTransaction(
            id: 1,
            bankBrandName: 'MBBank',
            accountNumber: '0918433866',
            transactionDate: '2026-11-23 10:05:00',
            amountIn: 500000,
            transactionContent: 'DHHOTHER999',
            referenceNumber: 'FT001',
          ),
        ],
      );
      expect(result.status, SepayMatchStatus.none);
      expect(result.totalReceived, 0);
      expect(result.remainingAmount, 26196700);
      expect(result.overpaidAmount, 0);
      expect(result.isOverpaid, isFalse);
    });

    test('returns underpaid with exact remainingAmount when customer underpays', () {
      final result = SepayService.evaluateTransactions(
        order: order,
        targetAccountNumber: '0918433866',
        transactions: const [
          SepayTransaction(
            id: 10,
            bankBrandName: 'MBBank',
            accountNumber: '0918433866',
            transactionDate: '2026-11-23 10:06:00',
            amountIn: 20000000,
            transactionContent: 'MBVCB.12345 DHHVEC0QMUR',
            referenceNumber: 'FT010',
          ),
        ],
      );
      expect(result.status, SepayMatchStatus.underpaid);
      expect(result.isUnderpaid, isTrue);
      expect(result.totalReceived, 20000000);
      expect(result.remainingAmount, 6196700);
      expect(result.overpaidAmount, 0);
    });

    test('sums multiple partial transfers for the same order and marks paid when complete', () {
      final result = SepayService.evaluateTransactions(
        order: order,
        targetAccountNumber: '0918433866',
        transactions: const [
          SepayTransaction(
            id: 10,
            bankBrandName: 'MBBank',
            accountNumber: '0918433866',
            transactionDate: '2026-11-23 10:06:00',
            amountIn: 20000000,
            transactionContent: 'DHHVEC0QMUR',
            referenceNumber: 'FT010',
          ),
          SepayTransaction(
            id: 11,
            bankBrandName: 'MBBank',
            accountNumber: '0918433866',
            transactionDate: '2026-11-23 10:09:00',
            amountIn: 6196700,
            transactionContent: 'CHUYEN BU DHHVEC0QMUR',
            referenceNumber: 'FT011',
          ),
        ],
      );
      expect(result.status, SepayMatchStatus.paid);
      expect(result.isPaid, isTrue);
      expect(result.totalReceived, 26196700);
      expect(result.remainingAmount, 0);
      expect(result.overpaidAmount, 0);
      expect(result.isOverpaid, isFalse);
      expect(result.matchedTransactions.length, 2);
    });

    test('marks paid and calculates exact overpaidAmount when customer overpays', () {
      final result = SepayService.evaluateTransactions(
        order: order,
        targetAccountNumber: '0918433866',
        transactions: const [
          SepayTransaction(
            id: 20,
            bankBrandName: 'MBBank',
            accountNumber: '0918433866',
            transactionDate: '2026-11-23 10:07:00',
            amountIn: 26200000,
            transactionContent: 'DHHVEC0QMUR',
            referenceNumber: 'FT020',
          ),
        ],
      );
      expect(result.status, SepayMatchStatus.paid);
      expect(result.isPaid, isTrue);
      expect(result.isOverpaid, isTrue);
      expect(result.totalReceived, 26200000);
      expect(result.remainingAmount, 0);
      expect(result.overpaidAmount, 3300);
    });
  });
}
