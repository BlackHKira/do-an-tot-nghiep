// lib/features/admin/admin_invoices_screen.dart
// Màn hình Quản lý Yêu cầu Xuất Hoá đơn GTGT (VAT) & Xuất báo cáo Kế toán (Stitch UC-22).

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
      'Thuế GTGT 10% ước tính (VNĐ)',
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
      final vatTax = (o.subtotal / 11).round();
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
        vatTax.toString(),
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
      backgroundColor: AppColors.emerald,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(sellerOrdersStreamProvider);

    return Scaffold(
      backgroundColor: AppColors.canvas,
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
              .fold<num>(0, (acc, o) => acc + o.subtotal);
          final vatTaxTotal = (validVatValue / 11).round();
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
              AdminPageHeader(
                breadcrumbs: const [
                  'HỆ THỐNG QUẢN TRỊ',
                  'PHÂN HỆ ADMIN (UC-22)',
                  'HOÁ ĐƠN VAT & KẾ TOÁN',
                ],
                title: 'Hoá đơn VAT & Kế toán',
                badge: pendingCount > 0
                    ? adminPillBadge(
                        '$pendingCount chờ phát hành',
                        fg: AppColors.onFlameSoft,
                        bg: AppColors.flameSoft,
                        borderColor: AppColors.flameBright.withValues(alpha: 0.35),
                        icon: Icons.pending_actions_rounded,
                      )
                    : null,
                subtitle:
                    'Theo dõi đơn hàng yêu cầu xuất hoá đơn đỏ GTGT, sao chép nhanh MST/Email/Địa chỉ ĐKKD, đối soát thuế 10% và xuất bảng kê CSV kế toán.',
                actions: [
                  ElevatedButton.icon(
                    onPressed:
                        filtered.isEmpty ? null : () => _exportVatCsv(filtered),
                    icon: const Icon(Icons.file_download_outlined, size: 18),
                    label: const Text(
                      'Xuất CSV Kế toán VAT',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    style: adminPrimaryButtonStyle(),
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
                      for (final (title, val, sub, icon, color, bg) in [
                        (
                          'TỔNG ĐƠN YÊU CẦU HĐ',
                          '${vatOrders.length}',
                          'Đơn hàng có yêu cầu VAT',
                          Icons.receipt_long_rounded,
                          AppColors.navyPrimary,
                          AppColors.surfaceLow,
                        ),
                        (
                          'CHỜ XUẤT',
                          '$pendingCount',
                          'Giá trị: ${formatPrice(pendingVatValue)}',
                          Icons.pending_actions_rounded,
                          AppColors.flameBright,
                          AppColors.flameSoft.withValues(alpha: 0.65),
                        ),
                        (
                          'ĐÃ PHÁT HÀNH',
                          '$issuedCount',
                          'Đã cấp số hoá đơn điện tử',
                          Icons.verified_rounded,
                          AppColors.emerald,
                          AppColors.emeraldBg,
                        ),
                        (
                          'THUẾ GTGT 10%',
                          formatPrice(vatTaxTotal),
                          'Tổng hàng: ${formatPrice(validVatValue)} • Trừ $canceledCount huỷ',
                          Icons.account_balance_wallet_rounded,
                          AppColors.tertiary,
                          AppColors.primaryFixed,
                        ),
                      ])
                        AppMetricCard(
                          title: title,
                          value: val,
                          subtitle: sub,
                          icon: icon,
                          color: color,
                          iconBgColor: bg,
                          width: w,
                          iconOnRight: true,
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
                  for (final (key, label, accent) in [
                    ('all', 'Tất cả (${vatOrders.length})', null),
                    ('pending_issue', 'Chờ xuất ($pendingCount)', AppColors.flameBright),
                    ('issued', 'Đã phát hành ($issuedCount)', AppColors.emerald),
                    ('canceled', 'Đơn đã huỷ ($canceledCount)', AppColors.crimson),
                  ])
                    AppFilterChip(
                      label: label,
                      isSelected: _statusFilter == key,
                      selectedColor: accent,
                      onTap: () => setState(() => _statusFilter = key),
                    ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLow,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _paymentFilter,
                        isDense: true,
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        items: const [
                          DropdownMenuItem(
                            value: 'all',
                            child: Text('Mọi TT tiền', style: TextStyle(fontSize: 12.5)),
                          ),
                          DropdownMenuItem(
                            value: 'paid',
                            child: Text('Đã thu tiền', style: TextStyle(fontSize: 12.5)),
                          ),
                          DropdownMenuItem(
                            value: 'unpaid',
                            child: Text('Chưa thu tiền', style: TextStyle(fontSize: 12.5)),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _paymentFilter = v);
                        },
                      ),
                    ),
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
                        onCopyAddress: () => _copyValue(
                          order.invoiceInfo!.companyAddress,
                          'Địa chỉ ĐKKD',
                        ),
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
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        insetPadding: adminDialogInsetPadding(dialogCtx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: adminDialogTitle(
          Icons.verified_outlined,
          AppColors.emerald,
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
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${inv.companyName} (MST: ${inv.taxCode})',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: numCtrl,
                  decoration: adminInputDecoration(
                    label: 'Số / Ký hiệu hoá đơn điện tử *',
                    hint: 'VD: 0000128 hoặc C26TDH-000128',
                    isDense: true,
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Vui lòng nhập số hoá đơn'
                      : null,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reasonCtrl,
                  decoration: adminInputDecoration(
                    label: 'Ghi chú kế toán (ghi Audit Log)',
                    hint: 'VD: Đã gửi bản PDF qua email khách...',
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
            style: adminPrimaryButtonStyle(backgroundColor: AppColors.emerald),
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
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        insetPadding: adminDialogInsetPadding(dialogCtx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: adminDialogTitle(
          Icons.undo_rounded,
          AppColors.amberWarn,
          'Thu hồi trạng thái hoá đơn VAT',
        ),
        content: adminDialogBody(
          maxWidth: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Đặt lại đơn ${order.shortCode} (HĐ số ${order.invoiceInfo?.invoiceNumber ?? ""}) về trạng thái "Chờ xuất hoá đơn"?',
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: reasonCtrl,
                decoration: adminInputDecoration(
                  label: 'Lý do thu hồi (ghi Audit Log)',
                  hint: 'VD: Nhập nhầm số hoá đơn...',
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
            style: adminPrimaryButtonStyle(backgroundColor: AppColors.amberWarn),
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
    required this.onCopyAddress,
    required this.onMarkIssued,
    required this.onRevertIssued,
  });

  final Order order;
  final VoidCallback onCopyTax;
  final VoidCallback onCopyEmail;
  final VoidCallback onCopyAddress;
  final VoidCallback onMarkIssued;
  final VoidCallback onRevertIssued;

  Widget _copyPill(
    String text,
    VoidCallback onTap,
    TextStyle style, {
    IconData? leadingIcon,
  }) =>
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.surfaceLow,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leadingIcon != null) ...[
                Icon(leadingIcon, size: 13, color: AppColors.navyPrimary),
                const SizedBox(width: 5),
              ],
              Flexible(
                child: Text(
                  text,
                  style: style,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.copy_rounded,
                size: 13,
                color: AppColors.navyPrimary,
              ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final inv = order.invoiceInfo!;
    final isCanceled = order.status == OrderStatus.canceled;
    final isIssued = inv.issued;

    final leftAccentColor = isCanceled
        ? AppColors.crimson
        : (isIssued ? AppColors.emerald : AppColors.flameBright);
    final badgeColor = isCanceled
        ? AppColors.crimson
        : (isIssued ? AppColors.emerald : AppColors.onFlameSoft);
    final badgeBg = isCanceled
        ? AppColors.crimsonBg
        : (isIssued ? AppColors.emeraldBg : AppColors.flameSoft);
    final badgeText = isCanceled
        ? 'Đơn đã huỷ (Không xuất)'
        : (isIssued
            ? 'Đã xuất HĐ • ${inv.invoiceNumber}'
            : 'Chờ xuất hoá đơn VAT');

    final vatTax = (order.subtotal / 11).round();
    final preTaxSubtotal = order.subtotal - vatTax;

    return AdminLeftAccentCard(
      accentColor: leftAccentColor,
      accentWidth: 3,
      borderColor: isIssued
          ? AppColors.emerald.withValues(alpha: 0.25)
          : (isCanceled
              ? AppColors.crimsonBg
              : AppColors.flameBright.withValues(alpha: 0.35)),
      padding: const EdgeInsets.all(18),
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
                    fg: AppColors.navyPrimary,
                    bg: AppColors.surfaceLow,
                    borderColor: AppColors.primaryFixed,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    radius: 8,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                  ),
                  if (order.createdAt != null)
                    Text(
                      formatDateTime(order.createdAt!),
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.outline,
                      ),
                    ),
                  adminPillBadge(
                    '${order.status.label} • ${order.paymentStatus.label}',
                    fg: AppColors.onSurface,
                    bg: AppColors.canvas,
                    borderColor: AppColors.line,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    radius: 999,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                  ),
                ],
              ),
              adminPillBadge(
                badgeText,
                fg: badgeColor,
                bg: badgeBg,
                borderColor: Colors.transparent,
                fontSize: 12,
                radius: 999,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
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
                      fontSize: 15.5,
                      color: AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _copyPill(
                        'MST: ${inv.taxCode}',
                        onCopyTax,
                        const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                          color: AppColors.onSurface,
                        ),
                        leadingIcon: Icons.badge_outlined,
                      ),
                      _copyPill(
                        inv.email,
                        onCopyEmail,
                        const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 12.5,
                          color: AppColors.onSurfaceVariant,
                        ),
                        leadingIcon: Icons.email_outlined,
                      ),
                      if (inv.companyAddress.isNotEmpty)
                        _copyPill(
                          inv.companyAddress,
                          onCopyAddress,
                          const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                            color: AppColors.onSurfaceVariant,
                          ),
                          leadingIcon: Icons.location_on_outlined,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Người đặt: ${order.shipping.receiverName} (${order.shipping.phone}) • ${order.paymentMethod.label}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.outline,
                    ),
                  ),
                ],
              );

              final taxSplitBox = Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceLow,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(
                  crossAxisAlignment: isNarrow
                      ? CrossAxisAlignment.start
                      : CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatPrice(order.total),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.flame,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Trước thuế: ${formatPrice(preTaxSubtotal)} • VAT 10%: ${formatPrice(vatTax)}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      'Phí vận chuyển: ${formatPrice(order.deliveryFee)}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.outline,
                      ),
                    ),
                  ],
                ),
              );

              final actionBlock = Column(
                crossAxisAlignment:
                    isNarrow ? CrossAxisAlignment.start : CrossAxisAlignment.end,
                children: [
                  taxSplitBox,
                  const SizedBox(height: 10),
                  if (!isCanceled && !isIssued)
                    ElevatedButton.icon(
                      onPressed: onMarkIssued,
                      icon: const Icon(
                        Icons.check_circle_outline_rounded,
                        size: 17,
                      ),
                      label: const Text(
                        'Đánh dấu đã xuất HĐ',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      style: adminPrimaryButtonStyle(
                        backgroundColor: AppColors.emerald,
                      ),
                    )
                  else if (isIssued)
                    OutlinedButton.icon(
                      onPressed: onRevertIssued,
                      icon: const Icon(Icons.undo_rounded, size: 16),
                      label: const Text(
                        'Đặt lại Chờ xuất',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      style: adminOutlinedButtonStyle(
                        foregroundColor: AppColors.amberWarn,
                        borderColor: const Color(0xFFFDE68A),
                        backgroundColor: AppColors.amberBg,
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
