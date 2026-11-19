// lib/core/revenue_calculator.dart
// Quy tắc tính doanh thu đơn hàng thống nhất giữa Dashboard Admin và Quản lý Doanh thu Seller.
// - Không tính đơn Đã huỷ hoặc Đã hoàn tiền.
// - "Đã thanh toán" = đơn Đã giao / Hoàn tất hoặc đã xác nhận thanh toán (VietQR / COD đã thu).
// - Doanh thu thực nhận = Tổng giá trị đơn − Phí vận chuyển nội địa.

import '../models/order.dart';

class RevenueSummary {
  const RevenueSummary({
    required this.paidRevenue,
    required this.unpaidRevenue,
    required this.paidCount,
    required this.unpaidCount,
  });

  final num paidRevenue;
  final num unpaidRevenue;
  final int paidCount;
  final int unpaidCount;

  num get totalRevenue => paidRevenue + unpaidRevenue;
  int get totalValidOrders => paidCount + unpaidCount;
}

abstract final class RevenueCalculator {
  /// Đơn hàng hợp lệ để tính doanh thu (loại trừ Đã huỷ & Đã hoàn tiền).
  static bool isValidRevenueOrder(Order order) =>
      order.status != OrderStatus.canceled &&
      order.paymentStatus != PaymentStatus.refunded;

  /// Kiểm tra đơn thuộc nhóm "Đã thanh toán" (Đã giao / Hoàn tất / Đã thu tiền).
  static bool isPaidOrder(Order order) =>
      isValidRevenueOrder(order) &&
      (order.status == OrderStatus.delivered ||
          order.status == OrderStatus.completed ||
          order.paymentStatus == PaymentStatus.paid);

  /// Doanh thu thực nhận của shop = Tổng giá trị đơn − Phí vận chuyển nội địa.
  static num orderNetRevenue(Order order) {
    final net = order.total - order.deliveryFee;
    return net >= 0 ? net : order.subtotal;
  }

  /// Ngày thanh toán (đã thanh toán) hoặc ngày dự kiến thanh toán = ngày đặt + 30 ngày.
  static DateTime? paymentOrExpectedDate(Order order) {
    final created = order.createdAt;
    if (created == null) return null;
    return isPaidOrder(order) ? created : created.add(const Duration(days: 30));
  }

  /// Tổng hợp doanh thu Đã thanh toán / Chưa thanh toán cho tập đơn hàng.
  static RevenueSummary summarize(Iterable<Order> orders) {
    num paidRevenue = 0;
    num unpaidRevenue = 0;
    int paidCount = 0;
    int unpaidCount = 0;
    for (final order in orders) {
      if (!isValidRevenueOrder(order)) continue;
      final net = orderNetRevenue(order);
      if (isPaidOrder(order)) {
        paidRevenue += net;
        paidCount++;
      } else {
        unpaidRevenue += net;
        unpaidCount++;
      }
    }
    return RevenueSummary(
      paidRevenue: paidRevenue,
      unpaidRevenue: unpaidRevenue,
      paidCount: paidCount,
      unpaidCount: unpaidCount,
    );
  }
}
