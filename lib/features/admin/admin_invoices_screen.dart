// lib/features/admin/admin_invoices_screen.dart
// Màn hình Quản lý Yêu cầu Xuất Hoá đơn GTGT (VAT) & Xuất báo cáo Kế toán cho Admin.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/csv_exporter.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/order.dart';
import '../../repositories/admin_repository.dart';
import '../seller/seller_providers.dart';
import 'widgets/admin_ui_helpers.dart';

class AdminInvoicesScreen extends ConsumerStatefulWidget {
  const AdminInvoicesScreen({super.key});

  @override
  ConsumerState<AdminInvoicesScreen> createState() =>
      _AdminInvoicesScreenState();
}

class _AdminInvoicesScreenState extends ConsumerState<AdminInvoicesScreen> {
  String _searchQuery = '';
  String _statusFilter = 'all';
  String _paymentFilter = 'all';

  void _copyValue(String value, String label) {
    Clipboard.setData(ClipboardData(text: value));
    AppFeedback.showSnackBar(
      context,
      'Đã sao chép $label: $value',
      duration: const Duration(seconds: 2),
    );
  }

  Future<void> _exportVatCsv(List<Order> orders) async {
    const headers = [
      'Mã đơn',
      'Ngày đặt',
      'Trạng thái đơn',
      'Phương thức TT',
      'Tình trạng tiền',
      'Tên công ty / Đơn vị',
      'Mã số thuế (MST)',
      'Địa chỉ ĐKKD',
      'Email nhận HĐ',
      'Tiền hàng (VNĐ)',
      'Phí ship (VNĐ)',
      'Tổng thanh toán (VNĐ)',
      'Trạng thái VAT',
      'Số hoá đơn VAT',
      'Người xuất',
    ];
    final rows = orders.map((o) {
      final inv = o.invoiceInfo!;
      final vatStatus = o.status == OrderStatus.canceled
          ? 'Đơn đã huỷ'
          : (inv.issued ? 'Đã xuất HĐ' : 'Chờ xuất HĐ');
      return [
        o.shortCode,
        o.createdAt != null ? formatDateTime(o.createdAt!) : '',
        o.status.label,
        o.paymentMethod.label,
        o.paymentStatus.label,
        inv.companyName,
        inv.taxCode,
        inv.companyAddress,
        inv.email,
        o.subtotal.round().toString(),
        o.deliveryFee.round().toString(),
        o.total.round().toString(),
        vatStatus,
        inv.invoiceNumber,
        inv.issuedBy,
      ];
    }).toList();

    final downloaded = await CsvExporter.exportCsv(
      filename: 'dhhshop_hoa_don_vat_${DateTime.now().millisecondsSinceEpoch}.csv',
      headers: headers,
      rows: rows,
    );
    if (!mounted) return;
    AppFeedback.showSnackBar(
      context,
      downloaded
          ? 'Đã xuất file CSV ${orders.length} yêu cầu hoá đơn VAT.'
          : 'Đã sao chép bảng kê hoá đơn VAT vào bộ nhớ tạm.',
      backgroundColor: AppColors.ok,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(sellerOrdersStreamProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: ordersAsync.when(
        loading: () => const AppLoadingState(),
        error: (err, _) => AppErrorState(
          message: 'Không tải được dữ liệu đơn hàng: $err',
          onRetry: () => ref.invalidate(sellerOrdersStreamProvider),
        ),
        data: (allOrders) {
          final vatOrders =
              allOrders.where((o) => o.invoiceInfo?.required == true).toList();
          final pendingOrders = vatOrders.where(
            (o) =>
                !(o.invoiceInfo?.issued ?? false) &&
                o.status != OrderStatus.canceled,
          );
          final issuedCount =
              vatOrders.where((o) => o.invoiceInfo?.issued ?? false).length;
          final canceledCount =
              vatOrders.where((o) => o.status == OrderStatus.canceled).length;
          final pendingCount = pendingOrders.length;

          final validVatValue = vatOrders
              .where((o) => o.status != OrderStatus.canceled)
              .fold<num>(0, (acc, o) => acc + o.total);
          final pendingVatValue =
              pendingOrders.fold<num>(0, (acc, o) => acc + o.total);

          final q = _searchQuery.trim().toLowerCase();
          final normQ = normalizeSearch(_searchQuery);

          final filtered = vatOrders.where((o) {
            final inv = o.invoiceInfo!;
            if (_statusFilter == 'pending_issue' &&
                (inv.issued || o.status == OrderStatus.canceled)) {
              return false;
            }
            if (_statusFilter == 'issued' && !inv.issued) return false;
            if (_statusFilter == 'canceled' &&
                o.status != OrderStatus.canceled) {
              return false;
            }
            if (_paymentFilter == 'paid' &&
                o.paymentStatus != PaymentStatus.paid) {
              return false;
            }
            if (_paymentFilter == 'unpaid' &&
                o.paymentStatus != PaymentStatus.unpaid) {
              return false;
            }
            if (q.isEmpty) return true;
            return o.shortCode.toLowerCase().contains(q) ||
                inv.taxCode.toLowerCase().contains(q) ||
                inv.email.toLowerCase().contains(q) ||
                inv.invoiceNumber.toLowerCase().contains(q) ||
                inv.companyName.toLowerCase().contains(q) ||
                (normQ.isNotEmpty &&
                    normalizeSearch(inv.companyName).contains(normQ)) ||
                o.shipping.receiverName.toLowerCase().contains(q) ||
                o.shipping.phone.toLowerCase().contains(q);
          }).toList();

          final isMobile = MediaQuery.sizeOf(context).width < 600;

          return ListView(
            padding: EdgeInsets.all(isMobile ? 14 : 24),
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hoá đơn VAT & Kế toán',
                        style: TextStyle(
                          fontSize: isMobile ? 20 : 24,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink1,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Theo dõi đơn hàng yêu cầu xuất hoá đơn đỏ GTGT, kiểm tra MST và xuất bảng kê CSV kế toán.',
                        style: TextStyle(fontSize: 13.5, color: AppColors.ink3),
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    onPressed:
                        filtered.isEmpty ? null : () => _exportVatCsv(filtered),
                    icon: const Icon(Icons.file_download_outlined, size: 18),
                    label: const Text(
                      'Xuất CSV Kế toán VAT',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.ink1,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              LayoutBuilder(
                builder: (_, constraints) {
                  final isWide = constraints.maxWidth > 760;
                  final w = isWide
                      ? (constraints.maxWidth - 36) / 4
                      : (constraints.maxWidth - 12) / 2;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final (title, val, sub, icon, color) in [
                        (
                          'YÊU CẦU XUẤT VAT',
                          '${vatOrders.length}',
                          'Tổng số đơn có tick VAT',
                          Icons.receipt_long_rounded,
                          const Color(0xFF3B82F6),
                        ),
                        (
                          'CHỜ XUẤT HOÁ ĐƠN',
                          '$pendingCount',
                          'Giá trị: ${formatPrice(pendingVatValue)}',
                          Icons.pending_actions_rounded,
                          const Color(0xFFD97706),
                        ),
                        (
                          'ĐÃ XUẤT HOÁ ĐƠN',
                          '$issuedCount',
                          'Đã cấp số hoá đơn điện tử',
                          Icons.verified_rounded,
                          AppColors.ok,
                        ),
                        (
                          'TỔNG GIÁ TRỊ HỢP LỆ',
                          formatPrice(validVatValue),
                          'Không tính $canceledCount đơn huỷ',
                          Icons.account_balance_wallet_rounded,
                          const Color(0xFF8B5CF6),
                        ),
                      ])
                        AppMetricCard(
                          title: title,
                          value: val,
                          subtitle: sub,
                          icon: icon,
                          color: color,
                          width: w,
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 20),
              AppSearchFilterHeader(
                hintText:
                    'Tìm theo mã đơn, tên công ty, mã số thuế, số hoá đơn hoặc email...',
                onSearchChanged: (v) => setState(() => _searchQuery = v),
                filters: [
                  for (final (key, label) in [
                    ('all', 'Tất cả (${vatOrders.length})'),
                    ('pending_issue', 'Chờ xuất HĐ ($pendingCount)'),
                    ('issued', 'Đã xuất HĐ ($issuedCount)'),
                    ('canceled', 'Đơn đã huỷ ($canceledCount)'),
                  ])
                    AppFilterChip(
                      label: label,
                      isSelected: _statusFilter == key,
                      onTap: () => setState(() => _statusFilter = key),
                    ),
                  DropdownButton<String>(
                    value: _paymentFilter,
                    underline: const SizedBox(),
                    items: const [
                      DropdownMenuItem(
                        value: 'all',
                        child: Text('Mọi TT tiền', style: TextStyle(fontSize: 13)),
                      ),
                      DropdownMenuItem(
                        value: 'paid',
                        child: Text('Đã thu tiền', style: TextStyle(fontSize: 13)),
                      ),
                      DropdownMenuItem(
                        value: 'unpaid',
                        child: Text('Chưa thu tiền', style: TextStyle(fontSize: 13)),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _paymentFilter = v);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (filtered.isEmpty)
                AppEmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: vatOrders.isEmpty
                      ? 'Chưa có đơn hàng nào yêu cầu xuất hoá đơn VAT.'
                      : 'Không tìm thấy hoá đơn VAT phù hợp bộ lọc.',
                  subtitle:
                      'Khi khách hàng tích chọn "Yêu cầu xuất hoá đơn điện tử (VAT)" ở bước Đặt hàng, yêu cầu sẽ tự động xuất hiện tại đây.',
                )
              else
                Column(
                  children: [
                    for (final order in filtered) ...[
                      _VatOrderCard(
                        order: order,
                        onCopyTax: () =>
                            _copyValue(order.invoiceInfo!.taxCode, 'Mã số thuế'),
                        onCopyEmail: () =>
                            _copyValue(order.invoiceInfo!.email, 'Email nhận HĐ'),
                        onMarkIssued: () => _openMarkIssuedDialog(order),
                        onRevertIssued: () => _openRevertIssuedDialog(order),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                ),
            ],
          );
        },
      ),
    );
  }

  void _openMarkIssuedDialog(Order order) {
    final inv = order.invoiceInfo!;
    final numCtrl = TextEditingController(
      text: inv.invoiceNumber.isNotEmpty
          ? inv.invoiceNumber
          : 'HD-${order.shortCode.replaceFirst('DHH', '')}',
    );
    final reasonCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        insetPadding: adminDialogInsetPadding(dialogCtx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: adminDialogTitle(
          Icons.verified_outlined,
          AppColors.ok,
          'Xác nhận đã xuất hoá đơn VAT',
        ),
        content: adminDialogBody(
          maxWidth: 460,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Đơn hàng ${order.shortCode} • ${formatPrice(order.total)}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(height: 4),
                Text(
                  '${inv.companyName} (MST: ${inv.taxCode})',
                  style: const TextStyle(fontSize: 13, color: Color(0xFF475569)),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: numCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Số / Ký hiệu hoá đơn điện tử *',
                    hintText: 'VD: 0000128 hoặc C26TDH-000128',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Vui lòng nhập số hoá đơn'
                      : null,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reasonCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Ghi chú kế toán (ghi Audit Log)',
                    hintText: 'VD: Đã gửi bản PDF qua email khách...',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Huỷ'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.ok,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final invoiceNum = numCtrl.text;
              final reason = reasonCtrl.text;
              Navigator.pop(dialogCtx);
              await runAdminActorAction<void>(
                ref: ref,
                context: context,
                successMessage:
                    'Đã xác nhận xuất HĐ VAT ${invoiceNum.trim()} cho đơn ${order.shortCode}.',
                action: (uid, email) =>
                    ref.read(adminRepositoryProvider).markVatInvoiceIssued(
                          orderId: order.id,
                          shortCode: order.shortCode,
                          invoiceNumber: invoiceNum,
                          companyName: inv.companyName,
                          taxCode: inv.taxCode,
                          adminUid: uid,
                          adminEmail: email,
                          reason: reason,
                        ),
              );
            },
            child: const Text('Xác nhận đã xuất'),
          ),
        ],
      ),
    ).whenComplete(() {
      numCtrl.dispose();
      reasonCtrl.dispose();
    });
  }

  void _openRevertIssuedDialog(Order order) {
    final reasonCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        insetPadding: adminDialogInsetPadding(dialogCtx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Thu hồi trạng thái hoá đơn VAT',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        content: adminDialogBody(
          maxWidth: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Đặt lại đơn ${order.shortCode} (HĐ số ${order.invoiceInfo?.invoiceNumber ?? ""}) về trạng thái "Chờ xuất hoá đơn"?',
                style: const TextStyle(fontSize: 13.5, color: AppColors.ink2),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: reasonCtrl,
                decoration: const InputDecoration(
                  labelText: 'Lý do thu hồi (ghi Audit Log)',
                  hintText: 'VD: Nhập nhầm số hoá đơn...',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Đóng'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD97706),
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              final reason = reasonCtrl.text;
              Navigator.pop(dialogCtx);
              await runAdminActorAction<void>(
                ref: ref,
                context: context,
                successMessage:
                    'Đã đặt lại trạng thái chờ xuất HĐ cho đơn ${order.shortCode}.',
                action: (uid, email) =>
                    ref.read(adminRepositoryProvider).revertVatInvoiceIssued(
                          orderId: order.id,
                          shortCode: order.shortCode,
                          reason: reason,
                          adminUid: uid,
                          adminEmail: email,
                        ),
              );
            },
            child: const Text('Đặt lại Chờ xuất'),
          ),
        ],
      ),
    ).whenComplete(reasonCtrl.dispose);
  }
}

class _VatOrderCard extends StatelessWidget {
  const _VatOrderCard({
    required this.order,
    required this.onCopyTax,
    required this.onCopyEmail,
    required this.onMarkIssued,
    required this.onRevertIssued,
  });

  final Order order;
  final VoidCallback onCopyTax;
  final VoidCallback onCopyEmail;
  final VoidCallback onMarkIssued;
  final VoidCallback onRevertIssued;

  Widget _copyPill(String text, VoidCallback onTap, TextStyle style) =>
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  text,
                  style: style,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.copy_rounded, size: 14, color: AppColors.brand600),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final inv = order.invoiceInfo!;
    final isCanceled = order.status == OrderStatus.canceled;
    final isIssued = inv.issued;

    final badgeColor = isCanceled
        ? const Color(0xFFDC2626)
        : (isIssued ? const Color(0xFF15803D) : const Color(0xFFB45309));
    final badgeBg = isCanceled
        ? const Color(0xFFFEE2E2)
        : (isIssued ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7));
    final badgeText = isCanceled
        ? 'Đơn đã huỷ (Không xuất)'
        : (isIssued
            ? 'Đã xuất HĐ • ${inv.invoiceNumber}'
            : 'Chờ xuất hoá đơn VAT');

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: adminCardDecoration(
        radius: 12,
        borderColor: isIssued
            ? const Color(0xFFBBF7D0)
            : (isCanceled ? const Color(0xFFFECACA) : const Color(0xFFFDE68A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  adminPillBadge(
                    order.shortCode,
                    fg: AppColors.brand600,
                    bg: const Color(0xFFEFF6FF),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    radius: 6,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  ),
                  Text(
                    order.createdAt != null ? formatDateTime(order.createdAt!) : '',
                    style: const TextStyle(fontSize: 12.5, color: AppColors.ink3),
                  ),
                  adminPillBadge(
                    '${order.status.label} • ${order.paymentStatus.label}',
                    fg: AppColors.ink1,
                    bg: AppColors.bg,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    radius: 6,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  ),
                ],
              ),
              adminPillBadge(
                badgeText,
                fg: badgeColor,
                bg: badgeBg,
                fontSize: 12,
                radius: 20,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              ),
            ],
          ),
          const Divider(height: 22),
          LayoutBuilder(
            builder: (_, constraints) {
              final isNarrow = constraints.maxWidth < 700;
              final infoBlock = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    inv.companyName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: AppColors.ink1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _copyPill(
                        'MST: ${inv.taxCode}',
                        onCopyTax,
                        const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                          color: AppColors.ink1,
                        ),
                      ),
                      _copyPill(
                        inv.email,
                        onCopyEmail,
                        const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 12.5,
                          color: AppColors.ink2,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Địa chỉ ĐKKD: ${inv.companyAddress}',
                    style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Người đặt: ${order.shipping.receiverName} (${order.shipping.phone}) • ${order.paymentMethod.label}',
                    style: const TextStyle(fontSize: 12, color: AppColors.ink3),
                  ),
                ],
              );

              final actionBlock = Column(
                crossAxisAlignment:
                    isNarrow ? CrossAxisAlignment.start : CrossAxisAlignment.end,
                children: [
                  Text(
                    formatPrice(order.total),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFB91C1C),
                    ),
                  ),
                  Text(
                    'Tiền hàng: ${formatPrice(order.subtotal)} + Ship: ${formatPrice(order.deliveryFee)}',
                    style: const TextStyle(fontSize: 11.5, color: AppColors.ink3),
                  ),
                  const SizedBox(height: 12),
                  if (!isCanceled && !isIssued)
                    ElevatedButton.icon(
                      onPressed: onMarkIssued,
                      icon: const Icon(Icons.check_circle_outline_rounded, size: 17),
                      label: const Text('Đánh dấu đã xuất HĐ'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.ok,
                        foregroundColor: Colors.white,
                      ),
                    )
                  else if (isIssued)
                    OutlinedButton.icon(
                      onPressed: onRevertIssued,
                      icon: const Icon(Icons.undo_rounded, size: 16),
                      label: const Text('Đặt lại Chờ xuất'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFB45309),
                      ),
                    ),
                ],
              );

              if (isNarrow) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    infoBlock,
                    const SizedBox(height: 14),
                    actionBlock,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: infoBlock),
                  const SizedBox(width: 20),
                  actionBlock,
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
