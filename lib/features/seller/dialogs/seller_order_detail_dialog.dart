// lib/features/seller/dialogs/seller_order_detail_dialog.dart
// Dialog xem chi tiết đơn hàng của Người bán (khách hàng, VAT, sản phẩm, lịch sử).

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme.dart';
import '../../../models/order.dart';
import '../widgets/seller_order_card.dart';
import '../widgets/seller_shared.dart';

/// Hộp thoại chi tiết đơn hàng dành cho Người bán.
class SellerOrderDetailDialog extends StatelessWidget {
  const SellerOrderDetailDialog({
    super.key,
    required this.order,
    required this.currencyFormat,
    required this.db,
    required this.productImages,
  });

  final Order order;
  final NumberFormat currencyFormat;
  final FirebaseFirestore db;
  final Map<String, String?> productImages;

  @override
  Widget build(BuildContext context) {
    final statusColor = sellerOrderStatusColor(order.status);
    final paymentColors = sellerPaymentStatusColors(order);
    final dateFmt = DateFormat('dd/MM/yyyy HH:mm');
    final inv = order.invoiceInfo;
    final address = formatShippingAddress(order.shipping);

    return SellerDetailDialogFrame(
      title: 'Chi tiết đơn ${order.shortCode}',
      subtitle:
          order.createdAt != null ? 'Đặt lúc ${dateFmt.format(order.createdAt!)}' : null,
      maxWidth: 680,
      maxHeight: 760,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              SellerStatusPill(
                label: order.status.label,
                bgColor: statusColor.withValues(alpha: 0.12),
                fgColor: statusColor,
                borderColor: statusColor.withValues(alpha: 0.35),
              ),
              SellerStatusPill(
                label:
                    '${order.paymentMethod.label} • ${order.displayPaymentStatusLabel}',
                bgColor: paymentColors.bg,
                fgColor: paymentColors.fg,
              ),
            ],
          ),
          const SizedBox(height: 16),
          const _SectionTitle('Thông tin khách hàng & Giao hàng'),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceLow,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.line),
            ),
            child: Column(
              children: [
                SellerKeyValueRow('Người nhận:', order.shipping.receiverName, isBold: true),
                SellerKeyValueRow('Số điện thoại:', order.shipping.phone),
                SellerKeyValueRow('Địa chỉ:', address.isNotEmpty ? address : 'Chưa cập nhật'),
                if (order.shipping.note.trim().isNotEmpty)
                  SellerKeyValueRow('Ghi chú:', order.shipping.note, isItalic: true),
                if (order.cancelReason != null && order.cancelReason!.isNotEmpty)
                  SellerKeyValueRow(
                    'Lý do huỷ:',
                    order.cancelReason!,
                    valueColor: const Color(0xFFDC2626),
                  ),
                if (order.returnRequested)
                  SellerKeyValueRow(
                    'Yêu cầu trả hàng:',
                    (order.returnReason?.trim().isNotEmpty ?? false)
                        ? order.returnReason!.trim()
                        : 'Khách đã gửi yêu cầu trả hàng (trong 7 ngày)',
                    valueColor: AppColors.amberWarn,
                  ),
              ],
            ),
          ),
          if (inv?.required == true) ...[
            const SizedBox(height: 16),
            const _SectionTitle('Thông tin hoá đơn VAT'),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFBBF7D0)),
              ),
              child: Column(
                children: [
                  SellerKeyValueRow('Tên công ty:', inv!.companyName),
                  SellerKeyValueRow('Mã số thuế:', inv.taxCode, isBold: true),
                  SellerKeyValueRow('Địa chỉ công ty:', inv.companyAddress),
                  SellerKeyValueRow('Email nhận HĐ:', inv.email),
                  SellerKeyValueRow(
                    'Trạng thái xuất HĐ:',
                    inv.issued
                        ? 'Đã xuất hoá đơn${inv.invoiceNumber.isNotEmpty ? ' (Số: ${inv.invoiceNumber})' : ''}'
                        : 'Chờ kế toán / Admin xuất hoá đơn',
                    isBold: true,
                    valueColor: inv.issued
                        ? const Color(0xFF15803D)
                        : const Color(0xFFD97706),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          _SectionTitle('Danh sách sản phẩm (${order.itemCount})'),
          const SizedBox(height: 8),
          SellerOrderItemsFutureList(
            db: db,
            order: order,
            formatMoney: currencyFormat.format,
            productImages: productImages,
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceLow,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.line),
            ),
            child: Column(
              children: [
                _MoneySummaryRow('Tạm tính', currencyFormat.format(order.subtotal)),
                const SizedBox(height: 4),
                _MoneySummaryRow('Phí giao hàng', currencyFormat.format(order.deliveryFee)),
                const Divider(height: 16),
                _MoneySummaryRow(
                  'Tổng thanh toán',
                  currencyFormat.format(order.total),
                  emphasize: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const _SectionTitle('Lịch sử trạng thái'),
          const SizedBox(height: 8),
          _OrderHistoryTimeline(db: db, orderId: order.id, dateFmt: dateFmt),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w800,
        color: Color(0xFF0F172A),
      ),
    );
  }
}

class _MoneySummaryRow extends StatelessWidget {
  const _MoneySummaryRow(this.label, this.value, {this.emphasize = false});
  final String label;
  final String value;
  final bool emphasize;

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
              color: emphasize ? const Color(0xFF0F172A) : const Color(0xFF64748B),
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
            color: emphasize ? AppColors.flame : AppColors.onSurface,
          ),
        ),
      ],
    );
  }
}

class _OrderHistoryTimeline extends StatelessWidget {
  const _OrderHistoryTimeline({
    required this.db,
    required this.orderId,
    required this.dateFmt,
  });

  final FirebaseFirestore db;
  final String orderId;
  final DateFormat dateFmt;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
      future: db
          .collection('orders')
          .doc(orderId)
          .collection('history')
          .orderBy('created_at', descending: false)
          .get(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(10),
            child: Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) {
          return const Text(
            'Chưa có lịch sử cập nhật.',
            style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
          );
        }
        return Column(
          children: [
            for (final doc in docs)
              Builder(
                builder: (_) {
                  final data = doc.data();
                  final fromRaw = data['from_status'] as String? ?? '';
                  final toRaw = data['to_status'] as String? ?? '';
                  final at = (data['created_at'] as Timestamp?)?.toDate();
                  final toStatus = OrderStatus.fromValue(toRaw);
                  final label = fromRaw.isNotEmpty
                      ? '${OrderStatus.fromValue(fromRaw).label} → ${toStatus.label}'
                      : toStatus.label;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: sellerOrderStatusColor(toStatus),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            label,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                        ),
                        if (at != null) ...[
                          const SizedBox(width: 8),
                          Text(
                            dateFmt.format(at),
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}
