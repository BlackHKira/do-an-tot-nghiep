// lib/features/admin/admin_invoices_screen.dart
// Màn hình Quản lý Yêu cầu Xuất Hoá đơn GTGT (VAT) & Xuất báo cáo Kế toán cho Admin:
// - Lọc danh sách đơn hàng khách đã tích chọn "Yêu cầu xuất hoá đơn VAT" tại Checkout
// - Theo dõi trạng thái: Chờ xuất hoá đơn / Đã xuất hoá đơn (kèm số HĐ điện tử) / Đã huỷ
// - Copy nhanh Mã số thuế (MST) & Email kế toán nhận hoá đơn
// - Đánh dấu "Đã xuất hoá đơn VAT" (nhập số HĐ) hoặc thu hồi — mọi thao tác ghi audit_logs
// - Xuất bảng kê hoá đơn VAT ra file Excel CSV chuẩn UTF-8 BOM.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/csv_exporter.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/order.dart';
import '../../repositories/admin_repository.dart';
import '../seller/seller_providers.dart';

class AdminInvoicesScreen extends ConsumerStatefulWidget {
  const AdminInvoicesScreen({super.key});

  @override
  ConsumerState<AdminInvoicesScreen> createState() =>
      _AdminInvoicesScreenState();
}

class _AdminInvoicesScreenState extends ConsumerState<AdminInvoicesScreen> {
  String _searchQuery = '';
  String _statusFilter = 'all'; // all, pending_issue, issued, canceled
  String _paymentFilter = 'all'; // all, paid, unpaid

  Future<(String uid, String email)> _currentAdmin() {
    return AdminRepository.readAdminActorFromRef(ref);
  }

  void _copyValue(String value, String label) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Đã sao chép $label: $value'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _exportVatCsv(List<Order> orders) async {
    final headers = [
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          downloaded
              ? 'Đã xuất file CSV ${orders.length} yêu cầu hoá đơn VAT.'
              : 'Đã sao chép bảng kê hoá đơn VAT vào bộ nhớ tạm.',
        ),
        backgroundColor: const Color(0xFF10B981),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(sellerOrdersStreamProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: ordersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, color: AppColors.errDark, size: 48),
              const SizedBox(height: 12),
              Text(
                'Không tải được dữ liệu đơn hàng: $err',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () => ref.invalidate(sellerOrdersStreamProvider),
                child: const Text('Thử lại'),
              ),
            ],
          ),
        ),
        data: (allOrders) {
          final vatOrders = allOrders
              .where((o) => o.invoiceInfo?.required == true)
              .toList();

          final pendingCount = vatOrders
              .where((o) =>
                  !(o.invoiceInfo?.issued ?? false) &&
                  o.status != OrderStatus.canceled)
              .length;
          final issuedCount = vatOrders
              .where((o) => o.invoiceInfo?.issued ?? false)
              .length;
          final canceledCount = vatOrders
              .where((o) => o.status == OrderStatus.canceled)
              .length;

          final validVatValue = vatOrders
              .where((o) => o.status != OrderStatus.canceled)
              .fold<num>(0, (acc, o) => acc + o.total);
          final pendingVatValue = vatOrders
              .where((o) =>
                  !(o.invoiceInfo?.issued ?? false) &&
                  o.status != OrderStatus.canceled)
              .fold<num>(0, (acc, o) => acc + o.total);

          final q = _searchQuery.trim().toLowerCase();
          final normQ = normalizeSearch(_searchQuery);

          final filtered = vatOrders.where((o) {
            final inv = o.invoiceInfo!;
            if (_statusFilter == 'pending_issue') {
              if (inv.issued || o.status == OrderStatus.canceled) return false;
            } else if (_statusFilter == 'issued') {
              if (!inv.issued) return false;
            } else if (_statusFilter == 'canceled') {
              if (o.status != OrderStatus.canceled) return false;
            }

            if (_paymentFilter == 'paid' &&
                o.paymentStatus != PaymentStatus.paid) {
              return false;
            }
            if (_paymentFilter == 'unpaid' &&
                o.paymentStatus != PaymentStatus.unpaid) {
              return false;
            }

            if (q.isNotEmpty) {
              final matches = o.shortCode.toLowerCase().contains(q) ||
                  inv.taxCode.toLowerCase().contains(q) ||
                  inv.email.toLowerCase().contains(q) ||
                  inv.invoiceNumber.toLowerCase().contains(q) ||
                  inv.companyName.toLowerCase().contains(q) ||
                  (normQ.isNotEmpty &&
                      normalizeSearch(inv.companyName).contains(normQ)) ||
                  o.shipping.receiverName.toLowerCase().contains(q) ||
                  o.shipping.phone.toLowerCase().contains(q);
              if (!matches) return false;
            }
            return true;
          }).toList();

          final isMobile = MediaQuery.sizeOf(context).width < 600;

          return ListView(
            padding: EdgeInsets.all(isMobile ? 14 : 24),
            children: [
              // Header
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
                          color: const Color(0xFF0F172A),
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Theo dõi đơn hàng yêu cầu xuất hoá đơn đỏ GTGT, kiểm tra MST và xuất bảng kê CSV kế toán.',
                        style: TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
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
                      backgroundColor: const Color(0xFF0F172A),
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

              // Metric cards
              LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth > 760;
                  final w = isWide
                      ? (constraints.maxWidth - 36) / 4
                      : (constraints.maxWidth - 12) / 2;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _VatMetricCard(
                        title: 'YÊU CẦU XUẤT VAT',
                        value: '${vatOrders.length}',
                        subtitle: 'Tổng số đơn có tick VAT',
                        icon: Icons.receipt_long_rounded,
                        color: const Color(0xFF3B82F6),
                        width: w,
                      ),
                      _VatMetricCard(
                        title: 'CHỜ XUẤT HOÁ ĐƠN',
                        value: '$pendingCount',
                        subtitle: 'Giá trị: ${formatPrice(pendingVatValue)}',
                        icon: Icons.pending_actions_rounded,
                        color: const Color(0xFFD97706),
                        width: w,
                      ),
                      _VatMetricCard(
                        title: 'ĐÃ XUẤT HOÁ ĐƠN',
                        value: '$issuedCount',
                        subtitle: 'Đã cấp số hoá đơn điện tử',
                        icon: Icons.verified_rounded,
                        color: const Color(0xFF10B981),
                        width: w,
                      ),
                      _VatMetricCard(
                        title: 'TỔNG GIÁ TRỊ HỢP LỆ',
                        value: formatPrice(validVatValue),
                        subtitle: 'Không tính $canceledCount đơn huỷ',
                        icon: Icons.account_balance_wallet_rounded,
                        color: const Color(0xFF8B5CF6),
                        width: w,
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 20),

              // Filter bar
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            decoration: InputDecoration(
                              hintText:
                                  'Tìm theo mã đơn, tên công ty, mã số thuế, số hoá đơn hoặc email...',
                              hintStyle: const TextStyle(
                                color: Color(0xFF94A3B8),
                                fontSize: 13.5,
                              ),
                              prefixIcon: const Icon(
                                Icons.search_rounded,
                                color: Color(0xFF64748B),
                              ),
                              filled: true,
                              fillColor: const Color(0xFFF8FAFC),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide:
                                    const BorderSide(color: Color(0xFFE2E8F0)),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide:
                                    const BorderSide(color: Color(0xFFE2E8F0)),
                              ),
                            ),
                            onChanged: (v) => setState(() => _searchQuery = v),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _VatChip(
                          label: 'Tất cả (${vatOrders.length})',
                          isSelected: _statusFilter == 'all',
                          onTap: () => setState(() => _statusFilter = 'all'),
                        ),
                        _VatChip(
                          label: 'Chờ xuất HĐ ($pendingCount)',
                          isSelected: _statusFilter == 'pending_issue',
                          onTap: () =>
                              setState(() => _statusFilter = 'pending_issue'),
                        ),
                        _VatChip(
                          label: 'Đã xuất HĐ ($issuedCount)',
                          isSelected: _statusFilter == 'issued',
                          onTap: () => setState(() => _statusFilter = 'issued'),
                        ),
                        _VatChip(
                          label: 'Đơn đã huỷ ($canceledCount)',
                          isSelected: _statusFilter == 'canceled',
                          onTap: () =>
                              setState(() => _statusFilter = 'canceled'),
                        ),
                        const SizedBox(width: 8),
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
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // List / Table
              if (filtered.isEmpty)
                Container(
                  padding: const EdgeInsets.all(48),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.receipt_long_outlined,
                        size: 48,
                        color: Color(0xFF94A3B8),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        vatOrders.isEmpty
                            ? 'Chưa có đơn hàng nào yêu cầu xuất hoá đơn VAT.'
                            : 'Không tìm thấy hoá đơn VAT phù hợp bộ lọc.',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF475569),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Khi khách hàng tích chọn "Yêu cầu xuất hoá đơn điện tử (VAT)" ở bước Đặt hàng, yêu cầu sẽ tự động xuất hiện tại đây.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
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

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.verified_outlined, color: Color(0xFF10B981)),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Xác nhận đã xuất hoá đơn VAT',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 460,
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
              backgroundColor: const Color(0xFF10B981),
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(dialogCtx);
              try {
                final (uid, email) = await _currentAdmin();
                await ref.read(adminRepositoryProvider).markVatInvoiceIssued(
                      orderId: order.id,
                      shortCode: order.shortCode,
                      invoiceNumber: numCtrl.text,
                      companyName: inv.companyName,
                      taxCode: inv.taxCode,
                      adminUid: uid,
                      adminEmail: email,
                      reason: reasonCtrl.text,
                    );
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Đã xác nhận xuất HĐ VAT ${numCtrl.text.trim()} cho đơn ${order.shortCode}.',
                      ),
                      backgroundColor: const Color(0xFF10B981),
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red),
                  );
                }
              }
            },
            child: const Text('Xác nhận đã xuất'),
          ),
        ],
      ),
    );
  }

  void _openRevertIssuedDialog(Order order) {
    final reasonCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Thu hồi trạng thái hoá đơn VAT',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Đặt lại đơn ${order.shortCode} (HĐ số ${order.invoiceInfo?.invoiceNumber ?? ""}) về trạng thái "Chờ xuất hoá đơn"?',
                style: const TextStyle(fontSize: 13.5, color: Color(0xFF334155)),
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
              Navigator.pop(dialogCtx);
              try {
                final (uid, email) = await _currentAdmin();
                await ref.read(adminRepositoryProvider).revertVatInvoiceIssued(
                      orderId: order.id,
                      shortCode: order.shortCode,
                      reason: reasonCtrl.text,
                      adminUid: uid,
                      adminEmail: email,
                    );
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Đã đặt lại trạng thái chờ xuất HĐ cho đơn ${order.shortCode}.',
                      ),
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red),
                  );
                }
              }
            },
            child: const Text('Đặt lại Chờ xuất'),
          ),
        ],
      ),
    );
  }
}

class _VatMetricCard extends StatelessWidget {
  const _VatMetricCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.width,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF64748B),
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: color,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VatChip extends StatelessWidget {
  const _VatChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : const Color(0xFF475569),
          ),
        ),
      ),
    );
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
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isIssued
              ? const Color(0xFFBBF7D0)
              : (isCanceled ? const Color(0xFFFECACA) : const Color(0xFFFDE68A)),
        ),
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
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      order.shortCode,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: AppColors.brand600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    order.createdAt != null
                        ? formatDateTime(order.createdAt!)
                        : '',
                    style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${order.status.label} • ${order.paymentStatus.label}',
                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: badgeColor,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 22),
          LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 700;
              final infoBlock = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    inv.companyName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      InkWell(
                        onTap: onCopyTax,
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
                              Text(
                                'MST: ${inv.taxCode}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(Icons.copy_rounded, size: 14, color: AppColors.brand600),
                            ],
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: onCopyEmail,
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
                              Text(
                                inv.email,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12.5,
                                  color: Color(0xFF334155),
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(Icons.copy_rounded, size: 14, color: AppColors.brand600),
                            ],
                          ),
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
                    style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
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
                    style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 12),
                  if (!isCanceled && !isIssued)
                    ElevatedButton.icon(
                      onPressed: onMarkIssued,
                      icon: const Icon(Icons.check_circle_outline_rounded, size: 17),
                      label: const Text('Đánh dấu đã xuất HĐ'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF10B981),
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

