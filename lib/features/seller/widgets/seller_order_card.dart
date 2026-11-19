// lib/features/seller/widgets/seller_order_card.dart
// Thẻ hiển thị 1 đơn hàng + xem trước sản phẩm + nút chuyển trạng thái.

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/customer_tier.dart';
import '../../../core/firebase_providers.dart';
import '../../../core/sepay_service.dart';
import '../../../core/settings_providers.dart';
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
      OrderStatus.pending => AppColors.flameBright,
      OrderStatus.confirmed => AppColors.navyPrimary,
      OrderStatus.packing => AppColors.tertiaryContainer,
      OrderStatus.shipped => const Color(0xFF0284C7),
      OrderStatus.delivered => AppColors.emerald,
      OrderStatus.completed => AppColors.okDark,
      OrderStatus.canceled => AppColors.crimson,
    };

/// Màu nền và màu chữ thống nhất cho nhãn trạng thái thanh toán.
({Color bg, Color fg}) sellerPaymentStatusColors(Order order) {
  if (order.paymentStatus == PaymentStatus.refunded) {
    return (bg: AppColors.emeraldBg, fg: AppColors.okDark);
  }
  if (order.needsRefund) {
    return (bg: AppColors.amberBg, fg: AppColors.amberWarn);
  }
  if (order.isCanceledUnpaid) {
    return (bg: AppColors.surfaceLow, fg: AppColors.onSurfaceVariant);
  }
  if (order.paymentStatus == PaymentStatus.paid) {
    return (bg: AppColors.emeraldBg, fg: AppColors.emerald);
  }
  return (bg: AppColors.amberBg, fg: AppColors.amberWarn);
}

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
    color: AppColors.navyPrimary,
    nextStatus: null,
    isConfirm: true,
    successMessage: 'Đã duyệt đơn hàng và trừ tồn kho.',
  ),
  OrderStatus.confirmed: (
    label: 'Đóng gói xong',
    icon: Icons.inventory_2_outlined,
    color: AppColors.tertiaryContainer,
    nextStatus: OrderStatus.packing,
    isConfirm: false,
    successMessage: 'Đã chuyển sang trạng thái Đang đóng gói.',
  ),
  OrderStatus.packing: (
    label: 'Bàn giao vận chuyển',
    icon: Icons.local_shipping_outlined,
    color: Color(0xFF0284C7),
    nextStatus: OrderStatus.shipped,
    isConfirm: false,
    successMessage: 'Đã bàn giao cho đơn vị vận chuyển.',
  ),
  OrderStatus.shipped: (
    label: 'Giao hàng thành công',
    icon: Icons.task_alt_rounded,
    color: AppColors.emerald,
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

  Future<void> _checkSepay() async {
    final store = ref.read(storeSettingsProvider).value;
    final sepayToken = SepayService.resolveApiKey(store?.sepayApiKey);
    if (sepayToken.isEmpty) {
      AppFeedback.showSnackBar(
        context,
        'Chưa có SePAY API Token trong Cài đặt cửa hàng hoặc GitHub Secret.',
        isError: true,
      );
      return;
    }

    setState(() => _busy = true);
    try {
      final matched = await SepayService.checkPaymentForOrder(
        order: widget.order,
        apiKey: sepayToken,
        targetAccountNumber: store?.bankAccountNo,
      );
      if (!mounted) return;
      if (matched != null) {
        final staffUid = ref.read(firebaseAuthProvider).currentUser?.uid ?? '';
        await ref
            .read(sellerRepositoryProvider)
            .confirmBankTransferPayment(order: widget.order, staffUid: staffUid);
        if (mounted) {
          AppFeedback.showSnackBar(
            context,
            '🎉 Đã đối soát khớp giao dịch SePAY (${widget.currencyFormat.format(matched.amountIn)})! Đơn hàng đã chuyển sang Đã thanh toán.',
            backgroundColor: AppColors.emerald,
          );
        }
      } else {
        AppFeedback.showSnackBar(
          context,
          'Chưa tìm thấy giao dịch SePAY nào khớp với mã ${widget.order.shortCode} và số tiền ${widget.currencyFormat.format(widget.order.total)}.',
          backgroundColor: AppColors.navyPrimary,
        );
      }
    } catch (e) {
      if (mounted) {
        AppFeedback.showSnackBar(context, 'Lỗi kiểm tra SePAY: $e', isError: true);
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
    final isPaid = widget.order.paymentStatus == PaymentStatus.paid;
    final ok = await AppFeedback.confirmDialog(
      context,
      title: 'Huỷ đơn hàng',
      message: isPaid
          ? 'Đơn hàng này khách ĐÃ THANH TOÁN. Sau khi huỷ, đơn sẽ chuyển sang trạng thái Chờ hoàn tiền để cửa hàng hoàn trả cho khách.'
          : 'Xác nhận huỷ đơn ${widget.order.shortCode}? Nếu đơn đã duyệt, hàng sẽ được hoàn lại kho.',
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

  Future<void> _refundOrder() async {
    final order = widget.order;
    final noteCtrl = TextEditingController();
    final customerInfo =
        (order.returnRequested ? order.returnReason : order.cancelReason)
            ?.trim();
    final amountText = widget.currencyFormat.format(order.total);
    final title = order.returnRequested
        ? 'Nhận hàng trả & Hoàn tiền'
        : 'Xác nhận đã hoàn tiền';
    final message = order.returnRequested
        ? 'Xác nhận đã nhận lại hàng trả từ khách và hoàn trả $amountText cho đơn ${order.shortCode}? Hệ thống sẽ tự động nhập hoàn tồn kho.'
        : 'Xác nhận đã hoàn trả $amountText cho đơn ${order.shortCode}?';

    final ok = await AppFeedback.confirmDialog(
      context,
      title: title,
      message: message,
      cancelLabel: 'Đóng',
      confirmLabel: 'Xác nhận hoàn tiền',
      icon: Icons.currency_exchange_rounded,
      extraContent: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (customerInfo != null && customerInfo.isNotEmpty) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.amberBg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: AppColors.amberWarn.withValues(alpha: 0.4),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Lý do & Thông tin nhận hoàn tiền của khách:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.warnDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SelectableText(
                    customerInfo,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.onSurface,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: noteCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Mã GD hoàn tiền / Ghi chú',
              hintText: 'VD: Đã CK hoàn tiền VCB, mã GD FT26...',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
    );
    final note = noteCtrl.text.trim();
    noteCtrl.dispose();
    if (!ok || !mounted) return;
    await _runAction(
      task: (repo, uid) => repo.refundOrderPayment(
        order: widget.order,
        refundNote: note.isEmpty ? 'Đã hoàn tiền cho khách' : note,
        staffUid: uid,
      ),
      successMsg: order.returnRequested
          ? 'Đã xác nhận nhận hàng trả và hoàn tiền đơn ${order.shortCode}.'
          : 'Đã xác nhận hoàn tiền cho đơn ${order.shortCode}.',
      errorPrefix: 'Lỗi xác nhận hoàn tiền',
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
    final paymentColors = sellerPaymentStatusColors(order);
    final isUnpaidVietQrPending =
        order.awaitingTransfer && order.status == OrderStatus.pending;
    final refundDetail =
        (order.returnRequested ? order.returnReason : order.cancelReason)
            ?.trim() ??
        '';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: order.status == OrderStatus.pending
              ? AppColors.flameBright.withValues(alpha: 0.45)
              : AppColors.line,
        ),
        boxShadow: AppTokens.cardShadows,
      ),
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
                        color: AppColors.surfaceLow,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '#${order.shortCode}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                          color: AppColors.navyPrimary,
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
                      style: const TextStyle(fontSize: 12.5, color: AppColors.onSurfaceVariant),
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
                        backgroundColor: AppColors.surfaceLow,
                        foregroundColor: AppColors.navyPrimary,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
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
            const Divider(height: 22, color: AppColors.line),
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
                  label:
                      '${order.paymentMethod.label} • ${order.displayPaymentStatusLabel}',
                  bgColor: paymentColors.bg,
                  fgColor: paymentColors.fg,
                ),
                if (order.invoiceInfo?.required == true)
                  SellerStatusPill(
                    label: order.invoiceInfo!.issued ? 'VAT: Đã xuất' : 'Yêu cầu VAT',
                    bgColor: AppColors.emeraldBg,
                    fgColor: AppColors.emerald,
                    borderColor: const Color(0xFFA7F3D0),
                  ),
              ],
            ),
            if (order.needsRefund) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.amberBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.amberWarn.withValues(alpha: 0.45),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          order.returnRequested
                              ? Icons.assignment_return_outlined
                              : Icons.currency_exchange_rounded,
                          size: 16,
                          color: AppColors.amberWarn,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            order.returnRequested
                                ? 'Yêu cầu trả hàng (7 ngày) • Chờ hoàn tiền'
                                : 'Đơn đã huỷ (đã thu tiền) • Chờ hoàn tiền',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.warnDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (refundDetail.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      SelectableText(
                        refundDetail,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.onSurface,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ] else if (order.status == OrderStatus.canceled &&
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
                            color: AppColors.flame,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (order.awaitingTransfer ||
                transition != null ||
                canCancel ||
                order.needsRefund) ...[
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
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (order.awaitingTransfer) ...[
                          OutlinedButton.icon(
                            onPressed: _checkSepay,
                            icon: const Icon(Icons.sync_rounded, size: 17),
                            label: const Text('Đối soát SePAY'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.navyPrimary,
                              side: const BorderSide(color: AppColors.primaryFixed),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: _confirmBankTransfer,
                            icon: const Icon(Icons.payments_outlined, size: 17),
                            label: const Text('Xác nhận đã nhận tiền'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.emerald,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ],
                        if (transition != null)
                          if (isUnpaidVietQrPending)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.amberBg,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: AppColors.amberWarn
                                      .withValues(alpha: 0.4),
                                ),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.info_outline_rounded,
                                    size: 15,
                                    color: AppColors.amberWarn,
                                  ),
                                  SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      'Chờ khách CK VietQR / Đối soát SePAY trước khi duyệt đơn',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.warnDark,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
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
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                        if (order.needsRefund)
                          ElevatedButton.icon(
                            onPressed: _refundOrder,
                            icon: const Icon(
                              Icons.currency_exchange_rounded,
                              size: 17,
                            ),
                            label: Text(
                              order.returnRequested
                                  ? 'Nhận hàng trả & Hoàn tiền'
                                  : 'Xác nhận đã hoàn tiền',
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.flame,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        if (canCancel)
                          OutlinedButton.icon(
                            onPressed: _cancelOrder,
                            icon: const Icon(Icons.cancel_outlined, size: 17),
                            label: const Text('Huỷ đơn'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.crimson,
                              side: BorderSide(
                                color: AppColors.crimson.withValues(alpha: 0.35),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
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
            color: AppColors.surfaceLow,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.line),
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
