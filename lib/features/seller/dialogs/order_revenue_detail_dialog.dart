// lib/features/seller/dialogs/order_revenue_detail_dialog.dart
// Modal xem Chi tiết doanh thu & sản phẩm của từng đơn hàng.

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/revenue_calculator.dart';
import '../../../core/theme.dart';
import '../../../models/order.dart';
import '../widgets/seller_shared.dart';

/// Hộp thoại chi tiết doanh thu và đơn hàng cho Người bán.
class OrderRevenueDetailDialog extends StatelessWidget {
  const OrderRevenueDetailDialog({
    super.key,
    required this.order,
    required this.currencyFormat,
    required this.db,
  });

  final Order order;
  final NumberFormat currencyFormat;
  final FirebaseFirestore db;

  @override
  Widget build(BuildContext context) {
    final isPaid = RevenueCalculator.isPaidOrder(order);
    final netRevenue = RevenueCalculator.orderNetRevenue(order);
    final payDate = RevenueCalculator.paymentOrExpectedDate(order);
    final dateFmt = DateFormat('dd/MM/yyyy HH:mm');
    final dayFmt = DateFormat('dd/MM/yyyy');
    final address = formatShippingAddress(order.shipping);

    return SellerDetailDialogFrame(
      title: 'Chi tiết doanh thu đơn ${order.shortCode}',
      subtitle: order.createdAt != null
          ? 'Ngày đặt: ${dateFmt.format(order.createdAt!)}'
          : null,
      maxWidth: 660,
      maxHeight: 740,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              SellerStatusPill(
                label: isPaid ? 'Đã thanh toán' : 'Chưa thanh toán',
                bgColor: isPaid
                    ? const Color(0xFFD1FAE5)
                    : const Color(0xFFFEF3C7),
                fgColor: isPaid
                    ? const Color(0xFF059669)
                    : const Color(0xFFD97706),
              ),
              SellerStatusPill(
                label: order.status.label,
                bgColor: const Color(0xFFF1F5F9),
                fgColor: const Color(0xFF334155),
                borderColor: const Color(0xFFE2E8F0),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceLow,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.line),
            ),
            child: Column(
              children: [
                SellerKeyValueRow('Khách hàng:', order.shipping.receiverName, isBold: true),
                SellerKeyValueRow('Số điện thoại:', order.shipping.phone),
                SellerKeyValueRow(
                  'Địa chỉ giao hàng:',
                  address.isNotEmpty ? address : 'Chưa cập nhật',
                ),
                SellerKeyValueRow('Phương thức thanh toán:', order.paymentMethod.label),
                SellerKeyValueRow(
                  isPaid ? 'Ngày thanh toán:' : 'Ngày dự kiến TT:',
                  payDate != null ? dayFmt.format(payDate) : '—',
                  isBold: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Sản phẩm trong đơn hàng',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 8),
          SellerOrderItemsFutureList(
            db: db,
            order: order,
            formatMoney: currencyFormat.format,
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.emeraldBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFA7F3D0)),
            ),
            child: Column(
              children: [
                _BreakdownRow(
                  'Tổng giá trị đơn hàng (khách trả)',
                  currencyFormat.format(order.total),
                ),
                const SizedBox(height: 4),
                _BreakdownRow(
                  '− Phí vận chuyển nội địa',
                  '- ${currencyFormat.format(order.deliveryFee)}',
                  valueColor: AppColors.onSurfaceVariant,
                ),
                const Divider(height: 16, color: Color(0xFFA7F3D0)),
                _BreakdownRow(
                  'Doanh thu thực nhận',
                  currencyFormat.format(netRevenue),
                  emphasize: true,
                  valueColor: AppColors.emerald,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow(
    this.label,
    this.value, {
    this.emphasize = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool emphasize;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: emphasize ? 14 : 13,
              fontWeight: emphasize ? FontWeight.w800 : FontWeight.w500,
              color: const Color(0xFF0F172A),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          textAlign: TextAlign.right,
          style: TextStyle(
            fontSize: emphasize ? 16 : 13.5,
            fontWeight: FontWeight.w800,
            color: valueColor ?? const Color(0xFF0F172A),
          ),
        ),
      ],
    );
  }
}
