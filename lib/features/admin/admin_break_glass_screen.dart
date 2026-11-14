// lib/features/admin/admin_break_glass_screen.dart
// Màn hình Can thiệp Ngoại lệ Vận hành (Break-Glass Override) theo đặc tả §6.1:
// - Quyền 5: Sửa dữ liệu vận hành khi ngoại lệ (break-glass) — mọi hành động ghi audit_logs
//   + Cưỡng chế giá sản phẩm khi niêm yết sai hoặc sự cố
//   + Cưỡng chế điều chỉnh số lượng tồn kho khẩn cấp
//   + Can thiệp trạng thái đơn hàng tranh chấp

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase_providers.dart';
import '../../core/format.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/order.dart';
import '../../models/product.dart';
import '../../repositories/admin_repository.dart';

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
      backgroundColor: const Color(0xFFF8FAFC),
      body: ListView(
        padding: EdgeInsets.all(isMobile ? 14 : 24),
        children: [
          _buildHeader(isMobile),
          const SizedBox(height: 20),
          _buildSecurityCallout(),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFE2E8F0),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                for (var i = 0; i < tabs.length; i++)
                  AppTabButton(
                    title: tabs[i].title,
                    icon: tabs[i].icon,
                    isSelected: _selectedTab == i,
                    onTap: () => setState(() => _selectedTab = i),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (_selectedTab == 0)
            _buildPriceTab()
          else if (_selectedTab == 1)
            _buildInventoryTab()
          else
            _buildOrderTab(),
        ],
      ),
    );
  }

  Widget _buildHeader(bool isMobile) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(isMobile ? 10 : 12),
          decoration: BoxDecoration(
            color: const Color(0xFFFEF2F2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFFCA5A5)),
          ),
          child: Icon(
            Icons.gavel_rounded,
            color: const Color(0xFFDC2626),
            size: isMobile ? 24 : 28,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Can thiệp Ngoại lệ (Break-Glass Override)',
                    style: TextStyle(
                      fontSize: isMobile ? 19 : 24,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF0F172A),
                      letterSpacing: -0.5,
                    ),
                  ),
                  const _SecurityBadge(),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Can thiệp khẩn cấp vào dữ liệu vận hành khi có sự cố. Bắt buộc nhập lý do; mọi thao tác đều được lưu vĩnh viễn vào nhật ký Audit Log.',
                style: TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSecurityCallout() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, color: Color(0xFFD97706), size: 24),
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
                    color: Color(0xFF92400E),
                    letterSpacing: 0.5,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Cơ chế Break-Glass chỉ sử dụng khi phát sinh sự cố vận hành bất khả kháng (nhập sai giá hệ thống, kho thực tế lệch lớn, đơn tranh chấp). '
                  'Security Rules nghiêm cấm mọi hành vi xoá hoặc sửa nhật ký Audit Log — thông tin can thiệp sẽ được lưu trữ vĩnh viễn kèm UID, email và lý do.',
                  style: TextStyle(fontSize: 13, color: Color(0xFF78350F), height: 1.4),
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
      buttonColor: const Color(0xFFDC2626),
      buttonIcon: Icons.flash_on_rounded,
      buttonLabel: 'CƯỠNG CHẾ CẬP NHẬT GIÁ',
      clearSelectionOnSuccess: false,
      itemId: (p) => p.id,
      matchesSearch: (p, q) =>
          p.name.toLowerCase().contains(q) || p.sku.toLowerCase().contains(q),
      itemTitle: (p) => p.name,
      itemSubtitle: (p) => '${p.sku} · ${formatPrice(p.price)}',
      initialValueText: (p) => formatThousands(p.price),
      buildSelectionSummary: (p) => [
        Text('Sản phẩm: ${p.name}',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
        Text('Giá hiện tại: ${formatPrice(p.price)}',
            style: const TextStyle(
                fontSize: 13, color: Color(0xFFDC2626), fontWeight: FontWeight.bold)),
      ],
      buildInputField: (valueCtrl, _) => TextField(
        controller: valueCtrl,
        keyboardType: TextInputType.number,
        inputFormatters: const [
          ThousandsSeparatorInputFormatter(allowNegative: false),
        ],
        decoration: const InputDecoration(
          labelText: 'Giá mới (VNĐ) *',
          hintText: 'VD: 25.000.000',
          suffixText: '₫',
          border: OutlineInputBorder(),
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
      buttonColor: const Color(0xFFD97706),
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
      buildSelectionSummary: (item) => [
        Text('Sản phẩm: ${(item['product'] as Product).name}',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
        Text('Tồn kho hiện thời: ${item['stock']} cái',
            style: const TextStyle(
                fontSize: 13, color: Color(0xFFD97706), fontWeight: FontWeight.bold)),
      ],
      buildInputField: (valueCtrl, _) => TextField(
        controller: valueCtrl,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: const InputDecoration(
          labelText: 'Số lượng tồn mới (cái) *',
          hintText: 'VD: 50',
          border: OutlineInputBorder(),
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
      buttonColor: const Color(0xFF7C3AED),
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
      buildSelectionSummary: (o) => [
        Text('Mã đơn: ${o.shortCode}',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
        Text('Khách: ${o.shipping.receiverName} (${o.shipping.phone})',
            style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
        Text('Trạng thái hiện tại: ${o.status.name}',
            style: const TextStyle(
                fontSize: 13, color: Color(0xFF2563EB), fontWeight: FontWeight.bold)),
      ],
      buildInputField: (valueCtrl, onValueChanged) {
        final current = OrderStatus.values.firstWhere(
          (s) => s.name == valueCtrl.text,
          orElse: () => OrderStatus.canceled,
        );
        return DropdownButtonFormField<OrderStatus>(
          value: current,
          decoration: const InputDecoration(
            labelText: 'Chuyển sang trạng thái *',
            border: OutlineInputBorder(),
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

class _SecurityBadge extends StatelessWidget {
  const _SecurityBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFFEE2E2),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.shield_rounded, color: Color(0xFFDC2626), size: 14),
          SizedBox(width: 4),
          Text(
            'Admin Override',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFFB91C1C),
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
  final List<Widget> Function(T) buildSelectionSummary;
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
      isError: bg == Colors.red,
      backgroundColor: bg == Colors.red ? null : bg,
    );
  }

  Future<void> _submit() async {
    final item = _selected;
    if (item == null) return;
    final valErr = widget.validateValue?.call(_valueCtrl.text);
    if (valErr != null) {
      _showSnack(valErr, Colors.red);
      return;
    }
    final reason = _reasonCtrl.text.trim();
    if (reason.isEmpty) {
      _showSnack('BẮT BUỘC nhập lý do can thiệp Break-Glass!', Colors.red);
      return;
    }
    try {
      final successMsg = await widget.onExecute(item, _valueCtrl.text, reason);
      if (!mounted) return;
      _showSnack(successMsg, const Color(0xFF10B981));
      setState(() {
        _reasonCtrl.clear();
        if (widget.clearSelectionOnSuccess) _selected = null;
      });
    } catch (e) {
      if (mounted) _showSnack('Lỗi: $e', Colors.red);
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.asyncItems.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Text('${widget.errorPrefix}: $e',
            style: const TextStyle(color: Colors.red)),
      ),
      data: (all) {
        final q = _searchQuery.toLowerCase();
        final filtered = all.where((it) => widget.matchesSearch(it, q)).toList();

        final boxDeco = BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        );

        return LayoutBuilder(
          builder: (context, constraints) {
            final isCompact = constraints.maxWidth < 760;
            final leftPane = Container(
              padding: EdgeInsets.all(isCompact ? 14 : 16),
              decoration: boxDeco,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.leftTitle,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: Color(0xFF0F172A))),
                  const SizedBox(height: 12),
                  TextField(
                    decoration: InputDecoration(
                      hintText: widget.searchHint,
                      prefixIcon: const Icon(Icons.search_rounded),
                      border: const OutlineInputBorder(),
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                            selected: isChosen,
                            selectedTileColor: const Color(0xFFEFF6FF),
                            title: Text(widget.itemTitle(it),
                                style: const TextStyle(
                                    fontSize: 13.5, fontWeight: FontWeight.w600)),
                            subtitle: Text(widget.itemSubtitle(it),
                                style: const TextStyle(
                                    fontSize: 12, color: Color(0xFF64748B))),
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
                              color: Color(0xFF64748B), fontSize: 14),
                        ),
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.rightTitle,
                            style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                color: Color(0xFF0F172A))),
                        const SizedBox(height: 16),
                        ...widget.buildSelectionSummary(_selected as T),
                        const SizedBox(height: 16),
                        widget.buildInputField(_valueCtrl, (val) {
                          setState(() => _valueCtrl.text = val);
                        }),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _reasonCtrl,
                          maxLines: 3,
                          decoration: InputDecoration(
                            labelText: widget.reasonLabel,
                            hintText: widget.reasonHint,
                            border: const OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: widget.buttonColor,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8)),
                            ),
                            onPressed: _submit,
                            icon: Icon(widget.buttonIcon),
                            label: Text(widget.buttonLabel,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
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
