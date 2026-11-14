// lib/features/seller/widgets/seller_order_card.dart
// Thẻ hiển thị 1 đơn hàng + xem trước sản phẩm + nút chuyển trạng thái.

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/customer_tier.dart';
import '../../../core/firebase_providers.dart';
import '../../../core/theme.dart';
import '../../../core/widgets/app_product_image.dart';
import '../../../core/widgets/app_ui_components.dart';
import '../../../models/order.dart';
import '../../../repositories/seller_repository.dart';
import '../dialogs/seller_order_detail_dialog.dart';
import '../seller_providers.dart';
import 'seller_shared.dart';

/// Màu đại diện thống nhất cho từng trạng thái đơn hàng.
Color sellerOrderStatusColor(OrderStatus status) => switch (status) {
      OrderStatus.pending => const Color(0xFFF59E0B),
      OrderStatus.confirmed => const Color(0xFF3B82F6),
      OrderStatus.packing => const Color(0xFF8B5CF6),
      OrderStatus.shipped => const Color(0xFF06B6D4),
      OrderStatus.delivered => const Color(0xFF10B981),
      OrderStatus.completed => const Color(0xFF059669),
      OrderStatus.canceled => const Color(0xFFEF4444),
    };

typedef _OrderTransition = ({
  String label,
  IconData icon,
  Color color,
  OrderStatus? nextStatus,
  bool isConfirm,
  String successMessage,
});

const Map<OrderStatus, _OrderTransition> _orderTransitions = {
  OrderStatus.pending: (
    label: 'Duyệt đơn & Trừ kho',
    icon: Icons.check_circle_outline_rounded,
    color: AppColors.brand600,
    nextStatus: null,
    isConfirm: true,
    successMessage: 'Đã duyệt đơn hàng và trừ tồn kho.',
  ),
  OrderStatus.confirmed: (
    label: 'Đóng gói xong',
    icon: Icons.inventory_2_outlined,
    color: Color(0xFF7C3AED),
    nextStatus: OrderStatus.packing,
    isConfirm: false,
    successMessage: 'Đã chuyển sang trạng thái Đang đóng gói.',
  ),
  OrderStatus.packing: (
    label: 'Bàn giao vận chuyển',
    icon: Icons.local_shipping_outlined,
    color: Color(0xFF0891B2),
    nextStatus: OrderStatus.shipped,
    isConfirm: false,
    successMessage: 'Đã bàn giao cho đơn vị vận chuyển.',
  ),
  OrderStatus.shipped: (
    label: 'Giao hàng thành công',
    icon: Icons.task_alt_rounded,
    color: Color(0xFF059669),
    nextStatus: OrderStatus.delivered,
    isConfirm: false,
    successMessage: 'Đã xác nhận giao hàng thành công.',
  ),
};

/// Thẻ hiển thị đơn hàng trong danh sách Seller Orders.
class SellerOrderCard extends ConsumerStatefulWidget {
  const SellerOrderCard({
    super.key,
    required this.order,
    required this.currencyFormat,
    required this.db,
    required this.productImages,
    this.customerTier,
  });

  final Order order;
  final NumberFormat currencyFormat;
  final FirebaseFirestore db;
  final Map<String, String?> productImages;
  final CustomerTier? customerTier;

  @override
  ConsumerState<SellerOrderCard> createState() => _SellerOrderCardState();
}

class _SellerOrderCardState extends ConsumerState<SellerOrderCard> {
  bool _busy = false;

  Future<void> _runAction({
    required Future<void> Function(SellerRepository repo, String staffUid) task,
    required String successMsg,
    required String errorPrefix,
  }) async {
    final staffUid = ref.read(firebaseAuthProvider).currentUser?.uid ?? '';
    setState(() => _busy = true);
    try {
      await task(ref.read(sellerRepositoryProvider), staffUid);
      if (mounted) AppFeedback.showSnackBar(context, successMsg);
    } catch (e) {
      if (mounted) {
        AppFeedback.showSnackBar(context, '$errorPrefix: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmBankTransfer() async {
    final ok = await AppFeedback.confirmDialog(
      context,
      title: 'Xác nhận tiền chuyển khoản',
      message:
          'Bạn đã kiểm tra tài khoản và xác nhận nhận đủ ${widget.currencyFormat.format(widget.order.total)} cho đơn ${widget.order.shortCode}?',
      cancelLabel: 'Huỷ',
      confirmLabel: 'Xác nhận',
    );
    if (!ok || !mounted) return;
    await _runAction(
      task: (repo, uid) =>
          repo.confirmBankTransferPayment(order: widget.order, staffUid: uid),
      successMsg: 'Đã xác nhận thanh toán chuyển khoản.',
      errorPrefix: 'Lỗi xác nhận thanh toán',
    );
  }

  Future<void> _cancelOrder() async {
    final reasonCtrl = TextEditingController();
    final ok = await AppFeedback.confirmDialog(
      context,
      title: 'Huỷ đơn hàng',
      message:
          'Xác nhận huỷ đơn ${widget.order.shortCode}? Nếu đơn đã duyệt, hàng sẽ được hoàn lại kho.',
      cancelLabel: 'Đóng',
      confirmLabel: 'Xác nhận huỷ',
      isDestructive: true,
      extraContent: TextField(
        controller: reasonCtrl,
        maxLines: 2,
        decoration: const InputDecoration(
          labelText: 'Lý do huỷ đơn',
          hintText: 'VD: Khách đổi ý, hết hàng đột xuất...',
          border: OutlineInputBorder(),
        ),
      ),
    );
    final reason = reasonCtrl.text.trim();
    reasonCtrl.dispose();
    if (!ok || !mounted) return;
    await _runAction(
      task: (repo, uid) => repo.cancelOrderByStaff(
        order: widget.order,
        reason: reason.isEmpty ? 'Người bán huỷ đơn' : reason,
        staffUid: uid,
      ),
      successMsg: 'Đã huỷ đơn ${widget.order.shortCode}.',
      errorPrefix: 'Lỗi huỷ đơn',
    );
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final statusColor = sellerOrderStatusColor(order.status);
    final created = order.createdAt != null
        ? DateFormat('dd/MM/yyyy HH:mm').format(order.createdAt!)
        : '—';
    final address = formatShippingAddress(order.shipping);
    final transition = _orderTransitions[order.status];
    final canCancel = order.status != OrderStatus.delivered &&
        order.status != OrderStatus.completed &&
        order.status != OrderStatus.canceled;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '#${order.shortCode}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ),
                    if (widget.customerTier != null)
                      SellerStatusPill(
                        label: widget.customerTier!.label,
                        icon: widget.customerTier!.badgeIcon,
                        bgColor: widget.customerTier!.bgColor,
                        fgColor: widget.customerTier!.color,
                        borderColor: widget.customerTier!.borderColor,
                        fontSize: 11,
                      ),
                    Text(
                      created,
                      style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SellerStatusPill(
                      label: order.status.label,
                      bgColor: statusColor.withValues(alpha: 0.12),
                      fgColor: statusColor,
                      borderColor: statusColor.withValues(alpha: 0.3),
                    ),
                    TextButton.icon(
                      onPressed: () => showDialog(
                        context: context,
                        builder: (_) => SellerOrderDetailDialog(
                          order: order,
                          currencyFormat: widget.currencyFormat,
                          db: widget.db,
                          productImages: widget.productImages,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        backgroundColor: const Color(0xFFEFF6FF),
                        foregroundColor: AppColors.brand600,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      ),
                      icon: const Icon(Icons.visibility_outlined, size: 16),
                      label: const Text(
                        'Xem chi tiết',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const Divider(height: 22, color: Color(0xFFF1F5F9)),
            Wrap(
              spacing: 16,
              runSpacing: 6,
              children: [
                Text(
                  '${order.shipping.receiverName} • ${order.shipping.phone}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: Color(0xFF0F172A),
                  ),
                ),
                if (address.isNotEmpty)
                  Text(
                    address,
                    style: const TextStyle(fontSize: 13, color: Color(0xFF475569)),
                  ),
              ],
            ),
            if (order.shipping.note.trim().isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Ghi chú: ${order.shipping.note}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontStyle: FontStyle.italic,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                SellerStatusPill(
                  label: '${order.paymentMethod.label} • ${order.paymentStatus.label}',
                  bgColor: order.paymentStatus == PaymentStatus.paid
                      ? const Color(0xFFD1FAE5)
                      : const Color(0xFFFEF3C7),
                  fgColor: order.paymentStatus == PaymentStatus.paid
                      ? const Color(0xFF059669)
                      : const Color(0xFFD97706),
                ),
                if (order.invoiceInfo?.required == true)
                  SellerStatusPill(
                    label: order.invoiceInfo!.issued ? 'VAT: Đã xuất' : 'Yêu cầu VAT',
                    bgColor: const Color(0xFFECFDF5),
                    fgColor: const Color(0xFF047857),
                    borderColor: const Color(0xFFA7F3D0),
                  ),
              ],
            ),
            if (order.status == OrderStatus.canceled &&
                (order.cancelReason?.isNotEmpty ?? false)) ...[
              const SizedBox(height: 8),
              Text(
                'Lý do huỷ: ${order.cancelReason}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFFDC2626),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 12),
            _OrderItemsPreview(
              order: order,
              db: widget.db,
              currencyFormat: widget.currencyFormat,
              productImages: widget.productImages,
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: 12,
                runSpacing: 4,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '${order.itemCount} sản phẩm',
                    style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                  ),
                  RichText(
                    text: TextSpan(
                      style: const TextStyle(fontSize: 13.5, color: Color(0xFF475569)),
                      children: [
                        const TextSpan(text: 'Tổng đơn: '),
                        TextSpan(
                          text: widget.currencyFormat.format(order.total),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFDC2626),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (order.awaitingTransfer || transition != null || canCancel) ...[
              const Divider(height: 22, color: Color(0xFFF1F5F9)),
              _busy
                  ? const SizedBox(
                      height: 36,
                      child: Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    )
                  : Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (order.awaitingTransfer)
                          ElevatedButton.icon(
                            onPressed: _confirmBankTransfer,
                            icon: const Icon(Icons.payments_outlined, size: 17),
                            label: const Text('Xác nhận đã nhận tiền'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF059669),
                              foregroundColor: Colors.white,
                            ),
                          ),
                        if (transition != null)
                          ElevatedButton.icon(
                            onPressed: () => _runAction(
                              task: (repo, uid) => transition.isConfirm
                                  ? repo.confirmOrder(order: order, staffUid: uid)
                                  : repo.updateOrderStatus(
                                      order: order,
                                      nextStatus: transition.nextStatus!,
                                      staffUid: uid,
                                    ),
                              successMsg: transition.successMessage,
                              errorPrefix: 'Lỗi cập nhật trạng thái',
                            ),
                            icon: Icon(transition.icon, size: 17),
                            label: Text(transition.label),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: transition.color,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        if (canCancel)
                          OutlinedButton.icon(
                            onPressed: _cancelOrder,
                            icon: const Icon(Icons.cancel_outlined, size: 17),
                            label: const Text('Huỷ đơn'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFFDC2626),
                              side: const BorderSide(color: Color(0xFFFCA5A5)),
                            ),
                          ),
                      ],
                    ),
            ],
          ],
        ),
      ),
    );
  }
}

class _OrderItemsPreview extends StatefulWidget {
  const _OrderItemsPreview({
    required this.order,
    required this.db,
    required this.currencyFormat,
    required this.productImages,
  });

  final Order order;
  final FirebaseFirestore db;
  final NumberFormat currencyFormat;
  final Map<String, String?> productImages;

  @override
  State<_OrderItemsPreview> createState() => _OrderItemsPreviewState();
}

class _OrderItemsPreviewState extends State<_OrderItemsPreview> {
  late Stream<QuerySnapshot<Map<String, dynamic>>> _itemsStream;

  @override
  void initState() {
    super.initState();
    _itemsStream = _createStream();
  }

  @override
  void didUpdateWidget(covariant _OrderItemsPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.order.id != widget.order.id || oldWidget.db != widget.db) {
      _itemsStream = _createStream();
    }
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> _createStream() {
    return widget.db
        .collection('orders')
        .doc(widget.order.id)
        .collection('items')
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final currencyFormat = widget.currencyFormat;
    final productImages = widget.productImages;
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _itemsStream,
      builder: (context, snap) {
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) {
          return Text(
            '${order.firstItemName} (${order.itemCount} sản phẩm)',
            style: const TextStyle(fontSize: 13, color: Color(0xFF334155)),
          );
        }
        final items =
            docs.map((d) => OrderItem.fromFirestore(d.id, d.data())).toList();
        return Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            children: [
              for (int i = 0; i < items.length; i++) ...[
                if (i > 0) const Divider(height: 12, color: Color(0xFFE2E8F0)),
                Row(
                  children: [
                    AppProductImage(
                      image: productImages[items[i].productId],
                      width: 40,
                      height: 40,
                      borderRadius: BorderRadius.circular(6),
                      backgroundColor: const Color(0xFFF1F5F9),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        items[i].productName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'x${items[i].quantity}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF475569),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      currencyFormat.format(items[i].lineTotal),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
