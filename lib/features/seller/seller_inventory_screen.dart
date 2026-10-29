// lib/features/seller/seller_inventory_screen.dart
// Màn hình Quản lý Tồn kho cho Người bán (Seller) — Danh sách tồn kho theo SKU, cảnh báo hết hàng/tồn thấp, điều chỉnh nhập xuất kho.

import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/firebase_providers.dart';
import '../../core/theme.dart';
import '../../repositories/seller_repository.dart';
import '../catalog/catalog_providers.dart';
import 'seller_providers.dart';

class SellerInventoryScreen extends ConsumerStatefulWidget {
  const SellerInventoryScreen({super.key});

  @override
  ConsumerState<SellerInventoryScreen> createState() => _SellerInventoryScreenState();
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

class _SellerInventoryScreenState extends ConsumerState<SellerInventoryScreen> {
  int _activeTab = 0; // 0: Bảng tồn kho, 1: Lịch sử phiếu nhập xuất (stock_movements)
  int _currentPage = 1;
  static const int _pageSize = 20;

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(filteredSellerProductsProvider);
    final allProductsAsync = ref.watch(sellerProductsStreamProvider);
    final currentQuery = ref.watch(sellerProductSearchQueryProvider);
    final selectedCategory = ref.watch(sellerProductCategoryFilterProvider);
    final categoriesAsync = ref.watch(categoriesProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: CustomScrollView(
        slivers: [
          // Header & Overview Stats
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
                            'Quản lý Tồn kho',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Theo dõi tồn thực tế, tồn đặt trước và lịch sử ghi phiếu nhập/xuất kho (stock_movements).',
                            style: TextStyle(fontSize: 14, color: Color(0xFF64748B)),
                          ),
                        ],
                      ),
                      // Tab selector
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2E8F0),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ChoiceChip(
                              label: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.inventory_2_outlined, size: 16),
                                  SizedBox(width: 6),
                                  Text('Tồn kho mặt hàng', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                ],
                              ),
                              selected: _activeTab == 0,
                              selectedColor: Colors.white,
                              backgroundColor: Colors.transparent,
                              onSelected: (_) => setState(() => _activeTab = 0),
                            ),
                            const SizedBox(width: 4),
                            ChoiceChip(
                              label: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.receipt_long_rounded, size: 16),
                                  SizedBox(width: 6),
                                  Text('Lịch sử phiếu nhập xuất (stock_movements)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                ],
                              ),
                              selected: _activeTab == 1,
                              selectedColor: Colors.white,
                              backgroundColor: Colors.transparent,
                              onSelected: (_) => setState(() => _activeTab = 1),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  if (_activeTab == 0) ...[
                  // Overview Cards Row
                  allProductsAsync.when(
                    data: (items) {
                      final totalSkus = items.length;
                      final totalOnHand = items.fold<int>(0, (sum, i) => sum + i.stockOnHand);
                      final totalReserved = items.fold<int>(0, (sum, i) => sum + i.stockReserved);
                      final totalOutOfStock = items.where((i) => i.isOutOfStock).length;
                      final totalLowStock = items.where((i) => i.isLowStock).length;

                      return LayoutBuilder(
                        builder: (context, constraints) {
                          final isMobile = constraints.maxWidth < 600;
                          return Wrap(
                            spacing: 16,
                            runSpacing: 12,
                            children: [
                              _buildMetricCard(
                                title: 'Tổng mã hàng (SKU)',
                                value: '$totalSkus',
                                icon: Icons.category_rounded,
                                iconColor: const Color(0xFF2563EB),
                                bgColor: const Color(0xFFEFF6FF),
                              ),
                              _buildMetricCard(
                                title: 'Tổng tồn trong kho',
                                value: '$totalOnHand',
                                icon: Icons.warehouse_rounded,
                                iconColor: const Color(0xFF16A34A),
                                bgColor: const Color(0xFFDCFCE7),
                              ),
                              _buildMetricCard(
                                title: 'Đang giữ chỗ (Đã đặt)',
                                value: '$totalReserved',
                                icon: Icons.lock_clock_rounded,
                                iconColor: const Color(0xFFD97706),
                                bgColor: const Color(0xFFFEF3C7),
                              ),
                              _buildMetricCard(
                                title: 'Hết hàng / Sắp hết',
                                value: '$totalOutOfStock / $totalLowStock',
                                icon: Icons.warning_amber_rounded,
                                iconColor: const Color(0xFFDC2626),
                                bgColor: const Color(0xFFFEE2E2),
                              ),
                            ],
                          );
                        },
                      );
                    },
                    loading: () => const SizedBox(height: 80),
                    error: (_, __) => const SizedBox.shrink(),
                  ),
                  const SizedBox(height: 20),

                  // Filter & Search Box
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
                    child: Row(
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
                  ),
                  ], // end if (_activeTab == 0)
                ],
              ),
            ),
          ),

          // Inventory Table
          if (_activeTab == 0)
          productsAsync.when(
            data: (products) {
              if (products.isEmpty) {
                return SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.inventory_2_outlined, size: 64, color: Color(0xFFCBD5E1)),
                        SizedBox(height: 16),
                        Text(
                          'Không có sản phẩm nào phù hợp',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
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
                                0: FlexColumnWidth(3.2), // Mặt hàng
                                1: FlexColumnWidth(1.5), // Mã SKU
                                2: FlexColumnWidth(1.2), // Tồn thực tế
                                3: FlexColumnWidth(1.2), // Đang giữ chỗ
                                4: FlexColumnWidth(1.2), // Khả dụng bán
                                5: FlexColumnWidth(1.2), // Tình trạng
                                6: FlexColumnWidth(1.8), // Hành động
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
                                      child: Text('Mặt hàng', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155))),
                                    ),
                                    Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                      child: Text('Mã SKU', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155))),
                                    ),
                                    Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text('Tồn thực tế', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155))),
                                          Text('(On-hand)', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                                        ],
                                      ),
                                    ),
                                    Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text('Đang giữ chỗ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155))),
                                          Text('(Reserved)', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                                        ],
                                      ),
                                    ),
                                    Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text('Khả dụng bán', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155))),
                                          Text('(Available)', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                                        ],
                                      ),
                                    ),
                                    Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                      child: Text('Tình trạng', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155))),
                                    ),
                                    Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                      child: Text('Hành động', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155))),
                                    ),
                                  ],
                                ),
                                ...pagedProducts.map((item) {
                                  return TableRow(
                                    children: [
                                      // Mặt hàng (ảnh + tên)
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
                                      // Mã SKU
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
                                      // Tồn thực tế
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                        child: Text(
                                          '${item.stockOnHand}',
                                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: Color(0xFF1E293B)),
                                        ),
                                      ),
                                      // Đang giữ chỗ
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                        child: Text(
                                          '${item.stockReserved}',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14,
                                            color: item.stockReserved > 0 ? const Color(0xFFD97706) : const Color(0xFF64748B),
                                          ),
                                        ),
                                      ),
                                      // Khả dụng bán
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                        child: Text(
                                          '${item.stockAvailable}',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                            color: item.isOutOfStock
                                                ? const Color(0xFFDC2626)
                                                : (item.isLowStock ? const Color(0xFFD97706) : const Color(0xFF16A34A)),
                                          ),
                                        ),
                                      ),
                                      // Tình trạng
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                        child: Align(
                                          alignment: Alignment.centerLeft,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: item.isOutOfStock
                                                  ? const Color(0xFFFEE2E2)
                                                  : (item.isLowStock ? const Color(0xFFFEF3C7) : const Color(0xFFDCFCE7)),
                                              borderRadius: BorderRadius.circular(6),
                                              border: Border.all(
                                                color: item.isOutOfStock
                                                    ? const Color(0xFFFECACA)
                                                    : (item.isLowStock ? const Color(0xFFFDE68A) : const Color(0xFFBBF7D0)),
                                              ),
                                            ),
                                            child: Text(
                                              item.isOutOfStock
                                                  ? 'Hết hàng'
                                                  : (item.isLowStock ? 'Sắp hết' : 'Đủ hàng'),
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.bold,
                                                color: item.isOutOfStock
                                                    ? const Color(0xFFB91C1C)
                                                    : (item.isLowStock ? const Color(0xFFB45309) : const Color(0xFF15803D)),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      // Hành động
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                        child: ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(0xFFEFF6FF),
                                            foregroundColor: AppColors.brand600,
                                            elevation: 0,
                                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(8),
                                              side: const BorderSide(color: Color(0xFFBFDBFE)),
                                            ),
                                          ),
                                          icon: const Icon(Icons.edit_note_rounded, size: 18),
                                          label: const Text('Điều chỉnh kho', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                                          onPressed: () => _openStockAdjustmentDialog(context, ref, item),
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
                child: Text('Lỗi tải tồn kho: $err', style: const TextStyle(color: Colors.red)),
              ),
            ),
          )
          else
            _buildMovementsTable(ref),
        ],
      ),
    );
  }


  Widget _buildMovementsTable(WidgetRef ref) {
    final movementsAsync = ref.watch(stockMovementsStreamProvider);

    return movementsAsync.when(
      data: (movements) {
        if (movements.isEmpty) {
          return const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.history_rounded, size: 64, color: Color(0xFFCBD5E1)),
                  SizedBox(height: 16),
                  Text(
                    'Chưa có phiếu nhập/xuất kho nào',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF64748B)),
                  ),
                ],
              ),
            ),
          );
        }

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
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    const minTableWidth = 920.0;
                    final isScrollable = constraints.maxWidth < minTableWidth;
                    final table = ConstrainedBox(
                      constraints: BoxConstraints(
                        minWidth: isScrollable ? minTableWidth : constraints.maxWidth,
                      ),
                      child: Table(
                        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                        columnWidths: const {
                          0: FlexColumnWidth(1.8), // Thời gian
                          1: FlexColumnWidth(2.2), // Mã SP
                          2: FlexColumnWidth(1.6), // Loại phiếu
                          3: FlexColumnWidth(1.2), // Số lượng
                          4: FlexColumnWidth(2.8), // Lý do
                          5: FlexColumnWidth(1.6), // Người thực hiện
                        },
                        border: const TableBorder(
                          horizontalInside: BorderSide(color: Color(0xFFE2E8F0), width: 1),
                          verticalInside: BorderSide(color: Color(0xFFF1F5F9), width: 1),
                        ),
                        children: [
                          TableRow(
                            decoration: const BoxDecoration(color: Color(0xFFF1F5F9)),
                            children: const [
                              Padding(padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12), child: Text('Thời gian', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155)))),
                              Padding(padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12), child: Text('Mã Sản phẩm', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155)))),
                              Padding(padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12), child: Text('Loại phiếu', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155)))),
                              Padding(padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12), child: Text('Biến động', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155)))),
                              Padding(padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12), child: Text('Lý do / Ghi chú', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155)))),
                              Padding(padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12), child: Text('Người tạo', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155)))),
                            ],
                          ),
                          ...movements.map((m) {
                            final dateStr = m.createdAt != null
                                ? DateFormat('dd/MM/yyyy HH:mm:ss').format(m.createdAt!)
                                : 'Vừa xong';
                            final isPositive = m.quantity > 0;
                            return TableRow(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                  child: Text(dateStr, style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569))),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                  child: Text(m.productId, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF0F172A), fontFamily: 'monospace')),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: isPositive ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      m.typeLabel,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.bold,
                                        color: isPositive ? const Color(0xFF15803D) : const Color(0xFFB45309),
                                      ),
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                  child: Text(
                                    '${isPositive ? "+" : ""}${m.quantity}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: isPositive ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                  child: Text(m.reason.isNotEmpty ? m.reason : 'Không có ghi chú', style: const TextStyle(fontSize: 12.5, color: Color(0xFF334155))),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                  child: Text(
                                    m.actorId.length > 8 ? '${m.actorId.substring(0, 8)}...' : m.actorId,
                                    style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontFamily: 'monospace'),
                                  ),
                                ),
                              ],
                            );
                          }),
                        ],
                      ),
                    );

                    return isScrollable
                        ? SingleChildScrollView(scrollDirection: Axis.horizontal, child: table)
                        : table;
                  },
                ),
              ),
            ),
          ),
        );
      },
      loading: () => const SliverFillRemaining(child: Center(child: CircularProgressIndicator())),
      error: (e, _) => SliverFillRemaining(child: Center(child: Text('Lỗi tải phiếu kho: $e', style: const TextStyle(color: Colors.red)))),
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
    // Ảnh có thể là URL tuyệt đối, đường dẫn tĩnh tương đối (assets/products/...)
    // hoặc base64 (chuỗi dài) — chỉ base64 mới cần decode.
    final isRemote = trimmed.startsWith('http://') ||
        trimmed.startsWith('https://') ||
        (!trimmed.startsWith('data:image') && trimmed.length < 200);
    if (isRemote) {      return ClipRRect(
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

  Widget _buildMetricCard({
    required String title,
    required String value,
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
  }) {
    return Container(
      width: 220,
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
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openStockAdjustmentDialog(BuildContext context, WidgetRef ref, SellerStockItem item) {
    final qtyController = TextEditingController(text: '10');
    final reasonController = TextEditingController(text: 'Nhập lô hàng mới');
    bool isAdding = true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            title: Text('Điều chỉnh kho: ${item.productName}'),
            content: SizedBox(
              width: 440,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Column(
                          children: [
                            const Text('Tồn thực tế', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                            const SizedBox(height: 2),
                            Text('${item.stockOnHand}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          ],
                        ),
                        Column(
                          children: [
                            const Text('Đang giữ chỗ', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                            const SizedBox(height: 2),
                            Text('${item.stockReserved}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFFD97706))),
                          ],
                        ),
                        Column(
                          children: [
                            const Text('Khả dụng bán', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                            const SizedBox(height: 2),
                            Text('${item.stockAvailable}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF16A34A))),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text('Loại điều chỉnh', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      ChoiceChip(
                        label: const Text('Nhập kho (+)'),
                        selected: isAdding,
                        selectedColor: const Color(0xFFDCFCE7),
                        onSelected: (val) => setState(() => isAdding = true),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Xuất / Hao hụt (-)'),
                        selected: !isAdding,
                        selectedColor: const Color(0xFFFEE2E2),
                        onSelected: (val) => setState(() => isAdding = false),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: qtyController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: isAdding ? 'Số lượng nhập thêm *' : 'Số lượng giảm trừ *',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: reasonController,
                    decoration: const InputDecoration(
                      labelText: 'Lý do nhập/xuất kho *',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Hủy bỏ'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.brand600,
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  final qty = int.tryParse(qtyController.text.trim()) ?? 0;
                  if (qty <= 0) return;
                  final delta = isAdding ? qty : -qty;
                  final reason = reasonController.text.trim();
                  if (reason.isEmpty) return;

                  final staffUid = ref.read(firebaseAuthProvider).currentUser?.uid ?? 'seller';

                  try {
                    await ref.read(sellerRepositoryProvider).adjustStock(
                          productId: item.productId,
                          deltaQuantity: delta,
                          reason: reason,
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
}
