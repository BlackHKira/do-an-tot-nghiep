import 'package:do_an_tot_nghiem/core/sepay_service.dart';
import 'package:do_an_tot_nghiem/models/order.dart';
import 'package:do_an_tot_nghiem/repositories/order_repository.dart';
import 'package:do_an_tot_nghiem/repositories/seller_repository.dart';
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
      expect(result.traceId, startsWith('TRC-DHHVEC0QMUR-'));
      expect(result.checkedAt, isNotNull);
    });

    test('matches masked account ******3866 from settings/sepay_feed with MoMo content', () {
      final stagingOrder = _sampleVietQrOrder(
        id: 'YSkdzNxuWItes28rk5Bi',
        total: 116400,
      );
      final result = SepayService.evaluateTransactions(
        order: stagingOrder,
        targetAccountNumber: '0918433866',
        transactions: const [
          SepayTransaction(
            id: 160142399820,
            bankBrandName: 'MBBank',
            accountNumber: '******3866',
            transactionDate: '2026-12-04 14:12:00',
            amountIn: 116400,
            transactionContent:
                '160142399820-DHHYSKDZNXU-CHUYEN TIEN-OQCH000PqXrx-MOMO160142399820MOMO',
            referenceNumber: '****0489',
          ),
        ],
      );
      expect(result.status, SepayMatchStatus.paid);
      expect(result.isPaid, isTrue);
      expect(result.totalReceived, 116400);
    });

    test('rejects masked account ******9999 when suffix does not match target', () {
      final stagingOrder = _sampleVietQrOrder(
        id: 'YSkdzNxuWItes28rk5Bi',
        total: 116400,
      );
      final result = SepayService.evaluateTransactions(
        order: stagingOrder,
        targetAccountNumber: '0918433866',
        transactions: const [
          SepayTransaction(
            id: 160142399821,
            bankBrandName: 'MBBank',
            accountNumber: '******9999',
            transactionDate: '2026-12-04 14:12:00',
            amountIn: 116400,
            transactionContent: 'DHHYSKDZNXU',
            referenceNumber: '****0490',
          ),
        ],
      );
      expect(result.status, SepayMatchStatus.none);
      expect(result.totalReceived, 0);
    });
  });

  group('Anti-Overselling 2-tier protection (placeOrder & confirmOrder)', () {
    test('OrderRepository.validateStockSufficiency throws StateError when stock_available is insufficient', () {
      expect(
        () => OrderRepository.validateStockSufficiency(
          qtyByProduct: const {'prod_laptop_1': 2},
          availableByProduct: const {'prod_laptop_1': 1},
          nameByProduct: const {'prod_laptop_1': 'MacBook Pro M4'},
        ),
        throwsA(isA<StateError>()),
      );

      // Should pass when stock is sufficient
      OrderRepository.validateStockSufficiency(
        qtyByProduct: const {'prod_laptop_1': 1},
        availableByProduct: const {'prod_laptop_1': 1},
        nameByProduct: const {'prod_laptop_1': 'MacBook Pro M4'},
      );
    });

    test('SellerRepository.validateReservableStock blocks confirmation when stock_available is 0', () {
      expect(
        () => SellerRepository.validateReservableStock(
          orderShortCode: 'DHHORDSECON',
          productId: 'prod_laptop_1',
          requestedQty: 1,
          onHand: 1,
          reserved: 1,
          available: 0,
        ),
        throwsA(isA<StateError>()),
      );

      // Should pass when stock is available
      SellerRepository.validateReservableStock(
        orderShortCode: 'DHHORDFIRST',
        productId: 'prod_laptop_1',
        requestedQty: 1,
        onHand: 1,
        reserved: 0,
        available: 1,
      );
    });
  });

  group('SepayService proxy & key resolution', () {
    test('normalizeProxyUrl prepends https:// when scheme is omitted', () {
      expect(
        SepayService.normalizeProxyUrl('sepay-proxy.blackkira2004.workers.dev'),
        'https://sepay-proxy.blackkira2004.workers.dev',
      );
      expect(
        SepayService.normalizeProxyUrl('https://sepay-proxy.blackkira2004.workers.dev/transactions'),
        'https://sepay-proxy.blackkira2004.workers.dev/transactions',
      );
      expect(
        SepayService.normalizeProxyUrl('http://localhost:8787/transactions'),
        'http://localhost:8787/transactions',
      );
      expect(SepayService.normalizeProxyUrl('   '), isEmpty);
    });

    test('resolveApiKey prefers non-empty settingsKey and trims whitespace', () {
      expect(SepayService.resolveApiKey('  secret-token  '), 'secret-token');
      expect(SepayService.resolveApiKey('   '), isEmpty);
      expect(SepayService.resolveApiKey(null), isEmpty);
    });

    test('verifyOrderPayment returns apiReachable=false when both token and proxy are absent', () async {
      final order = Order.fromFirestore('order_no_token', {
        'user_id': 'u1',
        'status': 'pending',
        'payment_method': 'bank_transfer',
        'payment_status': 'unpaid',
        'subtotal': 100000,
        'delivery_fee': 0,
        'total': 100000,
      });
      final result = await SepayService.verifyOrderPayment(
        order: order,
        apiKey: '',
      );
      expect(result.status, SepayMatchStatus.none);
      expect(result.apiReachable, isFalse);
      expect(result.expectedTotal, 100000);
    });
  });
}
