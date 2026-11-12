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
import '../../models/order.dart';
import '../../models/product.dart';
import '../../repositories/admin_repository.dart';

final breakGlassProductsProvider = StreamProvider.autoDispose<List<Product>>((ref) {
  return ref
      .watch(firestoreProvider)
      .collection('products')
      .where('is_available', isEqualTo: true)
      .snapshots()
      .map(
        (snap) => snap.docs
            .map((d) => Product.fromFirestore(d.id, d.data()))
            .toList(),
      );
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
    final stock = invMap[d.id] ?? 0;
    return {'product': p, 'stock': stock};
  }).toList();
});

final breakGlassOrdersProvider = StreamProvider.autoDispose<List<Order>>((ref) {
  return ref
      .watch(firestoreProvider)
      .collection('orders')
      .orderBy('created_at', descending: true)
      .limit(40)
      .snapshots()
      .map(
        (snap) => snap.docs
            .map((d) => Order.fromFirestore(d.id, d.data()))
            .toList(),
      );
});

Future<(String, String)> _readAdminIdentity(WidgetRef ref) {
  return AdminRepository.readAdminActorFromRef(ref);
}

class AdminBreakGlassScreen extends ConsumerStatefulWidget {
  const AdminBreakGlassScreen({super.key});

  @override
  ConsumerState<AdminBreakGlassScreen> createState() => _AdminBreakGlassScreenState();
}

class _AdminBreakGlassScreenState extends ConsumerState<AdminBreakGlassScreen> {
  int _selectedTab = 0; // 0: Sản phẩm, 1: Tồn kho, 2: Đơn hàng

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          // Header & Security Warning Banner
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFCA5A5)),
                ),
                child: const Icon(Icons.gavel_rounded, color: Color(0xFFDC2626), size: 28),
              ),
              const SizedBox(width: 14),
              const Expanded(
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
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                            letterSpacing: -0.5,
                          ),
                        ),
                        _SecurityBadge(),
                      ],
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Can thiệp khẩn cấp vào dữ liệu vận hành khi có sự cố. Bắt buộc nhập lý do; mọi thao tác đều được lưu vĩnh viễn vào nhật ký Audit Log.',
                      style: TextStyle(fontSize: 14, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Security Alert Callout
          Container(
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
          ),
          const SizedBox(height: 24),

          // Tabs Switcher
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFE2E8F0),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                _TabButton(
                  title: '1. Cưỡng chế Giá Sản phẩm',
                  icon: Icons.sell_rounded,
                  isSelected: _selectedTab == 0,
                  onTap: () => setState(() => _selectedTab = 0),
                ),
                _TabButton(
                  title: '2. Cưỡng chế Tồn kho',
                  icon: Icons.warehouse_rounded,
                  isSelected: _selectedTab == 1,
                  onTap: () => setState(() => _selectedTab = 1),
                ),
                _TabButton(
                  title: '3. Can thiệp Trạng thái Đơn',
                  icon: Icons.receipt_long_rounded,
                  isSelected: _selectedTab == 2,
                  onTap: () => setState(() => _selectedTab = 2),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Tab Content
          if (_selectedTab == 0)
            const _ProductPriceOverrideSection()
          else if (_selectedTab == 1)
            const _InventoryStockOverrideSection()
          else
            const _OrderStatusOverrideSection(),
        ],
      ),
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

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.title,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: isSelected
                ? [const BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 1))]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: isSelected ? const Color(0xFF0F172A) : const Color(0xFF64748B)),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected ? const Color(0xFF0F172A) : const Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PHÂN KHU 1: CƯỠNG CHẾ GIÁ SẢN PHẨM
// ─────────────────────────────────────────────────────────────────────────────
class _ProductPriceOverrideSection extends ConsumerStatefulWidget {
  const _ProductPriceOverrideSection();

  @override
  ConsumerState<_ProductPriceOverrideSection> createState() => _ProductPriceOverrideSectionState();
}

class _ProductPriceOverrideSectionState extends ConsumerState<_ProductPriceOverrideSection> {
  String _searchQuery = '';
  Product? _selectedProduct;
  final _newPriceCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();

  @override
  void dispose() {
    _newPriceCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(breakGlassProductsProvider);

    return productsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Text('Lỗi tải sản phẩm: $e', style: const TextStyle(color: Colors.red)),
      ),
      data: (allProds) {
        final filtered = allProds.where((p) {
          final q = _searchQuery.toLowerCase();
          return p.name.toLowerCase().contains(q) || p.sku.toLowerCase().contains(q);
        }).toList();

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left list: Products selector
            Expanded(
              flex: 5,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('1. Chọn sản phẩm cần sửa giá',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: Color(0xFF0F172A))),
                    const SizedBox(height: 12),
                    TextField(
                      decoration: const InputDecoration(
                        hintText: 'Tìm theo tên hoặc SKU...',
                        prefixIcon: Icon(Icons.search_rounded),
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      onChanged: (val) => setState(() => _searchQuery = val),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 380,
                      child: Material(
                        color: Colors.white,
                        child: ListView.separated(
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (context, idx) {
                            final p = filtered[idx];
                            final isChosen = _selectedProduct?.id == p.id;
                            return ListTile(
                              selected: isChosen,
                              selectedTileColor: const Color(0xFFEFF6FF),
                              title: Text(p.name, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                              subtitle: Text('${p.sku} · ${formatPrice(p.price)}',
                                  style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                              onTap: () {
                                setState(() {
                                  _selectedProduct = p;
                                  _newPriceCtrl.text = formatThousands(p.price);
                                });
                              },
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 20),

            // Right form: Override Price
            Expanded(
              flex: 4,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: _selectedProduct == null
                    ? const Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(
                          child: Text(
                            '← Hãy chọn 1 sản phẩm ở danh sách bên trái để can thiệp giá.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Color(0xFF64748B), fontSize: 14),
                          ),
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('2. Thông tin can thiệp giá',
                              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: Color(0xFF0F172A))),
                          const SizedBox(height: 16),
                          Text('Sản phẩm: ${_selectedProduct!.name}',
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                          Text('Giá hiện tại: ${formatPrice(_selectedProduct!.price)}',
                              style: const TextStyle(fontSize: 13, color: Color(0xFFDC2626), fontWeight: FontWeight.bold)),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _newPriceCtrl,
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
                          const SizedBox(height: 16),
                          TextField(
                            controller: _reasonCtrl,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              labelText: 'Lý do can thiệp Break-Glass (Bắt buộc) *',
                              hintText: 'VD: Khắc phục lỗi niêm yết sai giá ngày mở bán...',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFDC2626),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              onPressed: () => _executePriceOverride(),
                              icon: const Icon(Icons.flash_on_rounded),
                              label: const Text('CƯỠNG CHẾ CẬP NHẬT GIÁ', style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _executePriceOverride() async {
    final cleanPrice = _newPriceCtrl.text.trim().replaceAll('.', '');
    final newPrice = num.tryParse(cleanPrice);
    if (newPrice == null || newPrice < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập giá tiền hợp lệ!'), backgroundColor: Colors.red),
      );
      return;
    }
    if (_reasonCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('BẮT BUỘC nhập lý do can thiệp Break-Glass!'), backgroundColor: Colors.red),
      );
      return;
    }

    try {
      final (adminUid, adminEmail) = await _readAdminIdentity(ref);
      await ref.read(adminRepositoryProvider).overrideProductPrice(
            productId: _selectedProduct!.id,
            productName: _selectedProduct!.name,
            oldPrice: _selectedProduct!.price,
            newPrice: newPrice,
            reason: _reasonCtrl.text.trim(),
            adminUid: adminUid,
            adminEmail: adminEmail,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Đã can thiệp sửa giá thành công cho ${_selectedProduct!.name} -> ${formatPrice(newPrice)}.'),
            backgroundColor: const Color(0xFF10B981),
          ),
        );
        setState(() {
          _reasonCtrl.clear();
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red));
      }
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PHÂN KHU 2: CƯỠNG CHẾ TỒN KHO
// ─────────────────────────────────────────────────────────────────────────────
class _InventoryStockOverrideSection extends ConsumerStatefulWidget {
  const _InventoryStockOverrideSection();

  @override
  ConsumerState<_InventoryStockOverrideSection> createState() => _InventoryStockOverrideSectionState();
}

class _InventoryStockOverrideSectionState extends ConsumerState<_InventoryStockOverrideSection> {
  String _searchQuery = '';
  Map<String, dynamic>? _selectedItem; // { product, stock }
  final _newStockCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();

  @override
  void dispose() {
    _newStockCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inventoryAsync = ref.watch(breakGlassInventoryProvider);

    return inventoryAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Text('Lỗi tải tồn kho: $e', style: const TextStyle(color: Colors.red)),
      ),
      data: (all) {
        final filtered = all.where((item) {
          final p = item['product'] as Product;
          final q = _searchQuery.toLowerCase();
          return p.name.toLowerCase().contains(q) || p.sku.toLowerCase().contains(q);
        }).toList();

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 5,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('1. Chọn sản phẩm cần điều chỉnh kho',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: Color(0xFF0F172A))),
                    const SizedBox(height: 12),
                    TextField(
                      decoration: const InputDecoration(
                        hintText: 'Tìm theo tên hoặc SKU...',
                        prefixIcon: Icon(Icons.search_rounded),
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      onChanged: (val) => setState(() => _searchQuery = val),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 380,
                      child: Material(
                        color: Colors.white,
                        child: ListView.separated(
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (context, idx) {
                            final item = filtered[idx];
                            final p = item['product'] as Product;
                            final stock = item['stock'] as int;
                            final isChosen = _selectedItem?['product'].id == p.id;
                            return ListTile(
                              selected: isChosen,
                              selectedTileColor: const Color(0xFFEFF6FF),
                              title: Text(p.name, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                              subtitle: Text('${p.sku} · Tồn thực tế: $stock cái',
                                  style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                              onTap: () {
                                setState(() {
                                  _selectedItem = item;
                                  _newStockCtrl.text = (stock < 0 ? 0 : stock).toString();
                                });
                              },
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              flex: 4,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: _selectedItem == null
                    ? const Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(
                          child: Text(
                            '← Hãy chọn 1 sản phẩm để điều chỉnh tồn kho khẩn cấp.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Color(0xFF64748B), fontSize: 14),
                          ),
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('2. Can thiệp số lượng kho',
                              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: Color(0xFF0F172A))),
                          const SizedBox(height: 16),
                          Text('Sản phẩm: ${(_selectedItem!['product'] as Product).name}',
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                          Text('Tồn kho hiện thời: ${_selectedItem!['stock']} cái',
                              style: const TextStyle(fontSize: 13, color: Color(0xFFD97706), fontWeight: FontWeight.bold)),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _newStockCtrl,
                            keyboardType: TextInputType.number,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                            decoration: const InputDecoration(
                              labelText: 'Số lượng tồn mới (cái) *',
                              hintText: 'VD: 50',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _reasonCtrl,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              labelText: 'Lý do can thiệp kho Break-Glass (Bắt buộc) *',
                              hintText: 'VD: Kiểm kê định kỳ phát hiện lệch số lượng với kho thực tế...',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFD97706),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              onPressed: () => _executeStockOverride(),
                              icon: const Icon(Icons.warehouse_rounded),
                              label: const Text('CƯỠNG CHẾ CẬP NHẬT KHO', style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _executeStockOverride() async {
    final newStock = int.tryParse(_newStockCtrl.text.trim());
    if (newStock == null || newStock < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập số tồn kho hợp lệ!'), backgroundColor: Colors.red),
      );
      return;
    }
    if (_reasonCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('BẮT BUỘC nhập lý do can thiệp Break-Glass!'), backgroundColor: Colors.red),
      );
      return;
    }

    final p = _selectedItem!['product'] as Product;
    final oldStock = _selectedItem!['stock'] as int;

    try {
      final (adminUid, adminEmail) = await _readAdminIdentity(ref);
      await ref.read(adminRepositoryProvider).overrideInventoryStock(
            productId: p.id,
            productName: p.name,
            oldStock: oldStock,
            newStock: newStock,
            reason: _reasonCtrl.text.trim(),
            adminUid: adminUid,
            adminEmail: adminEmail,
          );
      ref.invalidate(breakGlassInventoryProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Đã cưỡng chế cập nhật kho cho ${p.name}: $oldStock -> $newStock cái.'),
            backgroundColor: const Color(0xFF10B981),
          ),
        );
        setState(() {
          _reasonCtrl.clear();
          _selectedItem = null;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red));
      }
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PHÂN KHU 3: CAN THIỆP TRẠNG THÁI ĐƠN HÀNG
// ─────────────────────────────────────────────────────────────────────────────
class _OrderStatusOverrideSection extends ConsumerStatefulWidget {
  const _OrderStatusOverrideSection();

  @override
  ConsumerState<_OrderStatusOverrideSection> createState() => _OrderStatusOverrideSectionState();
}

class _OrderStatusOverrideSectionState extends ConsumerState<_OrderStatusOverrideSection> {
  String _searchQuery = '';
  Order? _selectedOrder;
  OrderStatus _targetStatus = OrderStatus.canceled;
  final _reasonCtrl = TextEditingController();

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(breakGlassOrdersProvider);

    return ordersAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Text('Lỗi tải đơn hàng: $e', style: const TextStyle(color: Colors.red)),
      ),
      data: (allOrders) {
        final filtered = allOrders.where((o) {
          final q = _searchQuery.toLowerCase();
          return o.id.toLowerCase().contains(q) ||
              o.shortCode.toLowerCase().contains(q) ||
              o.shipping.receiverName.toLowerCase().contains(q);
        }).toList();

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 5,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('1. Chọn đơn hàng cần can thiệp',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: Color(0xFF0F172A))),
                    const SizedBox(height: 12),
                    TextField(
                      decoration: const InputDecoration(
                        hintText: 'Tìm theo mã đơn, khách hàng...',
                        prefixIcon: Icon(Icons.search_rounded),
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      onChanged: (val) => setState(() => _searchQuery = val),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 380,
                      child: Material(
                        color: Colors.white,
                        child: ListView.separated(
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (context, idx) {
                            final o = filtered[idx];
                            final isChosen = _selectedOrder?.id == o.id;
                            return ListTile(
                              selected: isChosen,
                              selectedTileColor: const Color(0xFFEFF6FF),
                              title: Text('Đơn ${o.shortCode} · ${formatPrice(o.total)}',
                                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                              subtitle: Text('${o.shipping.receiverName} · Trạng thái: ${o.status.name}',
                                  style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                              onTap: () {
                                setState(() {
                                  _selectedOrder = o;
                                });
                              },
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              flex: 4,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: _selectedOrder == null
                    ? const Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(
                          child: Text(
                            '← Hãy chọn 1 đơn hàng để can thiệp trạng thái.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Color(0xFF64748B), fontSize: 14),
                          ),
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('2. Can thiệp trạng thái đơn',
                              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: Color(0xFF0F172A))),
                          const SizedBox(height: 16),
                          Text('Mã đơn: ${_selectedOrder!.shortCode}',
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                          Text('Khách: ${_selectedOrder!.shipping.receiverName} (${_selectedOrder!.shipping.phone})',
                              style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
                          Text('Trạng thái hiện tại: ${_selectedOrder!.status.name}',
                              style: const TextStyle(fontSize: 13, color: Color(0xFF2563EB), fontWeight: FontWeight.bold)),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<OrderStatus>(
                            value: _targetStatus,
                            decoration: const InputDecoration(
                              labelText: 'Chuyển sang trạng thái *',
                              border: OutlineInputBorder(),
                            ),
                            items: OrderStatus.values.map((s) {
                              return DropdownMenuItem(value: s, child: Text(s.name.toUpperCase()));
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) setState(() => _targetStatus = val);
                            },
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _reasonCtrl,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              labelText: 'Lý do can thiệp đơn Break-Glass (Bắt buộc) *',
                              hintText: 'VD: Giải quyết khiếu nại khách hàng, đơn huỷ cưỡng chế...',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF7C3AED),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              onPressed: () => _executeOrderOverride(),
                              icon: const Icon(Icons.assignment_late_rounded),
                              label: const Text('CƯỠNG CHẾ ĐỔI TRẠNG THÁI', style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _executeOrderOverride() async {
    if (_reasonCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('BẮT BUỘC nhập lý do can thiệp Break-Glass!'), backgroundColor: Colors.red),
      );
      return;
    }

    try {
      final (adminUid, adminEmail) = await _readAdminIdentity(ref);
      await ref.read(adminRepositoryProvider).overrideOrderStatus(
            orderId: _selectedOrder!.id,
            shortCode: _selectedOrder!.shortCode,
            oldStatus: _selectedOrder!.status.name,
            newStatus: _targetStatus.name,
            reason: _reasonCtrl.text.trim(),
            adminUid: adminUid,
            adminEmail: adminEmail,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Đã can thiệp trạng thái đơn ${_selectedOrder!.shortCode} -> ${_targetStatus.name}.'),
            backgroundColor: const Color(0xFF10B981),
          ),
        );
        setState(() {
          _reasonCtrl.clear();
          _selectedOrder = null;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red));
      }
    }
  }
}
