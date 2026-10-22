// lib/features/seller/seller_products_screen.dart
// Màn hình Quản lý Sản phẩm cho Người bán (Seller) — Danh sách, thêm mới, sửa, cập nhật thông số và ảnh.

import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/firebase_providers.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../repositories/seller_repository.dart';
import '../catalog/catalog_providers.dart';
import 'seller_providers.dart';

class SellerProductsScreen extends ConsumerStatefulWidget {
  const SellerProductsScreen({super.key});

  @override
  ConsumerState<SellerProductsScreen> createState() => _SellerProductsScreenState();
}

class _SellerProductsScreenState extends ConsumerState<SellerProductsScreen> {
  int _currentPage = 1;
  static const int _pageSize = 20;

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(filteredSellerProductsProvider);
    final allProductsAsync = ref.watch(sellerProductsStreamProvider);
    final categoriesAsync = ref.watch(categoriesProvider);
    final selectedCategory = ref.watch(sellerProductCategoryFilterProvider);
    final currentQuery = ref.watch(sellerProductSearchQueryProvider);

    final currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: CustomScrollView(
        slivers: [
          // Header & Stats
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Quản lý Sản phẩm',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Thêm mới, sửa thông tin, giá bán, ảnh và thông số kỹ thuật sản phẩm.',
                            style: TextStyle(fontSize: 14, color: Color(0xFF64748B)),
                          ),
                        ],
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.brand600,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          elevation: 2,
                        ),
                        icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
                        label: const Text(
                          'Thêm sản phẩm',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        onPressed: () => _openProductFormDialog(context, ref, null),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Search and Category Filter Bar
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.02),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: TextField(
                                onChanged: (val) => ref
                                    .read(sellerProductSearchQueryProvider.notifier)
                                    .state = val,
                                decoration: InputDecoration(
                                  hintText: 'Tìm theo tên sản phẩm, mã SKU...',
                                  hintStyle: const TextStyle(fontSize: 14, color: Color(0xFF94A3B8)),
                                  prefixIcon: const Icon(Icons.search, color: Color(0xFF94A3B8)),
                                  suffixIcon: currentQuery.isNotEmpty
                                      ? IconButton(
                                          icon: const Icon(Icons.clear, size: 18),
                                          onPressed: () => ref
                                              .read(sellerProductSearchQueryProvider.notifier)
                                              .state = '',
                                        )
                                      : null,
                                  isDense: true,
                                  filled: true,
                                  fillColor: const Color(0xFFF8FAFC),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              flex: 2,
                              child: categoriesAsync.when(
                                data: (categories) => DropdownButtonFormField<String?>(
                                  value: selectedCategory,
                                  decoration: InputDecoration(
                                    isDense: true,
                                    filled: true,
                                    fillColor: const Color(0xFFF8FAFC),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                                    ),
                                  ),
                                  hint: const Text('Tất cả danh mục', style: TextStyle(fontSize: 14)),
                                  items: [
                                    const DropdownMenuItem<String?>(
                                      value: null,
                                      child: Text('Tất cả danh mục', style: TextStyle(fontSize: 14)),
                                    ),
                                    ...categories.map((c) => DropdownMenuItem<String?>(
                                          value: c.id,
                                          child: Text(c.name, style: const TextStyle(fontSize: 14)),
                                        )),
                                  ],
                                  onChanged: (val) => ref
                                      .read(sellerProductCategoryFilterProvider.notifier)
                                      .state = val,
                                ),
                                loading: () => const SizedBox.shrink(),
                                error: (_, __) => const SizedBox.shrink(),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Product Table / List
          productsAsync.when(
            data: (products) {
              if (products.isEmpty) {
                return SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.inventory_2_outlined, size: 64, color: Color(0xFFCBD5E1)),
                        const SizedBox(height: 16),
                        const Text(
                          'Không tìm thấy sản phẩm nào',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          currentQuery.isNotEmpty || selectedCategory != null
                              ? 'Thử thay đổi từ khóa hoặc bộ lọc danh mục'
                              : 'Bấm nút "Thêm sản phẩm" phía trên để tạo mới',
                          style: const TextStyle(fontSize: 14, color: Color(0xFF94A3B8)),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final totalItems = products.length;
              final totalPages = (totalItems / _pageSize).ceil().clamp(1, 9999);
              final safeCurrentPage = _currentPage.clamp(1, totalPages);
              final startIndex = (safeCurrentPage - 1) * _pageSize;
              final endIndex = (startIndex + _pageSize).clamp(0, totalItems);
              final pagedProducts = totalItems > 0
                  ? products.sublist(startIndex, endIndex)
                  : <SellerStockItem>[];

              return SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                sliver: SliverToBoxAdapter(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.02),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          LayoutBuilder(
                        builder: (context, constraints) {
                          const minTableWidth = 980.0;
                          final isScrollable = constraints.maxWidth < minTableWidth;
                          final tableWidget = ConstrainedBox(
                            constraints: BoxConstraints(
                              minWidth: isScrollable ? minTableWidth : constraints.maxWidth,
                            ),
                            child: Table(
                              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                              columnWidths: const {
                                0: FlexColumnWidth(3.4), // Sản phẩm
                                1: FlexColumnWidth(1.6), // SKU
                                2: FlexColumnWidth(1.6), // Giá
                                3: FlexColumnWidth(2.2), // Tồn kho khả dụng
                                4: FlexColumnWidth(1.3), // Trạng thái
                                5: FlexColumnWidth(1.3), // Thao tác
                              },
                              border: const TableBorder(
                                horizontalInside: BorderSide(color: Color(0xFFE2E8F0), width: 1),
                                verticalInside: BorderSide(color: Color(0xFFF1F5F9), width: 1),
                              ),
                              children: [
                                TableRow(
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFF1F5F9),
                                  ),
                                  children: const [
                                    Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                      child: Text('Sản phẩm', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155))),
                                    ),
                                    Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                      child: Text('Mã SKU', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155))),
                                    ),
                                    Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                      child: Text('Giá niêm yết', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155))),
                                    ),
                                    Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                      child: Text('Tồn kho khả dụng', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155))),
                                    ),
                                    Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                      child: Text('Trạng thái bán', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155))),
                                    ),
                                    Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                      child: Text('Thao tác', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155))),
                                    ),
                                  ],
                                ),
                                ...pagedProducts.map((item) {
                                  return TableRow(
                                    children: [
                                      // Sản phẩm (ảnh + tên)
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                        child: Row(
                                          children: [
                                            _buildThumbnail(item.imageData),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Text(
                                                item.productName,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5, color: Color(0xFF1E293B)),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      // SKU
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                        child: Align(
                                          alignment: Alignment.centerLeft,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF8FAFC),
                                              borderRadius: BorderRadius.circular(4),
                                              border: Border.all(color: const Color(0xFFE2E8F0)),
                                            ),
                                            child: Text(
                                              item.sku.isNotEmpty ? item.sku : '---',
                                              style: const TextStyle(fontFamily: 'monospace', fontSize: 12, fontWeight: FontWeight.w500, color: Color(0xFF475569)),
                                            ),
                                          ),
                                        ),
                                      ),
                                      // Giá
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                        child: Text(
                                          currencyFormat.format(item.price),
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: Color(0xFF0F172A)),
                                        ),
                                      ),
                                      // Tồn khả dụng
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                        child: Wrap(
                                          crossAxisAlignment: WrapCrossAlignment.center,
                                          spacing: 6,
                                          runSpacing: 4,
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: item.isOutOfStock
                                                    ? const Color(0xFFFEE2E2)
                                                    : (item.isLowStock ? const Color(0xFFFEF3C7) : const Color(0xFFDCFCE7)),
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                '${item.stockAvailable}',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 13,
                                                  color: item.isOutOfStock
                                                      ? const Color(0xFFB91C1C)
                                                      : (item.isLowStock ? const Color(0xFFB45309) : const Color(0xFF15803D)),
                                                ),
                                              ),
                                            ),
                                            Text(
                                              '(Kho: ${item.stockOnHand} | Đặt: ${item.stockReserved})',
                                              style: const TextStyle(fontSize: 11.5, color: Color(0xFF94A3B8)),
                                            ),
                                          ],
                                        ),
                                      ),
                                      // Trạng thái bán
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                        child: Align(
                                          alignment: Alignment.centerLeft,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: item.isAvailable ? const Color(0xFFDCFCE7) : const Color(0xFFF1F5F9),
                                              borderRadius: BorderRadius.circular(6),
                                              border: Border.all(
                                                color: item.isAvailable ? const Color(0xFFBBF7D0) : const Color(0xFFE2E8F0),
                                              ),
                                            ),
                                            child: Text(
                                              item.isAvailable ? 'Đang bán' : 'Tạm ẩn',
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.bold,
                                                color: item.isAvailable ? const Color(0xFF166534) : const Color(0xFF64748B),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      // Thao tác
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              tooltip: 'Sửa sản phẩm',
                                              icon: const Icon(Icons.edit_outlined, size: 20, color: Color(0xFF2563EB)),
                                              onPressed: () => _openProductFormDialog(context, ref, item),
                                            ),
                                            IconButton(
                                              tooltip: 'Nhập/Điều chỉnh kho',
                                              icon: const Icon(Icons.add_shopping_cart, size: 20, color: Color(0xFF16A34A)),
                                              onPressed: () => _openQuickStockDialog(context, ref, item),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  );
                                }),
                              ],
                            ),
                          );

                          return isScrollable
                              ? SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: tableWidget,
                                )
                              : tableWidget;
                        },
                      ),
                      if (totalItems > 0)
                        _buildPaginationBar(
                          totalItems: totalItems,
                          totalPages: totalPages,
                          currentPage: safeCurrentPage,
                          startIndex: startIndex,
                          endIndex: endIndex,
                          onPageChanged: (p) => setState(() => _currentPage = p),
                        ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
            loading: () => const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (err, _) => SliverFillRemaining(
              child: Center(
                child: Text('Lỗi tải sản phẩm: $err', style: const TextStyle(color: Colors.red)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaginationBar({
    required int totalItems,
    required int totalPages,
    required int currentPage,
    required int startIndex,
    required int endIndex,
    required ValueChanged<int> onPageChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAFC),
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0), width: 1)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 640;
          final infoText = Text(
            'Hiển thị ${totalItems == 0 ? 0 : startIndex + 1} - $endIndex trên $totalItems sản phẩm (20 sp/trang)',
            style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
          );

          final controls = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Trang đầu',
                icon: const Icon(Icons.first_page_rounded, size: 20),
                visualDensity: VisualDensity.compact,
                onPressed: currentPage > 1 ? () => onPageChanged(1) : null,
              ),
              IconButton(
                tooltip: 'Trang trước',
                icon: const Icon(Icons.chevron_left_rounded, size: 20),
                visualDensity: VisualDensity.compact,
                onPressed: currentPage > 1 ? () => onPageChanged(currentPage - 1) : null,
              ),
              const SizedBox(width: 4),
              ..._buildPageNumberButtons(currentPage, totalPages, onPageChanged),
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Trang kế',
                icon: const Icon(Icons.chevron_right_rounded, size: 20),
                visualDensity: VisualDensity.compact,
                onPressed: currentPage < totalPages ? () => onPageChanged(currentPage + 1) : null,
              ),
              IconButton(
                tooltip: 'Trang cuối ($totalPages)',
                icon: const Icon(Icons.last_page_rounded, size: 20),
                visualDensity: VisualDensity.compact,
                onPressed: currentPage < totalPages ? () => onPageChanged(totalPages) : null,
              ),
            ],
          );

          if (isCompact) {
            return Column(
              children: [
                infoText,
                const SizedBox(height: 8),
                SingleChildScrollView(scrollDirection: Axis.horizontal, child: controls),
              ],
            );
          }

          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              infoText,
              controls,
            ],
          );
        },
      ),
    );
  }

  List<Widget> _buildPageNumberButtons(int current, int total, ValueChanged<int> onPageChanged) {
    final List<Widget> list = [];
    final Set<int> pages = {1, total};
    for (int i = current - 2; i <= current + 2; i++) {
      if (i >= 1 && i <= total) pages.add(i);
    }

    final sorted = pages.toList()..sort();
    int last = 0;

    for (final p in sorted) {
      if (last != 0 && p > last + 1) {
        list.add(const Padding(
          padding: EdgeInsets.symmetric(horizontal: 2),
          child: Text('...', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
        ));
      }

      final isSelected = p == current;
      list.add(
        InkWell(
          onTap: () => onPageChanged(p),
          borderRadius: BorderRadius.circular(6),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 2),
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.brand600 : Colors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: isSelected ? AppColors.brand600 : const Color(0xFFCBD5E1),
              ),
            ),
            child: Text(
              '$p',
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? Colors.white : const Color(0xFF334155),
              ),
            ),
          ),
        ),
      );
      last = p;
    }

    return list;
  }

  Widget _buildThumbnail(String? raw, {double size = 44}) {
    Widget placeholder = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: const Icon(Icons.inventory_2_outlined, size: 20, color: Color(0xFF94A3B8)),
    );

    if (raw == null || raw.trim().isEmpty) return placeholder;

    final trimmed = raw.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFE2E8F0)),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Image.network(
            trimmed,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => placeholder,
          ),
        ),
      );
    }

    try {
      final bytes = base64Decode(trimmed);
      return ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFE2E8F0)),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Image.memory(
            bytes,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => placeholder,
          ),
        ),
      );
    } catch (_) {
      return placeholder;
    }
  }

  void _openQuickStockDialog(BuildContext context, WidgetRef ref, SellerStockItem item) {
    final qtyController = TextEditingController(text: '10');
    final reasonController = TextEditingController(text: 'Nhập thêm hàng');
    bool isAdding = true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          return AlertDialog(
            title: Text('Điều chỉnh kho: ${item.productName}'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Nhập thêm kho (+)'),
                      selected: isAdding,
                      onSelected: (val) => setState(() => isAdding = true),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Xuất/Hao hụt (-)'),
                      selected: !isAdding,
                      onSelected: (val) => setState(() => isAdding = false),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: qtyController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Số lượng ${isAdding ? "nhập" : "giảm"}',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reasonController,
                  decoration: const InputDecoration(
                    labelText: 'Lý do thay đổi tồn kho',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Đóng'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final qty = int.tryParse(qtyController.text.trim()) ?? 0;
                  if (qty <= 0) return;
                  final delta = isAdding ? qty : -qty;
                  final staffUid = ref.read(firebaseAuthProvider).currentUser?.uid ?? 'seller';

                  try {
                    await ref.read(sellerRepositoryProvider).adjustStock(
                          productId: item.productId,
                          deltaQuantity: delta,
                          reason: reasonController.text.trim(),
                          staffUid: staffUid,
                        );
                    if (ctx.mounted) Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Đã cập nhật tồn kho thành công!')),
                    );
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red),
                    );
                  }
                },
                child: const Text('Lưu thay đổi'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _openProductFormDialog(BuildContext context, WidgetRef ref, SellerStockItem? item) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _ProductFormDialog(item: item),
    );
  }
}

class _ProductFormDialog extends ConsumerStatefulWidget {
  const _ProductFormDialog({this.item});

  final SellerStockItem? item;

  @override
  ConsumerState<_ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends ConsumerState<_ProductFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _skuController;
  late final TextEditingController _priceController;
  late final TextEditingController _stockController;
  late final TextEditingController _descController;
  late final TextEditingController _imageController;

  String? _selectedCategory;
  late bool _isAvailable;
  bool _isSaving = false;

  // Key-value for specs
  final Map<String, TextEditingController> _specControllers = {};

  @override
  void initState() {
    super.initState();
    final p = widget.item;
    _nameController = TextEditingController(text: p?.productName ?? '');
    _skuController = TextEditingController(text: p?.sku ?? '');
    _priceController = TextEditingController(text: p != null ? p.price.toString() : '');
    _stockController = TextEditingController(text: p != null ? p.stockOnHand.toString() : '10');
    _descController = TextEditingController();
    _imageController = TextEditingController(text: p?.imageData ?? '');
    _selectedCategory = p?.categoryId;
    _isAvailable = p?.isAvailable ?? true;

    // Load existing specs if editing
    if (p != null) {
      ref.read(productSpecsProvider(p.productId)).whenData((specs) {
        for (final s in specs) {
          _specControllers[s.key] = TextEditingController(text: s.value);
        }
        if (mounted) setState(() {});
      });

      // Load full description
      ref.read(productProvider(p.productId)).whenData((prod) {
        if (prod?.description != null) {
          _descController.text = prod!.description!;
          if (mounted) setState(() {});
        }
      });
    } else {
      // Default initial spec keys
      _specControllers['ram'] = TextEditingController(text: '');
      _specControllers['rom'] = TextEditingController(text: '');
      _specControllers['screen'] = TextEditingController(text: '');
      _specControllers['battery'] = TextEditingController(text: '');
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _skuController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _descController.dispose();
    _imageController.dispose();
    for (final c in _specControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);
    final isNew = widget.item == null;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 760),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isNew ? 'Thêm Sản Phẩm Mới' : 'Chỉnh Sửa Sản Phẩm',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const Divider(height: 24),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Tên sản phẩm
                        TextFormField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            labelText: 'Tên sản phẩm *',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) => v == null || v.trim().isEmpty ? 'Vui lòng nhập tên sản phẩm' : null,
                        ),
                        const SizedBox(height: 16),

                        // SKU & Danh mục
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _skuController,
                                decoration: const InputDecoration(
                                  labelText: 'Mã SKU *',
                                  border: OutlineInputBorder(),
                                ),
                                validator: (v) => v == null || v.trim().isEmpty ? 'Nhập mã SKU' : null,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: categoriesAsync.when(
                                data: (categories) => DropdownButtonFormField<String>(
                                  value: _selectedCategory != null && categories.any((c) => c.id == _selectedCategory)
                                      ? _selectedCategory
                                      : null,
                                  decoration: const InputDecoration(
                                    labelText: 'Danh mục *',
                                    border: OutlineInputBorder(),
                                  ),
                                  items: categories
                                      .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                                      .toList(),
                                  onChanged: (val) => setState(() => _selectedCategory = val),
                                  validator: (v) => v == null ? 'Chọn danh mục' : null,
                                ),
                                loading: () => const LinearProgressIndicator(),
                                error: (_, __) => const Text('Lỗi tải danh mục'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Giá & Tồn kho
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _priceController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Giá bán (VNĐ) *',
                                  border: OutlineInputBorder(),
                                ),
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) return 'Nhập giá bán';
                                  final numVal = num.tryParse(v);
                                  if (numVal == null || numVal < 0) return 'Giá không hợp lệ';
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 16),
                            if (isNew)
                              Expanded(
                                child: TextFormField(
                                  controller: _stockController,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    labelText: 'Tồn kho ban đầu *',
                                    border: OutlineInputBorder(),
                                  ),
                                  validator: (v) {
                                    if (v == null || v.trim().isEmpty) return 'Nhập tồn kho';
                                    if (int.tryParse(v) == null) return 'Số không hợp lệ';
                                    return null;
                                  },
                                ),
                              )
                            else
                              Expanded(
                                child: SwitchListTile(
                                  title: const Text('Bật bán sản phẩm'),
                                  value: _isAvailable,
                                  onChanged: (val) => setState(() => _isAvailable = val),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Ảnh sản phẩm base64 preview
                        TextFormField(
                          controller: _imageController,
                          decoration: const InputDecoration(
                            labelText: 'Chuỗi ảnh Base64 (hoặc để trống)',
                            border: OutlineInputBorder(),
                            helperText: 'Dán chuỗi base64 JPEG nén để hiển thị trên app/web',
                          ),
                          maxLines: 2,
                          onChanged: (_) => setState(() {}),
                        ),
                        if (_imageController.text.trim().isNotEmpty) ...[
                          const SizedBox(height: 8),
                          SizedBox(
                            width: 80,
                            height: 80,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.memory(
                                base64Decode(_imageController.text.trim()),
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Center(child: Text('Ảnh lỗi')),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),

                        // Mô tả sản phẩm
                        TextFormField(
                          controller: _descController,
                          decoration: const InputDecoration(
                            labelText: 'Mô tả chi tiết (hỗ trợ Markdown)',
                            border: OutlineInputBorder(),
                          ),
                          maxLines: 4,
                        ),
                        const SizedBox(height: 20),

                        // Thông số kỹ thuật (Specs)
                        const Text(
                          'Thông số kỹ thuật (Specs)',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const SizedBox(height: 8),
                        ..._specControllers.entries.map((entry) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 140,
                                  child: Text(
                                    specKeyLabels[entry.key] ?? entry.key,
                                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                                  ),
                                ),
                                Expanded(
                                  child: TextFormField(
                                    controller: entry.value,
                                    decoration: InputDecoration(
                                      isDense: true,
                                      hintText: 'Nhập thông số ${entry.key}...',
                                      border: const OutlineInputBorder(),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: _isSaving ? null : () => Navigator.pop(context),
                      child: const Text('Hủy bỏ'),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.brand600,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      ),
                      onPressed: _isSaving ? null : _save,
                      child: _isSaving
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : Text(isNew ? 'Thêm mới' : 'Cập nhật'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      final staffUid = ref.read(firebaseAuthProvider).currentUser?.uid ?? 'seller';
      final specs = <String, String>{};
      for (final e in _specControllers.entries) {
        if (e.value.text.trim().isNotEmpty) {
          specs[e.key] = e.value.text.trim();
        }
      }

      await ref.read(sellerRepositoryProvider).saveProduct(
            productId: widget.item?.productId,
            name: _nameController.text.trim(),
            sku: _skuController.text.trim(),
            categoryId: _selectedCategory!,
            price: num.parse(_priceController.text.trim()),
            isAvailable: _isAvailable,
            description: _descController.text.trim(),
            imageData: _imageController.text.trim().isNotEmpty ? _imageController.text.trim() : null,
            specs: specs,
            initialStock: int.tryParse(_stockController.text.trim()) ?? 0,
            staffUid: staffUid,
          );

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã lưu sản phẩm thành công!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}
