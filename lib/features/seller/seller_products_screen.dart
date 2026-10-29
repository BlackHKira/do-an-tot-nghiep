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
import '../../models/category.dart';
import '../../models/product.dart';
import '../../repositories/seller_repository.dart';
import '../catalog/catalog_providers.dart';
import 'seller_providers.dart';

class SellerProductsScreen extends ConsumerStatefulWidget {
  const SellerProductsScreen({super.key});

  @override
  ConsumerState<SellerProductsScreen> createState() => _SellerProductsScreenState();
}

Uint8List? _safeBase64Decode(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  final trimmed = raw.trim();
  try {
    final clean = trimmed.contains(',') ? trimmed.split(',').last : trimmed;
    return base64Decode(clean.trim());
  } catch (_) {
    return null;
  }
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
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.brand600,
                              side: const BorderSide(color: AppColors.brand600),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            icon: const Icon(Icons.category_outlined, size: 19),
                            label: const Text(
                              'Quản lý danh mục',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            onPressed: () => _openCategoryManagerDialog(context),
                          ),
                          const SizedBox(width: 12),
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
    // URL tuyệt đối / đường dẫn tĩnh tương đối dùng Image.network; chỉ base64
    // (chuỗi dài) mới decode.
    final isRemote = trimmed.startsWith('http://') ||
        trimmed.startsWith('https://') ||
        (!trimmed.startsWith('data:image') && trimmed.length < 200);
    if (isRemote) {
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

    final bytes = _safeBase64Decode(trimmed);
    if (bytes != null && bytes.isNotEmpty) {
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
    }
    return placeholder;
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

  void _openCategoryManagerDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => const _CategoryManagerDialog(),
    );
  }
}

class _CategoryManagerDialog extends ConsumerStatefulWidget {
  const _CategoryManagerDialog();

  @override
  ConsumerState<_CategoryManagerDialog> createState() => _CategoryManagerDialogState();
}

class _CategoryManagerDialogState extends ConsumerState<_CategoryManagerDialog> {
  final _nameCtrl = TextEditingController();
  final _iconCtrl = TextEditingController(text: '📦');
  final _sortCtrl = TextEditingController(text: '10');
  String? _editingCategoryId;
  bool _isSaving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _iconCtrl.dispose();
    _sortCtrl.dispose();
    super.dispose();
  }

  void _startEdit(Category cat) {
    setState(() {
      _editingCategoryId = cat.id;
      _nameCtrl.text = cat.name;
      _iconCtrl.text = cat.icon ?? '📦';
      _sortCtrl.text = cat.sortOrder.toString();
    });
  }

  void _resetForm() {
    setState(() {
      _editingCategoryId = null;
      _nameCtrl.clear();
      _iconCtrl.text = '📦';
      _sortCtrl.text = '10';
    });
  }

  Future<void> _saveCategory() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;

    setState(() => _isSaving = true);
    try {
      final uid = ref.read(firebaseAuthProvider).currentUser?.uid ?? 'seller';
      final sortOrder = int.tryParse(_sortCtrl.text.trim()) ?? 0;
      await ref.read(sellerRepositoryProvider).saveCategory(
            categoryId: _editingCategoryId,
            name: name,
            sortOrder: sortOrder,
            icon: _iconCtrl.text.trim(),
            staffUid: uid,
          );
      ref.invalidate(categoriesProvider);
      _resetForm();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đã lưu danh mục thành công!'),
            backgroundColor: Color(0xFF16A34A),
          ),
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

  Future<void> _deleteCategory(Category cat) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xác nhận xoá danh mục'),
        content: Text('Bạn có chắc muốn xoá danh mục "${cat.name}" không?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Huỷ')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xoá'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      final uid = ref.read(firebaseAuthProvider).currentUser?.uid ?? 'seller';
      await ref.read(sellerRepositoryProvider).deleteCategory(
            categoryId: cat.id,
            categoryName: cat.name,
            staffUid: uid,
          );
      ref.invalidate(categoriesProvider);
      if (_editingCategoryId == cat.id) _resetForm();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Đã xoá danh mục "${cat.name}"')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi xoá danh mục: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 680),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Quản lý Danh mục sản phẩm',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _editingCategoryId == null
                          ? 'Thêm danh mục mới'
                          : 'Đang chỉnh sửa danh mục (#$_editingCategoryId)',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        SizedBox(
                          width: 70,
                          child: TextField(
                            controller: _iconCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Icon',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _nameCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Tên danh mục *',
                              hintText: 'VD: Điện thoại, Laptop...',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 90,
                          child: TextField(
                            controller: _sortCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Thứ tự',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (_editingCategoryId != null)
                          TextButton(
                            onPressed: _resetForm,
                            child: const Text('Huỷ sửa'),
                          ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.brand600,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: _isSaving ? null : _saveCategory,
                          icon: Icon(
                            _editingCategoryId == null ? Icons.add : Icons.save_outlined,
                            size: 18,
                          ),
                          label: Text(_editingCategoryId == null ? 'Thêm danh mục' : 'Cập nhật'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Danh sách danh mục hiện tại',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: categoriesAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text('Lỗi tải danh mục: $e')),
                  data: (cats) {
                    if (cats.isEmpty) {
                      return const Center(child: Text('Chưa có danh mục nào.'));
                    }
                    return ListView.separated(
                      itemCount: cats.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (ctx, i) {
                        final c = cats[i];
                        return ListTile(
                          dense: true,
                          leading: Text(
                            c.icon?.isNotEmpty == true ? c.icon! : '📦',
                            style: const TextStyle(fontSize: 20),
                          ),
                          title: Text(
                            c.name,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text('ID: ${c.id} • Thứ tự: ${c.sortOrder}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Sửa danh mục',
                                icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.brand600),
                                onPressed: () => _startEdit(c),
                              ),
                              IconButton(
                                tooltip: 'Xoá danh mục',
                                icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                                onPressed: () => _deleteCategory(c),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OptionChoiceData {
  _OptionChoiceData({
    required String label,
    required double priceDiff,
    String? imageData,
  })  : labelController = TextEditingController(text: label),
        priceDiffController = TextEditingController(
          text: priceDiff != 0 ? formatThousands(priceDiff) : '0',
        ),
        imageController = TextEditingController(text: imageData ?? '');

  final TextEditingController labelController;
  final TextEditingController priceDiffController;
  final TextEditingController imageController;

  void dispose() {
    labelController.dispose();
    priceDiffController.dispose();
    imageController.dispose();
  }

  ProductOptionChoice toProductOptionChoice() {
    final clean = priceDiffController.text.trim().replaceAll('.', '');
    final diff = double.tryParse(clean) ?? 0.0;
    final img = imageController.text.trim();
    return ProductOptionChoice(
      label: labelController.text.trim(),
      priceDiff: diff,
      imageData: img.isNotEmpty ? img : null,
    );
  }
}

class _OptionGroupData {
  _OptionGroupData({
    required String name,
    List<_OptionChoiceData>? choices,
  })  : nameController = TextEditingController(text: name),
        choices = choices ?? [];

  final TextEditingController nameController;
  final List<_OptionChoiceData> choices;

  void dispose() {
    nameController.dispose();
    for (final c in choices) {
      c.dispose();
    }
  }

  ProductOption toProductOption() {
    return ProductOption(
      name: nameController.text.trim(),
      choices: choices
          .map((c) => c.toProductOptionChoice())
          .where((c) => c.label.isNotEmpty)
          .toList(),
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
  bool _isLoadingDetails = false;

  // Key-value for specs
  final Map<String, TextEditingController> _specControllers = {};
  final Set<String> _initialSpecKeys = {};
  final Set<String> _removedSpecKeys = {};

  // Variant options
  final List<_OptionGroupData> _optionGroups = [];

  @override
  void initState() {
    super.initState();
    final p = widget.item;
    _nameController = TextEditingController(text: p?.productName ?? '');
    _skuController = TextEditingController(text: p?.sku ?? '');
    _priceController = TextEditingController(
      text: p != null ? formatThousands(p.price) : '',
    );
    _stockController = TextEditingController(text: p != null ? p.stockOnHand.toString() : '10');
    _descController = TextEditingController();
    _imageController = TextEditingController(text: p?.imageData ?? '');
    _selectedCategory = p?.categoryId;
    _isAvailable = p?.isAvailable ?? true;

    // Khởi tạo các nhãn thông số tiêu chuẩn để người bán dễ nhập
    const standardKeys = ['ram', 'rom', 'screen', 'battery', 'chip', 'os'];
    for (final k in standardKeys) {
      _specControllers[k] = TextEditingController(text: '');
    }

    // Tải đầy đủ thông tin chi tiết (mô tả, biến thể, thông số kỹ thuật) nếu đang sửa
    if (p != null) {
      _loadProductDetails(p.productId);
    }
  }

  Future<void> _loadProductDetails(String productId) async {
    setState(() => _isLoadingDetails = true);
    try {
      // 1. Tải mô tả, ảnh và biến thể tuỳ chọn từ tài liệu sản phẩm
      final prod = await ref.read(productProvider(productId).future);
      if (prod != null && mounted) {
        if (prod.description != null && _descController.text.isEmpty) {
          _descController.text = prod.description!;
        }
        if (_imageController.text.isEmpty && prod.imageData != null) {
          _imageController.text = prod.imageData!;
        }
        if (prod.options.isNotEmpty && _optionGroups.isEmpty) {
          _optionGroups.clear();
          for (final opt in prod.options) {
            _optionGroups.add(_OptionGroupData(
              name: opt.name,
              choices: opt.choices
                  .map((c) => _OptionChoiceData(
                        label: c.label,
                        priceDiff: c.priceDiff,
                        imageData: c.imageData,
                      ))
                  .toList(),
            ));
          }
        }
      }

      // 2. Tải thông số kỹ thuật (specs) từ subcollection
      final specs = await ref.read(productSpecsProvider(productId).future);
      if (mounted) {
        for (final s in specs) {
          _initialSpecKeys.add(s.key);
          if (_specControllers.containsKey(s.key)) {
            _specControllers[s.key]!.text = s.value;
          } else {
            _specControllers[s.key] = TextEditingController(text: s.value);
          }
        }
      }
    } catch (e) {
      debugPrint('Lỗi tải thông tin chi tiết sản phẩm: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoadingDetails = false);
      }
    }
  }

  void _showAddCustomSpecDialog() {
    final keyCtrl = TextEditingController();
    final valCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Thêm thông số kỹ thuật mới'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: keyCtrl,
              decoration: const InputDecoration(
                labelText: 'Tên thông số (vd: CPU, GPU, Tản nhiệt, Cổng kết nối)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: valCtrl,
              decoration: const InputDecoration(
                labelText: 'Giá trị thông số',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Huỷ')),
          ElevatedButton(
            onPressed: () {
              final k = keyCtrl.text.trim();
              final v = valCtrl.text.trim();
              if (k.isNotEmpty) {
                setState(() {
                  _removedSpecKeys.remove(k);
                  if (_specControllers.containsKey(k)) {
                    _specControllers[k]!.text = v;
                  } else {
                    _specControllers[k] = TextEditingController(text: v);
                  }
                });
                Navigator.pop(ctx);
              }
            },
            child: const Text('Thêm'),
          ),
        ],
      ),
    );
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
    for (final g in _optionGroups) {
      g.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);
    final isNew = widget.item == null;
    final previewBytes = _safeBase64Decode(_imageController.text);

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
                if (_isLoadingDetails) ...[
                  const SizedBox(height: 8),
                  const LinearProgressIndicator(),
                  const SizedBox(height: 8),
                ] else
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
                                inputFormatters: [
                                  const ThousandsSeparatorInputFormatter(allowNegative: false),
                                ],
                                decoration: const InputDecoration(
                                  labelText: 'Giá bán (VNĐ) *',
                                  hintText: 'VD: 25.000.000',
                                  border: OutlineInputBorder(),
                                ),
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) return 'Nhập giá bán';
                                  final clean = v.trim().replaceAll('.', '');
                                  final numVal = num.tryParse(clean);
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
                            labelText: 'Ảnh sản phẩm (URL hoặc Base64)',
                            border: OutlineInputBorder(),
                            helperText: 'Dán đường dẫn ảnh URL hoặc chuỗi base64 JPEG',
                          ),
                          maxLines: 2,
                          onChanged: (_) => setState(() {}),
                        ),
                        if (previewBytes != null && previewBytes.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          SizedBox(
                            width: 80,
                            height: 80,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.memory(
                                previewBytes,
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
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Thông số kỹ thuật (Specs)',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            TextButton.icon(
                              icon: const Icon(Icons.add, size: 16),
                              label: const Text('Thêm thông số khác'),
                              onPressed: _showAddCustomSpecDialog,
                            ),
                          ],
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
                                      hintText: 'Nhập thông số ${specKeyLabels[entry.key] ?? entry.key}...',
                                      border: const OutlineInputBorder(),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                IconButton(
                                  icon: const Icon(Icons.close, size: 18, color: Colors.grey),
                                  tooltip: 'Xoá thông số này',
                                  onPressed: () {
                                    setState(() {
                                      _removedSpecKeys.add(entry.key);
                                      entry.value.dispose();
                                      _specControllers.remove(entry.key);
                                    });
                                  },
                                ),
                              ],
                            ),
                          );
                        }),
                        const SizedBox(height: 20),
                        _buildOptionsSection(),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: (_isSaving || _isLoadingDetails) ? null : () => Navigator.pop(context),
                      child: const Text('Hủy bỏ'),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.brand600,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      ),
                      onPressed: (_isSaving || _isLoadingDetails) ? null : _save,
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

  Widget _buildOptionsSection() {
    final basePrice = num.tryParse(_priceController.text.trim().replaceAll('.', '')) ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Biến thể & Tuỳ chọn (Options)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            OutlinedButton.icon(
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Thêm nhóm tuỳ chọn'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.brand600,
                side: const BorderSide(color: AppColors.brand600),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              onPressed: () {
                setState(() {
                  _optionGroups.add(_OptionGroupData(
                    name: '',
                    choices: [
                      _OptionChoiceData(label: '', priceDiff: 0),
                    ],
                  ));
                });
              },
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Hướng dẫn giúp người bán hiểu rõ cách tạo nhóm biến thể độc lập
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFBFDBFE)),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.lightbulb_outline, size: 18, color: Color(0xFF2563EB)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  '💡 Mẹo cấu hình: Mỗi thuộc tính nên tạo thành một nhóm riêng biệt (vd: Nhóm 1 là Phiên bản / Dung lượng [128GB, 256GB], Nhóm 2 là Màu sắc [Xanh, Đỏ, Tím, Đen]). Khách hàng khi xem sản phẩm sẽ tự do bấm chọn kết hợp, giá và ảnh sẽ tự động cập nhật chính xác.',
                  style: TextStyle(fontSize: 12.5, color: Color(0xFF1E40AF), height: 1.4),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Nút thêm nhanh theo mẫu ngành hàng (Điện thoại, Laptop/PC, Đồng hồ)
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionChip(
              avatar: const Icon(Icons.smartphone, size: 15, color: Color(0xFF2563EB)),
              label: const Text('Mẫu ĐT (Phiên bản + Màu sắc)'),
              onPressed: () {
                setState(() {
                  _optionGroups.addAll([
                    _OptionGroupData(
                      name: 'Phiên bản',
                      choices: [
                        _OptionChoiceData(label: '128GB', priceDiff: 0),
                        _OptionChoiceData(label: '256GB', priceDiff: 2000000),
                        _OptionChoiceData(label: '512GB', priceDiff: 5000000),
                      ],
                    ),
                    _OptionGroupData(
                      name: 'Màu sắc',
                      choices: [
                        _OptionChoiceData(label: 'Trắng', priceDiff: 0),
                        _OptionChoiceData(label: 'Đen', priceDiff: 0),
                        _OptionChoiceData(label: 'Tím', priceDiff: 0),
                        _OptionChoiceData(label: 'Xanh', priceDiff: 0),
                      ],
                    ),
                  ]);
                });
              },
            ),
            ActionChip(
              avatar: const Icon(Icons.laptop_chromebook, size: 15, color: Color(0xFF16A34A)),
              label: const Text('Mẫu Laptop / PC (Cấu hình tùy chỉnh)'),
              onPressed: () {
                setState(() {
                  _optionGroups.addAll([
                    _OptionGroupData(
                      name: 'PHIÊN BẢN GPU',
                      choices: [
                        _OptionChoiceData(label: 'VGA 4GB RTX2050', priceDiff: -2000000),
                        _OptionChoiceData(label: 'VGA 6GB RTX3050', priceDiff: 0),
                        _OptionChoiceData(label: 'VGA 8GB RTX4060', priceDiff: 3000000),
                      ],
                    ),
                    _OptionGroupData(
                      name: 'BỘ VI XỬ LÝ',
                      choices: [
                        _OptionChoiceData(label: 'Ryzen 5', priceDiff: 0),
                        _OptionChoiceData(label: 'Ryzen 7', priceDiff: 1500000),
                        _OptionChoiceData(label: 'Core i7', priceDiff: 2500000),
                      ],
                    ),
                    _OptionGroupData(
                      name: 'RAM',
                      choices: [
                        _OptionChoiceData(label: '16GB', priceDiff: 0),
                        _OptionChoiceData(label: '32GB', priceDiff: 1500000),
                      ],
                    ),
                    _OptionGroupData(
                      name: 'Ổ CỨNG',
                      choices: [
                        _OptionChoiceData(label: '512GB SSD', priceDiff: 0),
                        _OptionChoiceData(label: '1TB SSD', priceDiff: 1200000),
                      ],
                    ),
                  ]);
                });
              },
            ),
            ActionChip(
              avatar: const Icon(Icons.watch, size: 15, color: Color(0xFFD97706)),
              label: const Text('Mẫu Đồng hồ (Dây đeo + Màu)'),
              onPressed: () {
                setState(() {
                  _optionGroups.addAll([
                    _OptionGroupData(
                      name: 'Phiên bản',
                      choices: [
                        _OptionChoiceData(label: '49 mm 5G Dây Ocean', priceDiff: 0),
                        _OptionChoiceData(label: '49 mm 5G Dây Alpine', priceDiff: 0),
                        _OptionChoiceData(label: '49 mm 5G Dây Trail', priceDiff: 0),
                        _OptionChoiceData(label: '49 mm 5G Dây Titan', priceDiff: 2500000),
                      ],
                    ),
                    _OptionGroupData(
                      name: 'Màu sắc',
                      choices: [
                        _OptionChoiceData(label: 'Viền Titan Đen / Dây Đen', priceDiff: 0),
                        _OptionChoiceData(label: 'Viền Titan Tự Nhiên / Dây Xám', priceDiff: 0),
                      ],
                    ),
                  ]);
                });
              },
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (_optionGroups.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: const Text(
              'Chưa có nhóm tuỳ chọn nào. Bấm nút Thêm nhóm tuỳ chọn hoặc chọn một trong các Mẫu ngành hàng phía trên để tạo nhanh.',
              style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
            ),
          )
        else
          for (int gIdx = 0; gIdx < _optionGroups.length; gIdx++) ...[
            _buildOptionGroupCard(_optionGroups[gIdx], gIdx, basePrice),
            const SizedBox(height: 12),
          ],
      ],
    );
  }

  Widget _buildOptionGroupCard(_OptionGroupData group, int groupIndex, num basePrice) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: group.nameController,
                  decoration: const InputDecoration(
                    isDense: true,
                    labelText: 'Tên nhóm tuỳ chọn (vd: Màu sắc, Dung lượng, Phiên bản, RAM...)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                tooltip: 'Xoá nhóm này',
                onPressed: () {
                  setState(() {
                    group.dispose();
                    _optionGroups.removeAt(groupIndex);
                  });
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Các giá trị lựa chọn trong nhóm này:',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
          ),
          const SizedBox(height: 6),
          for (int cIdx = 0; cIdx < group.choices.length; cIdx++) ...[
            Builder(
              builder: (ctx) {
                final choice = group.choices[cIdx];
                final cleanDiff = choice.priceDiffController.text.trim().replaceAll('.', '');
                final numDiff = double.tryParse(cleanDiff) ?? 0.0;
                final previewPrice = basePrice + numDiff;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 4,
                        child: TextFormField(
                          controller: choice.labelController,
                          decoration: const InputDecoration(
                            isDense: true,
                            labelText: 'Tên lựa chọn (vd: Tím, 128GB)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 4,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextFormField(
                              controller: choice.priceDiffController,
                              keyboardType: const TextInputType.numberWithOptions(signed: true),
                              inputFormatters: [
                                const ThousandsSeparatorInputFormatter(allowNegative: true),
                              ],
                              decoration: const InputDecoration(
                                isDense: true,
                                labelText: 'Chênh lệch (+/- đ)',
                                hintText: 'VD: 2.500.000',
                                border: OutlineInputBorder(),
                              ),
                              onChanged: (_) => setState(() {}),
                            ),
                            if (basePrice > 0)
                              Padding(
                                padding: const EdgeInsets.only(top: 2, left: 2),
                                child: Text(
                                  '= ${formatPrice(previewPrice)}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF16A34A),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 4,
                        child: TextFormField(
                          controller: choice.imageController,
                          decoration: const InputDecoration(
                            isDense: true,
                            labelText: 'Ảnh (URL/Base64)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline, color: Colors.red, size: 20),
                        tooltip: 'Xoá lựa chọn',
                        onPressed: () {
                          setState(() {
                            choice.dispose();
                            group.choices.removeAt(cIdx);
                          });
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Thêm giá trị lựa chọn'),
              onPressed: () {
                setState(() {
                  group.choices.add(_OptionChoiceData(label: '', priceDiff: 0));
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    // Kiểm tra các nhóm biến thể: nếu đã thêm lựa chọn thì bắt buộc phải có tên nhóm
    for (final g in _optionGroups) {
      if (g.nameController.text.trim().isEmpty &&
          g.choices.any((c) => c.labelController.text.trim().isNotEmpty)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Vui lòng nhập tên cho nhóm tuỳ chọn (vd: Màu sắc, RAM)!'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
    }

    setState(() => _isSaving = true);

    try {
      final currentUser = ref.read(firebaseAuthProvider).currentUser;
      final staffUid = currentUser?.uid ?? 'seller';

      final specs = <String, String>{};
      final removedSpecs = <String>{..._removedSpecKeys};
      for (final e in _specControllers.entries) {
        if (e.value.text.trim().isNotEmpty) {
          specs[e.key] = e.value.text.trim();
          removedSpecs.remove(e.key);
        } else if (_initialSpecKeys.contains(e.key)) {
          removedSpecs.add(e.key);
        }
      }

      final options = _optionGroups
          .map((g) => g.toProductOption())
          .where((o) => o.name.isNotEmpty && o.choices.isNotEmpty)
          .toList();

      final savedId = await ref.read(sellerRepositoryProvider).saveProduct(
            productId: widget.item?.productId,
            name: _nameController.text.trim(),
            sku: _skuController.text.trim(),
            categoryId: _selectedCategory!,
            price: num.parse(_priceController.text.trim().replaceAll('.', '')),
            isAvailable: _isAvailable,
            description: _descController.text.trim(),
            imageData: _imageController.text.trim().isNotEmpty ? _imageController.text.trim() : null,
            options: options,
            specs: specs,
            removedSpecKeys: removedSpecs,
            initialStock: int.tryParse(_stockController.text.trim()) ?? 0,
            staffUid: staffUid,
          );

      // Huỷ cache của các provider để dữ liệu mới cập nhật tức thì trên toàn app/web
      ref.invalidate(productProvider(savedId));
      ref.invalidate(productSpecsProvider(savedId));
      ref.invalidate(productImageProvider(savedId));
      ref.invalidate(productStockProvider(savedId));
      ref.invalidate(sellerProductsStreamProvider);
      ref.invalidate(filteredSellerProductsProvider);
      ref.invalidate(inventoryStreamProvider);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.item == null
                ? 'Đã thêm mới sản phẩm thành công!'
                : 'Đã cập nhật sản phẩm thành công!'),
            backgroundColor: const Color(0xFF16A34A),
          ),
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
