// lib/features/admin/admin_break_glass_screen.dart
// Màn hình Can thiệp Ngoại lệ Vận hành (Break-Glass Override) theo Stitch Screen 18 UC-24.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase_providers.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/audit_log_entry.dart';
import '../../models/order.dart';
import '../../models/product.dart';
import '../../repositories/admin_repository.dart';
import 'widgets/admin_ui_helpers.dart';

final breakGlassProductsProvider = StreamProvider.autoDispose<List<Product>>((ref) {
  return ref
      .watch(firestoreProvider)
      .collection('products')
      .where('is_available', isEqualTo: true)
      .snapshots()
      .map((s) => s.docs.map((d) => Product.fromFirestore(d.id, d.data())).toList());
});

final breakGlassInventoryProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final db = ref.watch(firestoreProvider);
  final prodsSnap = await db
      .collection('products')
      .where('is_available', isEqualTo: true)
      .get();
  final invSnap = await db.collection('inventory').get();
  final invMap = {
    for (final d in invSnap.docs)
      d.id: (d.data()['stock_available'] as num?)?.toInt() ?? 0,
  };
  return prodsSnap.docs.map((d) {
    final p = Product.fromFirestore(d.id, d.data());
    return {'product': p, 'stock': invMap[d.id] ?? 0};
  }).toList();
});

final breakGlassOrdersProvider = StreamProvider.autoDispose<List<Order>>((ref) {
  return ref
      .watch(firestoreProvider)
      .collection('orders')
      .orderBy('created_at', descending: true)
      .limit(40)
      .snapshots()
      .map((s) => s.docs.map((d) => Order.fromFirestore(d.id, d.data())).toList());
});

final breakGlassAuditLogsProvider =
    StreamProvider.autoDispose<List<AuditLogEntry>>((ref) {
  try {
    return ref
        .watch(adminRepositoryProvider)
        .auditLogsStream(limit: 20)
        .map((logs) => logs.where((l) => l.action.startsWith('break_glass.')).toList());
  } catch (_) {
    return Stream.value(const <AuditLogEntry>[]);
  }
});

class AdminBreakGlassScreen extends ConsumerStatefulWidget {
  const AdminBreakGlassScreen({super.key});

  @override
  ConsumerState<AdminBreakGlassScreen> createState() =>
      _AdminBreakGlassScreenState();
}

class _AdminBreakGlassScreenState extends ConsumerState<AdminBreakGlassScreen> {
  int _selectedTab = 0; // 0: Giá SP, 1: Tồn kho, 2: Đơn hàng

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 600;
    final tabs = [
      (
        title: isMobile ? '1. Giá SP' : '1. Cưỡng chế Giá Sản phẩm',
        icon: Icons.sell_rounded,
      ),
      (
        title: isMobile ? '2. Tồn kho' : '2. Cưỡng chế Tồn kho',
        icon: Icons.warehouse_rounded,
      ),
      (
        title: isMobile ? '3. Đơn hàng' : '3. Can thiệp Trạng thái Đơn',
        icon: Icons.receipt_long_rounded,
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: ListView(
        padding: EdgeInsets.all(isMobile ? 14 : 24),
        children: [
          _buildDefconBanner(isMobile),
          const SizedBox(height: 16),
          AdminPageHeader(
            breadcrumbs: const [
              'HỆ THỐNG QUẢN TRỊ',
              'PHÂN HỆ ADMIN (UC-24)',
              'BREAK-GLASS OVERRIDE',
            ],
            title: 'Can thiệp Ngoại lệ (Break-Glass Override)',
            badge: const _SecurityBadge(),
            leadingIcon: Icons.gavel_rounded,
            leadingIconColor: AppColors.crimson,
            leadingIconBg: AppColors.crimsonBg,
            subtitle:
                'Can thiệp khẩn cấp vào dữ liệu vận hành khi có sự cố. Bắt buộc nhập lý do; mọi thao tác đều được lưu vĩnh viễn vào nhật ký Audit Log.',
          ),
          const SizedBox(height: 16),
          _buildSecurityCallout(),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              children: [
                for (var i = 0; i < tabs.length; i++)
                  AppTabButton(
                    title: tabs[i].title,
                    icon: tabs[i].icon,
                    isSelected: _selectedTab == i,
                    activeIconColor: AppColors.crimson,
                    onTap: () => setState(() => _selectedTab = i),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (_selectedTab == 0)
            _buildPriceTab()
          else if (_selectedTab == 1)
            _buildInventoryTab()
          else
            _buildOrderTab(),
          const SizedBox(height: 24),
          const _BreakGlassAuditTrailSection(),
        ],
      ),
    );
  }

  Widget _buildDefconBanner(bool isMobile) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 12 : 16,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: AppColors.crimsonBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.crimson.withValues(alpha: 0.35)),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.crimson,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'DEFCON-1',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Flexible(
                child: Text(
                  'CHẾ ĐỘ CAN THIỆP ĐẶC QUYỀN ROOT — MỌI THAY ĐỔI ĐỀU BẤT BIẾN',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.crimson,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ],
          ),
          adminPillBadge(
            'ISO-27001 • Firestore Rules v2.4',
            fg: AppColors.onCrimsonBg,
            bg: Colors.white.withValues(alpha: 0.75),
            borderColor: AppColors.crimson.withValues(alpha: 0.25),
            icon: Icons.verified_user_outlined,
            fontSize: 11,
          ),
        ],
      ),
    );
  }

  Widget _buildSecurityCallout() {
    return AdminLeftAccentCard(
      accentColor: AppColors.crimson,
      accentWidth: 4,
      backgroundColor: AppColors.card,
      borderColor: AppColors.crimsonBg,
      padding: const EdgeInsets.all(16),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.warning_amber_rounded,
            color: AppColors.crimson,
            size: 24,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'LƯU Ý BẢO MẬT & ĐỐI SOÁT',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: AppColors.crimson,
                    letterSpacing: 0.5,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Cơ chế Break-Glass chỉ sử dụng khi phát sinh sự cố vận hành bất khả kháng (nhập sai giá hệ thống, kho thực tế lệch lớn, đơn tranh chấp). '
                  'Security Rules nghiêm cấm mọi hành vi xoá hoặc sửa nhật ký Audit Log — thông tin can thiệp sẽ được lưu trữ vĩnh viễn kèm UID, email và lý do.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceTab() {
    return _BreakGlassSplitPane<Product>(
      key: const ValueKey('bg-price'),
      asyncItems: ref.watch(breakGlassProductsProvider),
      errorPrefix: 'Lỗi tải sản phẩm',
      leftTitle: '1. Chọn sản phẩm cần sửa giá',
      searchHint: 'Tìm theo tên hoặc SKU...',
      emptySelectionHint:
          '← Hãy chọn 1 sản phẩm ở danh sách bên trái để can thiệp giá.',
      rightTitle: '2. Thông tin can thiệp giá',
      reasonLabel: 'Lý do can thiệp Break-Glass (Bắt buộc) *',
      reasonHint: 'VD: Khắc phục lỗi niêm yết sai giá ngày mở bán...',
      buttonColor: AppColors.crimson,
      buttonIcon: Icons.flash_on_rounded,
      buttonLabel: 'CƯỠNG CHẾ CẬP NHẬT GIÁ',
      clearSelectionOnSuccess: false,
      itemId: (p) => p.id,
      matchesSearch: (p, q) =>
          p.name.toLowerCase().contains(q) || p.sku.toLowerCase().contains(q),
      itemTitle: (p) => p.name,
      itemSubtitle: (p) => '${p.sku} · ${formatPrice(p.price)}',
      initialValueText: (p) => formatThousands(p.price),
      buildSelectionSummary: (p, currentText) {
        final parsed = num.tryParse(currentText.trim().replaceAll('.', ''));
        return [
          Text(
            'Sản phẩm: ${p.name}',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 10),
          _ComparisonPair(
            beforeLabel: 'GIÁ HIỆN TẠI',
            beforeValue: formatPrice(p.price),
            afterLabel: 'GIÁ SAU CAN THIỆP',
            afterValue: parsed != null ? formatPrice(parsed) : '---',
            afterColor: AppColors.crimson,
          ),
        ];
      },
      buildInputField: (valueCtrl, _) => TextField(
        controller: valueCtrl,
        keyboardType: TextInputType.number,
        inputFormatters: const [
          ThousandsSeparatorInputFormatter(allowNegative: false),
        ],
        decoration: adminInputDecoration(
          label: 'Giá mới (VNĐ) *',
          hint: 'VD: 25.000.000',
          suffixText: '₫',
        ),
      ),
      validateValue: (valueText) {
        final newPrice = num.tryParse(valueText.trim().replaceAll('.', ''));
        return (newPrice == null || newPrice < 0)
            ? 'Vui lòng nhập giá tiền hợp lệ!'
            : null;
      },
      onExecute: (p, valueText, reason) async {
        final newPrice = num.parse(valueText.trim().replaceAll('.', ''));
        final (uid, email) = await AdminRepository.readAdminActorFromRef(ref);
        await ref.read(adminRepositoryProvider).overrideProductPrice(
              productId: p.id,
              productName: p.name,
              oldPrice: p.price,
              newPrice: newPrice,
              reason: reason,
              adminUid: uid,
              adminEmail: email,
            );
        return 'Đã can thiệp sửa giá thành công cho ${p.name} -> ${formatPrice(newPrice)}.';
      },
    );
  }

  Widget _buildInventoryTab() {
    return _BreakGlassSplitPane<Map<String, dynamic>>(
      key: const ValueKey('bg-inventory'),
      asyncItems: ref.watch(breakGlassInventoryProvider),
      errorPrefix: 'Lỗi tải tồn kho',
      leftTitle: '1. Chọn sản phẩm cần điều chỉnh kho',
      searchHint: 'Tìm theo tên hoặc SKU...',
      emptySelectionHint:
          '← Hãy chọn 1 sản phẩm để điều chỉnh tồn kho khẩn cấp.',
      rightTitle: '2. Can thiệp số lượng kho',
      reasonLabel: 'Lý do can thiệp kho Break-Glass (Bắt buộc) *',
      reasonHint: 'VD: Kiểm kê định kỳ phát hiện lệch số lượng với kho thực tế...',
      buttonColor: AppColors.crimson,
      buttonIcon: Icons.warehouse_rounded,
      buttonLabel: 'CƯỠNG CHẾ CẬP NHẬT KHO',
      clearSelectionOnSuccess: true,
      itemId: (item) => (item['product'] as Product).id,
      matchesSearch: (item, q) {
        final p = item['product'] as Product;
        return p.name.toLowerCase().contains(q) || p.sku.toLowerCase().contains(q);
      },
      itemTitle: (item) => (item['product'] as Product).name,
      itemSubtitle: (item) {
        final p = item['product'] as Product;
        return '${p.sku} · Tồn thực tế: ${item['stock']} cái';
      },
      initialValueText: (item) {
        final stock = item['stock'] as int;
        return (stock < 0 ? 0 : stock).toString();
      },
      buildSelectionSummary: (item, currentText) {
        final p = item['product'] as Product;
        final parsed = int.tryParse(currentText.trim());
        return [
          Text(
            'Sản phẩm: ${p.name}',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 10),
          _ComparisonPair(
            beforeLabel: 'TỒN KHO HIỆN THỜI',
            beforeValue: '${item['stock']} cái',
            afterLabel: 'TỒN SAU CAN THIỆP',
            afterValue: parsed != null ? '$parsed cái' : '---',
            afterColor: AppColors.crimson,
          ),
        ];
      },
      buildInputField: (valueCtrl, _) => TextField(
        controller: valueCtrl,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: adminInputDecoration(
          label: 'Số lượng tồn mới (cái) *',
          hint: 'VD: 50',
        ),
      ),
      validateValue: (valueText) {
        final newStock = int.tryParse(valueText.trim());
        return (newStock == null || newStock < 0)
            ? 'Vui lòng nhập số tồn kho hợp lệ!'
            : null;
      },
      onExecute: (item, valueText, reason) async {
        final p = item['product'] as Product;
        final oldStock = item['stock'] as int;
        final newStock = int.parse(valueText.trim());
        final (uid, email) = await AdminRepository.readAdminActorFromRef(ref);
        await ref.read(adminRepositoryProvider).overrideInventoryStock(
              productId: p.id,
              productName: p.name,
              oldStock: oldStock,
              newStock: newStock,
              reason: reason,
              adminUid: uid,
              adminEmail: email,
            );
        ref.invalidate(breakGlassInventoryProvider);
        return 'Đã cưỡng chế cập nhật kho cho ${p.name}: $oldStock -> $newStock cái.';
      },
    );
  }

  Widget _buildOrderTab() {
    return _BreakGlassSplitPane<Order>(
      key: const ValueKey('bg-order'),
      asyncItems: ref.watch(breakGlassOrdersProvider),
      errorPrefix: 'Lỗi tải đơn hàng',
      leftTitle: '1. Chọn đơn hàng cần can thiệp',
      searchHint: 'Tìm theo mã đơn, khách hàng...',
      emptySelectionHint: '← Hãy chọn 1 đơn hàng để can thiệp trạng thái.',
      rightTitle: '2. Can thiệp trạng thái đơn',
      reasonLabel: 'Lý do can thiệp đơn Break-Glass (Bắt buộc) *',
      reasonHint: 'VD: Giải quyết khiếu nại khách hàng, đơn huỷ cưỡng chế...',
      buttonColor: AppColors.crimson,
      buttonIcon: Icons.assignment_late_rounded,
      buttonLabel: 'CƯỠNG CHẾ ĐỔI TRẠNG THÁI',
      clearSelectionOnSuccess: true,
      itemId: (o) => o.id,
      matchesSearch: (o, q) =>
          o.id.toLowerCase().contains(q) ||
          o.shortCode.toLowerCase().contains(q) ||
          o.shipping.receiverName.toLowerCase().contains(q),
      itemTitle: (o) => 'Đơn ${o.shortCode} · ${formatPrice(o.total)}',
      itemSubtitle: (o) =>
          '${o.shipping.receiverName} · Trạng thái: ${o.status.name}',
      initialValueText: (_) => OrderStatus.canceled.name,
      buildSelectionSummary: (o, currentText) => [
        Text(
          'Mã đơn: ${o.shortCode} • ${o.shipping.receiverName} (${o.shipping.phone})',
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 13.5,
            color: AppColors.onSurface,
          ),
        ),
        const SizedBox(height: 10),
        _ComparisonPair(
          beforeLabel: 'TRẠNG THÁI HIỆN TẠI',
          beforeValue: o.status.name.toUpperCase(),
          afterLabel: 'CHUYỂN SANG',
          afterValue: currentText.trim().toUpperCase(),
          afterColor: AppColors.crimson,
        ),
      ],
      buildInputField: (valueCtrl, onValueChanged) {
        final current = OrderStatus.values.firstWhere(
          (s) => s.name == valueCtrl.text,
          orElse: () => OrderStatus.canceled,
        );
        return DropdownButtonFormField<OrderStatus>(
          value: current,
          decoration: adminInputDecoration(
            label: 'Chuyển sang trạng thái *',
          ),
          items: [
            for (final s in OrderStatus.values)
              DropdownMenuItem(value: s, child: Text(s.name.toUpperCase())),
          ],
          onChanged: (val) {
            if (val != null) onValueChanged(val.name);
          },
        );
      },
      onExecute: (o, valueText, reason) async {
        final (uid, email) = await AdminRepository.readAdminActorFromRef(ref);
        await ref.read(adminRepositoryProvider).overrideOrderStatus(
              orderId: o.id,
              shortCode: o.shortCode,
              oldStatus: o.status.name,
              newStatus: valueText,
              reason: reason,
              adminUid: uid,
              adminEmail: email,
            );
        return 'Đã can thiệp trạng thái đơn ${o.shortCode} -> $valueText.';
      },
    );
  }
}

class _ComparisonPair extends StatelessWidget {
  const _ComparisonPair({
    required this.beforeLabel,
    required this.beforeValue,
    required this.afterLabel,
    required this.afterValue,
    required this.afterColor,
  });

  final String beforeLabel;
  final String beforeValue;
  final String afterLabel;
  final String afterValue;
  final Color afterColor;

  @override
  Widget build(BuildContext context) {
    Widget card(String label, String val, Color fg, Color bg, Color border) {
      return Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: AppColors.outline,
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              val,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
          ],
        ),
      );
    }

    return Row(
      children: [
        Expanded(
          child: card(
            beforeLabel,
            beforeValue,
            AppColors.onSurface,
            AppColors.surfaceLow,
            AppColors.line,
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 6),
          child: Icon(
            Icons.arrow_forward_rounded,
            size: 16,
            color: AppColors.outline,
          ),
        ),
        Expanded(
          child: card(
            afterLabel,
            afterValue,
            afterColor,
            AppColors.crimsonBg.withValues(alpha: 0.45),
            AppColors.crimson.withValues(alpha: 0.3),
          ),
        ),
      ],
    );
  }
}

class _SecurityBadge extends StatelessWidget {
  const _SecurityBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.crimsonBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.crimson.withValues(alpha: 0.3)),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.shield_rounded, color: AppColors.crimson, size: 14),
          SizedBox(width: 4),
          Text(
            'Admin Override',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: AppColors.crimson,
            ),
          ),
        ],
      ),
    );
  }
}

class _BreakGlassSplitPane<T> extends StatefulWidget {
  const _BreakGlassSplitPane({
    super.key,
    required this.asyncItems,
    required this.errorPrefix,
    required this.leftTitle,
    required this.searchHint,
    required this.emptySelectionHint,
    required this.rightTitle,
    required this.reasonLabel,
    required this.reasonHint,
    required this.buttonColor,
    required this.buttonIcon,
    required this.buttonLabel,
    required this.clearSelectionOnSuccess,
    required this.itemId,
    required this.matchesSearch,
    required this.itemTitle,
    required this.itemSubtitle,
    required this.initialValueText,
    required this.buildSelectionSummary,
    required this.buildInputField,
    required this.onExecute,
    this.validateValue,
  });

  final AsyncValue<List<T>> asyncItems;
  final String errorPrefix;
  final String leftTitle;
  final String searchHint;
  final String emptySelectionHint;
  final String rightTitle;
  final String reasonLabel;
  final String reasonHint;
  final Color buttonColor;
  final IconData buttonIcon;
  final String buttonLabel;
  final bool clearSelectionOnSuccess;
  final String Function(T) itemId;
  final bool Function(T, String query) matchesSearch;
  final String Function(T) itemTitle;
  final String Function(T) itemSubtitle;
  final String Function(T) initialValueText;
  final List<Widget> Function(T, String currentValueText) buildSelectionSummary;
  final Widget Function(TextEditingController ctrl, ValueChanged<String> setVal)
      buildInputField;
  final String? Function(String value)? validateValue;
  final Future<String> Function(T item, String valueText, String reason) onExecute;

  @override
  State<_BreakGlassSplitPane<T>> createState() =>
      _BreakGlassSplitPaneState<T>();
}

class _BreakGlassSplitPaneState<T> extends State<_BreakGlassSplitPane<T>> {
  String _searchQuery = '';
  T? _selected;
  final _valueCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();

  @override
  void dispose() {
    _valueCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  void _showSnack(String msg, Color bg) {
    AppFeedback.showSnackBar(
      context,
      msg,
      isError: bg == AppColors.crimson,
      backgroundColor: bg == AppColors.crimson ? null : bg,
    );
  }

  Future<void> _submit() async {
    final item = _selected;
    if (item == null) return;
    final valErr = widget.validateValue?.call(_valueCtrl.text);
    if (valErr != null) {
      _showSnack(valErr, AppColors.crimson);
      return;
    }
    final reason = _reasonCtrl.text.trim();
    if (reason.isEmpty) {
      _showSnack(
        'BẮT BUỘC nhập lý do can thiệp Break-Glass!',
        AppColors.crimson,
      );
      return;
    }
    try {
      final successMsg = await widget.onExecute(item, _valueCtrl.text, reason);
      if (!mounted) return;
      _showSnack(successMsg, AppColors.emerald);
      setState(() {
        _reasonCtrl.clear();
        if (widget.clearSelectionOnSuccess) _selected = null;
      });
    } catch (e) {
      if (mounted) _showSnack('Lỗi: $e', AppColors.crimson);
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.asyncItems.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: CircularProgressIndicator(color: AppColors.navyPrimary),
        ),
      ),
      error: (e, _) => Center(
        child: Text(
          '${widget.errorPrefix}: $e',
          style: const TextStyle(color: AppColors.crimson),
        ),
      ),
      data: (all) {
        final q = _searchQuery.toLowerCase();
        final filtered = all.where((it) => widget.matchesSearch(it, q)).toList();

        final boxDeco = adminCardDecoration(radius: 14);

        return LayoutBuilder(
          builder: (context, constraints) {
            final isCompact = constraints.maxWidth < 760;
            final leftPane = Container(
              padding: EdgeInsets.all(isCompact ? 14 : 18),
              decoration: boxDeco,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.leftTitle,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    decoration: adminInputDecoration(
                      hint: widget.searchHint,
                      prefixIcon: const Icon(Icons.search_rounded),
                      isDense: true,
                    ),
                    onChanged: (val) => setState(() => _searchQuery = val),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: isCompact ? 260 : 380,
                    child: Material(
                      color: Colors.white,
                      child: ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, idx) {
                          final it = filtered[idx];
                          final isChosen = _selected != null &&
                              widget.itemId(_selected as T) == widget.itemId(it);
                          return ListTile(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            selected: isChosen,
                            selectedTileColor: AppColors.surfaceLow,
                            title: Text(
                              widget.itemTitle(it),
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: isChosen
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: isChosen
                                    ? AppColors.navyPrimary
                                    : AppColors.onSurface,
                              ),
                            ),
                            subtitle: Text(
                              widget.itemSubtitle(it),
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                            onTap: () => setState(() {
                              _selected = it;
                              _valueCtrl.text = widget.initialValueText(it);
                            }),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            );

            final rightPane = Container(
              padding: EdgeInsets.all(isCompact ? 14 : 20),
              decoration: boxDeco,
              child: _selected == null
                  ? Padding(
                      padding: EdgeInsets.all(isCompact ? 20 : 40),
                      child: Center(
                        child: Text(
                          widget.emptySelectionHint,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.onSurfaceVariant,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.rightTitle,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: AppColors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 14),
                        ValueListenableBuilder<TextEditingValue>(
                          valueListenable: _valueCtrl,
                          builder: (_, val, __) => Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: widget.buildSelectionSummary(
                              _selected as T,
                              val.text,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        widget.buildInputField(_valueCtrl, (val) {
                          setState(() => _valueCtrl.text = val);
                        }),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _reasonCtrl,
                          maxLines: 3,
                          decoration: adminInputDecoration(
                            label: widget.reasonLabel,
                            hint: widget.reasonHint,
                          ),
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: adminPrimaryButtonStyle(
                              backgroundColor: widget.buttonColor,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            onPressed: _submit,
                            icon: Icon(widget.buttonIcon),
                            label: Text(
                              widget.buttonLabel,
                              style: const TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                      ],
                    ),
            );

            if (isCompact) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [leftPane, const SizedBox(height: 16), rightPane],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 5, child: leftPane),
                const SizedBox(width: 20),
                Expanded(flex: 4, child: rightPane),
              ],
            );
          },
        );
      },
    );
  }
}

class _BreakGlassAuditTrailSection extends ConsumerWidget {
  const _BreakGlassAuditTrailSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logsAsync = ref.watch(breakGlassAuditLogsProvider);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: adminCardDecoration(radius: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: const BoxDecoration(
              color: AppColors.canvas,
              border: Border(bottom: BorderSide(color: AppColors.line)),
            ),
            child: Wrap(
              spacing: 10,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.history_edu_rounded,
                      size: 19,
                      color: AppColors.crimson,
                    ),
                    SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Nhật ký Break-Glass gần đây (Audit Trail)',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
                adminPillBadge(
                  'Immutable / Append-only',
                  fg: AppColors.navyPrimary,
                  bg: AppColors.primaryFixed,
                  borderColor: Colors.transparent,
                  icon: Icons.lock_outline_rounded,
                  fontSize: 11,
                ),
              ],
            ),
          ),
          logsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(20),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.navyPrimary),
              ),
            ),
            error: (_, __) => const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Không tải được nhật ký Break-Glass.',
                style: TextStyle(fontSize: 12.5, color: AppColors.outline),
              ),
            ),
            data: (logs) {
              if (logs.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'Chưa ghi nhận thao tác can thiệp Break-Glass nào gần đây.',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                );
              }
              return Column(
                children: [
                  for (var i = 0; i < logs.take(8).length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: AppColors.crimsonBg,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.gavel_rounded,
                              size: 16,
                              color: AppColors.crimson,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  children: [
                                    Text(
                                      logs[i].action.toUpperCase(),
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.crimson,
                                      ),
                                    ),
                                    Text(
                                      logs[i].createdAt != null
                                          ? formatDateTime(logs[i].createdAt!)
                                          : 'Vừa xong',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.outline,
                                      ),
                                    ),
                                  ],
                                ),
                                if (logs[i].details != null &&
                                    logs[i].details!.isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    logs[i].details!,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.onSurface,
                                    ),
                                  ),
                                ],
                                if (logs[i].reason != null &&
                                    logs[i].reason!.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    'Lý do: "${logs[i].reason}" • ${logs[i].actorEmail ?? logs[i].userId}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
