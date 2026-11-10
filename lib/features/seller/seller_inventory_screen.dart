// lib/features/seller/seller_inventory_screen.dart
// Màn hình Quản lý Tồn kho cho Người bán (Seller) — Danh sách tồn kho theo SKU, cảnh báo hết hàng/tồn thấp, điều chỉnh nhập xuất kho.

import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/csv_exporter.dart';
import '../../core/firebase_providers.dart';
import '../../core/format.dart';
import '../../core/image_cache_helper.dart';
import '../../core/theme.dart';
import '../../models/stock_movement.dart';
import '../../repositories/seller_repository.dart';
import '../catalog/catalog_providers.dart';
import 'seller_providers.dart';

class SellerInventoryScreen extends ConsumerStatefulWidget {
  const SellerInventoryScreen({super.key});

  @override
  ConsumerState<SellerInventoryScreen> createState() => _SellerInventoryScreenState();
}

Uint8List? _safeBase64Decode(String? raw) => Base64ImageCache.decode(raw);

class _SellerInventoryScreenState extends ConsumerState<SellerInventoryScreen> {
  int _activeTab = 0; // 0: Bảng tồn kho, 1: Lịch sử phiếu nhập xuất (stock_movements)
  int _currentPage = 1;
  static const int _pageSize = 20;
  // Bộ lọc nhanh khi bấm vào các thẻ thống kê: 'all' | 'in_stock' | 'reserved' | 'low_or_out'
  String _stockFilter = 'all';
  // Bộ lọc cho tab Lịch sử phiếu nhập xuất (stock_movements)
  String _movementTypeFilter = 'all';
  String _movementSearchQuery = '';
  int _movementPage = 1;
  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }

  void _toggleStockFilter(String filter) {
    setState(() {
      _stockFilter = (_stockFilter == filter) ? 'all' : filter;
      _currentPage = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(filteredSellerProductsProvider);
    final allProductsAsync = ref.watch(sellerProductsStreamProvider);
    final currentQuery = ref.watch(sellerProductSearchQueryProvider);
    final selectedCategory = ref.watch(sellerProductCategoryFilterProvider);
    final categoriesAsync = ref.watch(categoriesProvider);

    final isMobile = MediaQuery.sizeOf(context).width < 600;
    final horizontalPad = isMobile ? 14.0 : 24.0;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: CustomScrollView(
        slivers: [
          // Header & Overview Stats
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(horizontalPad, isMobile ? 16 : 24, horizontalPad, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 16,
                    runSpacing: 12,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Quản lý Tồn kho',
                            style: TextStyle(
                              fontSize: isMobile ? 20 : 24,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Theo dõi tồn thực tế, tồn đặt trước và lịch sử ghi phiếu nhập/xuất kho (stock_movements).',
                            style: TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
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
                        child: Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: [
                            ChoiceChip(
                              label: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.inventory_2_outlined, size: 16),
                                  SizedBox(width: 6),
                                  Text('Tồn kho mặt hàng', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                                ],
                              ),
                              selected: _activeTab == 0,
                              selectedColor: Colors.white,
                              backgroundColor: Colors.transparent,
                              onSelected: (_) => setState(() => _activeTab = 0),
                            ),
                            ChoiceChip(
                              label: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.receipt_long_rounded, size: 16),
                                  const SizedBox(width: 6),
                                  Text(
                                    isMobile
                                        ? 'Lịch sử nhập xuất'
                                        : 'Lịch sử phiếu nhập xuất (stock_movements)',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
                                  ),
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
                  const SizedBox(height: 16),

                  if (_activeTab == 0) ...[
                  // Overview Cards Row
                  allProductsAsync.when(
                    data: (items) {
                      final totalSkus = items.length;
                      final totalOnHand = items.fold<int>(0, (sum, i) => sum + i.stockOnHand);
                      final totalReserved = items.fold<int>(0, (sum, i) => sum + i.stockReserved);
                      final reservedSkuCount = items.where((i) => i.stockReserved > 0).length;
                      final totalOutOfStock = items.where((i) => i.isOutOfStock).length;
                      final totalLowStock = items.where((i) => i.isLowStock).length;

                      return LayoutBuilder(
                        builder: (context, constraints) {
                          final w = constraints.maxWidth;
                          final spacing = w < 640 ? 10.0 : 16.0;
                          final cardWidth = w < 860
                              ? (w - spacing) / 2
                              : (w - spacing * 3) / 4;
                          return Wrap(
                            spacing: spacing,
                            runSpacing: spacing,
                            children: [
                              _buildMetricCard(
                                title: 'Tổng mã hàng (SKU)',
                                value: '$totalSkus',
                                subtitle: 'Bấm để xem tất cả',
                                icon: Icons.category_rounded,
                                iconColor: const Color(0xFF2563EB),
                                bgColor: const Color(0xFFEFF6FF),
                                isSelected: _stockFilter == 'all',
                                width: cardWidth,
                                onTap: () => setState(() {
                                  _stockFilter = 'all';
                                  _currentPage = 1;
                                }),
                              ),
                              _buildMetricCard(
                                title: 'Tổng tồn trong kho',
                                value: '$totalOnHand',
                                subtitle: 'Bấm lọc SP đủ hàng',
                                icon: Icons.warehouse_rounded,
                                iconColor: const Color(0xFF16A34A),
                                bgColor: const Color(0xFFDCFCE7),
                                isSelected: _stockFilter == 'in_stock',
                                width: cardWidth,
                                onTap: () => _toggleStockFilter('in_stock'),
                              ),
                              _buildMetricCard(
                                title: 'Đang giữ chỗ (Đã đặt)',
                                value: '$totalReserved ($reservedSkuCount SP)',
                                subtitle: 'Bấm xem SP đang đặt',
                                icon: Icons.lock_clock_rounded,
                                iconColor: const Color(0xFFD97706),
                                bgColor: const Color(0xFFFEF3C7),
                                isSelected: _stockFilter == 'reserved',
                                width: cardWidth,
                                onTap: () => _toggleStockFilter('reserved'),
                              ),
                              _buildMetricCard(
                                title: 'Hết hàng / Sắp hết',
                                value: '$totalOutOfStock / $totalLowStock',
                                subtitle: 'Bấm xem SP cần nhập',
                                icon: Icons.warning_amber_rounded,
                                iconColor: const Color(0xFFDC2626),
                                bgColor: const Color(0xFFFEE2E2),
                                isSelected: _stockFilter == 'low_or_out',
                                width: cardWidth,
                                onTap: () => _toggleStockFilter('low_or_out'),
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
                    padding: EdgeInsets.all(isMobile ? 12 : 16),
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
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final searchField = TextField(
                          onChanged: (val) {
                            _searchDebounce?.cancel();
                            _searchDebounce = Timer(
                              const Duration(milliseconds: 250),
                              () {
                                if (!mounted) return;
                                setState(() => _currentPage = 1);
                                ref
                                    .read(sellerProductSearchQueryProvider
                                        .notifier)
                                    .state = val;
                              },
                            );
                          },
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
                        );

                        final categoryDropdown = categoriesAsync.when(
                          data: (categories) => DropdownButtonFormField<String?>(
                            value: selectedCategory,
                            isExpanded: true,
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
                        );

                        if (constraints.maxWidth < 560) {
                          return Column(
                            children: [
                              searchField,
                              const SizedBox(height: 10),
                              categoryDropdown,
                            ],
                          );
                        }

                        return Row(
                          children: [
                            Expanded(flex: 3, child: searchField),
                            const SizedBox(width: 16),
                            Expanded(flex: 2, child: categoryDropdown),
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Thanh công cụ thao tác nhanh: Bù hàng sắp hết 1-click, Nhập CSV/Excel, Xuất báo cáo CSV
                  allProductsAsync.when(
                    data: (allItems) {
                      final lowOrOutItems = allItems
                          .where((i) => i.isOutOfStock || i.isLowStock)
                          .toList();
                      return Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            children: [
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFEA580C),
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 11,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                icon: const Icon(Icons.bolt_rounded, size: 18),
                                label: Text(
                                  'Bù nhanh SP sắp hết (${lowOrOutItems.length})',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                                onPressed: () => _openAutoRestockDialog(
                                  context,
                                  ref,
                                  lowOrOutItems,
                                ),
                              ),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.brand600,
                                  side: const BorderSide(color: Color(0xFFBFDBFE)),
                                  backgroundColor: const Color(0xFFEFF6FF),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 11,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                icon: const Icon(Icons.upload_file_rounded, size: 18),
                                label: const Text(
                                  'Nhập kho từ Excel / CSV',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                                onPressed: () => _openCsvImportDialog(
                                  context,
                                  ref,
                                  allItems,
                                ),
                              ),
                            ],
                          ),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF15803D),
                              side: const BorderSide(color: Color(0xFF86EFAC)),
                              backgroundColor: const Color(0xFFF0FDF4),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 11,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            icon: const Icon(Icons.download_rounded, size: 18),
                            label: const Text(
                              'Xuất báo cáo Tồn kho (.CSV)',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            onPressed: () {
                              final currentFiltered =
                                  (productsAsync.value ?? allItems).where((item) {
                                switch (_stockFilter) {
                                  case 'reserved':
                                    return item.stockReserved > 0;
                                  case 'low_or_out':
                                    return item.isOutOfStock || item.isLowStock;
                                  case 'in_stock':
                                    return !item.isOutOfStock && !item.isLowStock;
                                  default:
                                    return true;
                                }
                              }).toList();
                              _exportInventoryCsv(context, currentFiltered);
                            },
                          ),
                        ],
                      );
                    },
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                  ),
                  ], // end if (_activeTab == 0)
                ],
              ),
            ),
          ),

          // Inventory Table
          if (_activeTab == 0)
          productsAsync.when(
            data: (rawProducts) {
              final products = rawProducts.where((item) {
                switch (_stockFilter) {
                  case 'reserved':
                    return item.stockReserved > 0;
                  case 'low_or_out':
                    return item.isOutOfStock || item.isLowStock;
                  case 'in_stock':
                    return !item.isOutOfStock && !item.isLowStock;
                  default:
                    return true;
                }
              }).toList();

              if (products.isEmpty) {
                return SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.inventory_2_outlined, size: 64, color: Color(0xFFCBD5E1)),
                        const SizedBox(height: 16),
                        Text(
                          _stockFilter == 'reserved'
                              ? 'Hiện chưa có sản phẩm nào đang giữ chỗ (đã đặt)'
                              : _stockFilter == 'low_or_out'
                                  ? 'Tuyệt vời! Không có sản phẩm nào bị hết hàng hoặc sắp hết'
                                  : 'Không có sản phẩm nào phù hợp',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
                        ),
                        if (_stockFilter != 'all') ...[
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: () => setState(() {
                              _stockFilter = 'all';
                              _currentPage = 1;
                            }),
                            icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                            label: const Text('Bỏ lọc — Hiển thị tất cả sản phẩm'),
                          ),
                        ],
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
                          final tableWidget = SizedBox(
                            width: isScrollable ? minTableWidth : constraints.maxWidth,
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
    final allProducts = ref.watch(sellerProductsStreamProvider).value ?? const <SellerStockItem>[];
    final productMap = <String, SellerStockItem>{
      for (final p in allProducts) p.productId: p,
    };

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

        final qLower = _movementSearchQuery.trim().toLowerCase();
        final qNorm = normalizeSearch(_movementSearchQuery);

        final filteredMovements = movements.where((m) {
          // Lọc theo loại phiếu
          switch (_movementTypeFilter) {
            case 'purchase':
              if (m.type != 'purchase') return false;
              break;
            case 'sale':
              if (m.type != 'sale_online' && m.type != 'order_confirm') return false;
              break;
            case 'reserve':
              if (m.type != 'reserve' && m.type != 'release') return false;
              break;
            case 'return':
              if (m.type != 'return') return false;
              break;
            case 'adjustment':
              if (m.type != 'adjustment' && m.type != 'audit_override') return false;
              break;
          }

          if (qLower.isNotEmpty) {
            final prod = productMap[m.productId];
            final prodName = prod?.productName ?? '';
            final prodSku = prod?.sku ?? '';
            final matchId = m.productId.toLowerCase().contains(qLower);
            final matchSku = prodSku.toLowerCase().contains(qLower);
            final matchName = prodName.toLowerCase().contains(qLower) ||
                (qNorm.isNotEmpty && normalizeSearch(prodName).contains(qNorm));
            final matchReason = m.reason.toLowerCase().contains(qLower) ||
                (qNorm.isNotEmpty && normalizeSearch(m.reason).contains(qNorm));
            final matchActor = m.actorId.toLowerCase().contains(qLower);
            if (!matchId && !matchSku && !matchName && !matchReason && !matchActor) {
              return false;
            }
          }
          return true;
        }).toList();

        final totalItems = filteredMovements.length;
        final totalPages = totalItems == 0 ? 1 : (totalItems / _pageSize).ceil();
        final safePage = _movementPage.clamp(1, totalPages);
        final startIndex = (safePage - 1) * _pageSize;
        final endIndex = (startIndex + _pageSize) > totalItems ? totalItems : (startIndex + _pageSize);
        final pagedMovements = totalItems == 0
            ? const <StockMovement>[]
            : filteredMovements.sublist(startIndex, endIndex);

        return SliverPadding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Thanh công cụ: Tìm kiếm + Lọc loại phiếu + Nút Xuất Excel (.CSV)
                Container(
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.only(bottom: 16),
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              onChanged: (val) {
                                _searchDebounce?.cancel();
                                _searchDebounce = Timer(
                                  const Duration(milliseconds: 250),
                                  () {
                                    if (!mounted) return;
                                    setState(() {
                                      _movementSearchQuery = val;
                                      _movementPage = 1;
                                    });
                                  },
                                );
                              },
                              decoration: InputDecoration(
                                hintText: 'Tìm theo tên sản phẩm, mã SKU, mã SP, lý do ghi chú...',
                                hintStyle: const TextStyle(fontSize: 13.5, color: Color(0xFF94A3B8)),
                                prefixIcon: const Icon(Icons.search, color: Color(0xFF94A3B8)),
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
                          const SizedBox(width: 12),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF15803D),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            icon: const Icon(Icons.download_rounded, size: 18),
                            label: Text(
                              'Xuất Excel / CSV (${filteredMovements.length} phiếu)',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            onPressed: filteredMovements.isEmpty
                                ? null
                                : () => _exportMovementsCsv(
                                      context,
                                      filteredMovements,
                                      productMap,
                                    ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _buildMovementFilterChip('all', 'Tất cả (${movements.length})'),
                          _buildMovementFilterChip('purchase', 'Nhập kho (+)'),
                          _buildMovementFilterChip('sale', 'Xuất bán đơn hàng'),
                          _buildMovementFilterChip('reserve', 'Giữ chỗ / Huỷ giữ chỗ'),
                          _buildMovementFilterChip('return', 'Hoàn trả kho'),
                          _buildMovementFilterChip('adjustment', 'Điều chỉnh / Kiểm kê'),
                        ],
                      ),
                    ],
                  ),
                ),

                Container(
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
                        if (pagedMovements.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(36),
                            child: Center(
                              child: Text(
                                'Không tìm thấy phiếu nhập/xuất nào khớp với bộ lọc.',
                                style: TextStyle(color: Color(0xFF64748B), fontSize: 14),
                              ),
                            ),
                          )
                        else
                          LayoutBuilder(
                            builder: (context, constraints) {
                              const minTableWidth = 960.0;
                              final isScrollable = constraints.maxWidth < minTableWidth;
                              final table = SizedBox(
                                width: isScrollable ? minTableWidth : constraints.maxWidth,
                                child: Table(
                                  defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                                  columnWidths: const {
                                    0: FlexColumnWidth(1.6), // Thời gian
                                    1: FlexColumnWidth(2.7), // Mặt hàng & SKU
                                    2: FlexColumnWidth(1.5), // Loại phiếu
                                    3: FlexColumnWidth(1.1), // Biến động
                                    4: FlexColumnWidth(2.6), // Lý do
                                    5: FlexColumnWidth(1.4), // Người tạo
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
                                        Padding(padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12), child: Text('Sản phẩm / Mã SKU', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155)))),
                                        Padding(padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12), child: Text('Loại phiếu', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155)))),
                                        Padding(padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12), child: Text('Biến động', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155)))),
                                        Padding(padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12), child: Text('Lý do / Ghi chú', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155)))),
                                        Padding(padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12), child: Text('Người tạo', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155)))),
                                      ],
                                    ),
                                    ...pagedMovements.map((m) {
                                      final dateStr = m.createdAt != null
                                          ? DateFormat('dd/MM/yyyy HH:mm:ss').format(m.createdAt!)
                                          : 'Vừa xong';
                                      final isPositive = m.quantity > 0;
                                      final prod = productMap[m.productId];
                                      final (badgeBg, badgeFg) = switch (m.type) {
                                        'purchase' || 'return' => (const Color(0xFFDCFCE7), const Color(0xFF15803D)),
                                        'reserve' || 'release' => (const Color(0xFFE0F2FE), const Color(0xFF0369A1)),
                                        'sale_online' || 'order_confirm' => (const Color(0xFFFEE2E2), const Color(0xFFB91C1C)),
                                        _ => (const Color(0xFFFEF3C7), const Color(0xFFB45309)),
                                      };

                                      return TableRow(
                                        children: [
                                          Padding(
                                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                            child: Text(dateStr, style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569))),
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  prod?.productName ?? m.productId,
                                                  maxLines: 2,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w600,
                                                    color: Color(0xFF0F172A),
                                                  ),
                                                ),
                                                const SizedBox(height: 3),
                                                Row(
                                                  children: [
                                                    if (prod != null && prod.sku.isNotEmpty)
                                                      Container(
                                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                                        margin: const EdgeInsets.only(right: 6),
                                                        decoration: BoxDecoration(
                                                          color: const Color(0xFFF1F5F9),
                                                          borderRadius: BorderRadius.circular(4),
                                                          border: Border.all(color: const Color(0xFFE2E8F0)),
                                                        ),
                                                        child: Text(
                                                          prod.sku,
                                                          style: const TextStyle(
                                                            fontSize: 11,
                                                            fontWeight: FontWeight.w600,
                                                            color: Color(0xFF475569),
                                                            fontFamily: 'monospace',
                                                          ),
                                                        ),
                                                      ),
                                                    Flexible(
                                                      child: Text(
                                                        'ID: ${m.productId}',
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                        style: const TextStyle(
                                                          fontSize: 11,
                                                          color: Color(0xFF94A3B8),
                                                          fontFamily: 'monospace',
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                            child: Align(
                                              alignment: Alignment.centerLeft,
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                decoration: BoxDecoration(
                                                  color: badgeBg,
                                                  borderRadius: BorderRadius.circular(4),
                                                ),
                                                child: Text(
                                                  m.typeLabel,
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.bold,
                                                    color: badgeFg,
                                                  ),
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
                                              m.actorId.length > 10 ? '${m.actorId.substring(0, 10)}...' : m.actorId,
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
                        if (totalItems > 0)
                          _buildPaginationBar(
                            totalItems: totalItems,
                            totalPages: totalPages,
                            currentPage: safePage,
                            startIndex: startIndex,
                            endIndex: endIndex,
                            onPageChanged: (p) => setState(() => _movementPage = p),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
      loading: () => const SliverFillRemaining(child: Center(child: CircularProgressIndicator())),
      error: (e, _) => SliverFillRemaining(child: Center(child: Text('Lỗi tải phiếu kho: $e', style: const TextStyle(color: Colors.red)))),
    );
  }

  Widget _buildMovementFilterChip(String value, String label) {
    final isSelected = _movementTypeFilter == value;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          color: isSelected ? AppColors.brand600 : const Color(0xFF475569),
        ),
      ),
      selected: isSelected,
      selectedColor: const Color(0xFFEFF6FF),
      backgroundColor: const Color(0xFFF8FAFC),
      side: BorderSide(
        color: isSelected ? AppColors.brand600 : const Color(0xFFE2E8F0),
      ),
      onSelected: (_) => setState(() {
        _movementTypeFilter = value;
        _movementPage = 1;
      }),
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
            cacheWidth: (size * 2).round(),
            gaplessPlayback: true,
            filterQuality: FilterQuality.medium,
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
            cacheWidth: bytes.length >= 256 ? (size * 2).round() : null,
            gaplessPlayback: true,
            filterQuality: FilterQuality.medium,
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
    String? subtitle,
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    bool isSelected = false,
    double width = 235,
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: width,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
            color: isSelected ? bgColor.withOpacity(0.35) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? iconColor : const Color(0xFFE2E8F0),
              width: isSelected ? 2 : 1,
            ),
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
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: isSelected ? iconColor : const Color(0xFF64748B),
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        isSelected ? '✓ Đang lọc danh sách' : subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: isSelected ? iconColor : const Color(0xFF94A3B8),
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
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
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [5, 10, 20, 50].map((preset) {
                      return ActionChip(
                        visualDensity: VisualDensity.compact,
                        label: Text('${isAdding ? '+' : '-'}$preset'),
                        onPressed: () => setState(() => qtyController.text = '$preset'),
                      );
                    }).toList(),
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

  /// Xuất danh sách tồn kho hiện tại ra file CSV (mở được trực tiếp bằng Excel)
  Future<void> _exportInventoryCsv(
    BuildContext context,
    List<SellerStockItem> items,
  ) async {
    final nowStr = DateFormat('ddMMyyyy_HHmm').format(DateTime.now());
    final filename = 'bao_cao_ton_kho_$nowStr.csv';

    final headers = [
      'Mã SKU',
      'Tên sản phẩm',
      'Danh mục',
      'Giá bán (VNĐ)',
      'Tồn thực tế (On-hand)',
      'Đang giữ chỗ (Reserved)',
      'Khả dụng bán (Available)',
      'Tình trạng kho',
    ];

    final rows = items.map((i) {
      final status = i.isOutOfStock
          ? 'Hết hàng'
          : (i.isLowStock ? 'Sắp hết' : 'Đủ hàng');
      return [
        i.sku,
        i.productName,
        i.categoryId,
        '${i.price.round()}',
        '${i.stockOnHand}',
        '${i.stockReserved}',
        '${i.stockAvailable}',
        status,
      ];
    }).toList();

    final downloaded = await CsvExporter.exportCsv(
      filename: filename,
      headers: headers,
      rows: rows,
    );

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          downloaded
              ? 'Đã tải xuống báo cáo "$filename" (${items.length} mặt hàng)!'
              : 'Đã sao chép dữ liệu CSV (${items.length} mặt hàng) vào bộ nhớ tạm!',
        ),
        backgroundColor: const Color(0xFF15803D),
      ),
    );
  }

  /// Xuất lịch sử phiếu nhập/xuất kho (stock_movements) ra file CSV (mở bằng Excel)
  Future<void> _exportMovementsCsv(
    BuildContext context,
    List<StockMovement> movements,
    Map<String, SellerStockItem> productMap,
  ) async {
    final nowStr = DateFormat('ddMMyyyy_HHmm').format(DateTime.now());
    final filename = 'lich_su_nhap_xuat_kho_$nowStr.csv';

    final headers = [
      'Thời gian',
      'Mã SKU',
      'Tên sản phẩm',
      'Mã định danh SP',
      'Loại phiếu',
      'Biến động số lượng',
      'Lý do / Ghi chú',
      'Người tạo (Actor UID)',
    ];

    final rows = movements.map((m) {
      final dateStr = m.createdAt != null
          ? DateFormat('dd/MM/yyyy HH:mm:ss').format(m.createdAt!)
          : 'Vừa xong';
      final prod = productMap[m.productId];
      final sign = m.quantity > 0 ? '+' : '';
      return [
        dateStr,
        prod?.sku ?? '',
        prod?.productName ?? m.productId,
        m.productId,
        m.typeLabel,
        '$sign${m.quantity}',
        m.reason,
        m.actorId,
      ];
    }).toList();

    final downloaded = await CsvExporter.exportCsv(
      filename: filename,
      headers: headers,
      rows: rows,
    );

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          downloaded
              ? 'Đã xuất file "$filename" (${movements.length} phiếu kho) thành công!'
              : 'Đã sao chép ${movements.length} phiếu kho (CSV) vào bộ nhớ tạm!',
        ),
        backgroundColor: const Color(0xFF15803D),
      ),
    );
  }

  /// Hộp thoại 1-Click Bù nhanh toàn bộ sản phẩm Hết hàng / Sắp hết hàng (<= 5)
  void _openAutoRestockDialog(
    BuildContext context,
    WidgetRef ref,
    List<SellerStockItem> lowOrOutItems,
  ) {
    if (lowOrOutItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tất cả mặt hàng trong kho đều đang đủ hàng (> 5)!'),
          backgroundColor: Color(0xFF16A34A),
        ),
      );
      return;
    }

    // mode = 'target' (bù lên mức tồn an toàn) hoặc 'fixed' (cộng thêm cố định)
    String mode = 'target';
    final amountController = TextEditingController(text: '20');
    final reasonController = TextEditingController(
      text: 'Nhập bổ sung tự động mặt hàng chạm ngưỡng cảnh báo tồn kho',
    );
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final inputVal = int.tryParse(amountController.text.trim()) ?? 20;
          final safeVal = inputVal <= 0 ? 20 : inputVal;

          final planned = <({SellerStockItem item, int addQty})>[];
          for (final item in lowOrOutItems) {
            final add = mode == 'target'
                ? (safeVal - item.stockAvailable)
                : safeVal;
            if (add > 0) {
              planned.add((item: item, addQty: add));
            }
          }

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            title: Row(
              children: [
                const Icon(Icons.bolt_rounded, color: Color(0xFFEA580C), size: 24),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Bù nhanh ${lowOrOutItems.length} sản phẩm hết / sắp hết',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: 560,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Phương thức bổ sung tồn kho hàng loạt:',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Nâng lên định mức an toàn (VD: đủ 20 cái/mã)'),
                        selected: mode == 'target',
                        selectedColor: const Color(0xFFFFEDD5),
                        onSelected: (_) => setDialogState(() => mode = 'target'),
                      ),
                      ChoiceChip(
                        label: const Text('Cộng thêm số lượng cố định (+N cái/mã)'),
                        selected: mode == 'fixed',
                        selectedColor: const Color(0xFFDCFCE7),
                        onSelected: (_) => setDialogState(() => mode = 'fixed'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: amountController,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setDialogState(() {}),
                          decoration: InputDecoration(
                            isDense: true,
                            labelText: mode == 'target'
                                ? 'Định mức khả dụng mục tiêu *'
                                : 'Số lượng cộng thêm mỗi mã *',
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Wrap(
                        spacing: 6,
                        children: [10, 20, 30, 50].map((preset) {
                          return ActionChip(
                            visualDensity: VisualDensity.compact,
                            label: Text('$preset'),
                            onPressed: () => setDialogState(
                              () => amountController.text = '$preset',
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: reasonController,
                    decoration: const InputDecoration(
                      isDense: true,
                      labelText: 'Ghi chú phiếu nhập kho hàng loạt *',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Xem trước danh sách sẽ nhập (${planned.length} mã):',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF475569),
                    ),
                  ),
                  const SizedBox(height: 6),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 210),
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: planned.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (_, idx) {
                          final row = planned[idx];
                          return ListTile(
                            dense: true,
                            visualDensity: VisualDensity.compact,
                            title: Text(
                              row.item.productName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                            ),
                            subtitle: Text(
                              'SKU: ${row.item.sku} • Khả dụng hiện tại: ${row.item.stockAvailable}',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                            trailing: Text(
                              '+${row.addQty} → ${row.item.stockAvailable + row.addQty}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: Color(0xFF16A34A),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                child: const Text('Hủy'),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFEA580C),
                  foregroundColor: Colors.white,
                ),
                icon: isSubmitting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.check_circle_outline, size: 18),
                label: Text('Xác nhận nhập ${planned.length} mã'),
                onPressed: isSubmitting || planned.isEmpty
                    ? null
                    : () async {
                        setDialogState(() => isSubmitting = true);
                        final staffUid =
                            ref.read(firebaseAuthProvider).currentUser?.uid ?? 'seller';
                        try {
                          final count = await ref
                              .read(sellerRepositoryProvider)
                              .batchAdjustStock(
                                items: planned
                                    .map((p) => (
                                          productId: p.item.productId,
                                          deltaQuantity: p.addQty,
                                          customReason: null,
                                        ))
                                    .toList(),
                                defaultReason: reasonController.text.trim().isEmpty
                                    ? 'Bổ sung nhanh tồn kho định kỳ'
                                    : reasonController.text.trim(),
                                staffUid: staffUid,
                              );
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Đã nhập bổ sung thành công $count sản phẩm!'),
                                backgroundColor: const Color(0xFF16A34A),
                              ),
                            );
                          }
                        } catch (e) {
                          setDialogState(() => isSubmitting = false);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red),
                            );
                          }
                        }
                      },
              ),
            ],
          );
        },
      ),
    );
  }

  /// Hộp thoại Nhập kho hàng loạt từ Excel / CSV (dán các dòng `Mã_SKU, Số_lượng, Ghi_chú`)
  void _openCsvImportDialog(
    BuildContext context,
    WidgetRef ref,
    List<SellerStockItem> allItems,
  ) {
    final skuMap = <String, SellerStockItem>{};
    for (final item in allItems) {
      if (item.sku.trim().isNotEmpty) {
        skuMap[item.sku.trim().toLowerCase()] = item;
      }
      skuMap[item.productId.trim().toLowerCase()] = item;
    }

    final sampleItems = allItems.take(3).toList();
    final sampleLines = sampleItems
        .map((i) => '${i.sku.isNotEmpty ? i.sku : i.productId}, 15, Nhập lô hàng mới')
        .join('\n');

    final csvController = TextEditingController(text: sampleLines);
    final defaultReasonController = TextEditingController(
      text: 'Nhập kho theo bảng kê CSV/Excel',
    );
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final lines = csvController.text
              .split(RegExp(r'\r?\n'))
              .map((l) => l.trim())
              .where((l) => l.isNotEmpty)
              .toList();

          final matched = <({SellerStockItem item, int qty, String? note})>[];
          final unmatched = <String>[];

          for (final line in lines) {
            // Bỏ qua dòng tiêu đề nếu có
            if (line.toLowerCase().startsWith('mã sku') ||
                line.toLowerCase().startsWith('sku,')) {
              continue;
            }
            final parts = line.split(RegExp(r'[,;\t]')).map((s) => s.trim()).toList();
            if (parts.length < 2) {
              unmatched.add('$line (Thiếu cột số lượng)');
              continue;
            }
            final key = parts[0].replaceAll('"', '').trim().toLowerCase();
            final qty = int.tryParse(parts[1].replaceAll('"', '').trim());
            final note = parts.length >= 3 ? parts.sublist(2).join(', ') : null;

            final found = skuMap[key];
            if (found == null) {
              unmatched.add('${parts[0]} (Không tìm thấy SKU/ID)');
            } else if (qty == null || qty == 0) {
              unmatched.add('${parts[0]} (Số lượng "$parts[1]" không hợp lệ)');
            } else {
              matched.add((item: found, qty: qty, note: note));
            }
          }

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            title: const Row(
              children: [
                Icon(Icons.upload_file_rounded, color: AppColors.brand600, size: 24),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Nhập kho hàng loạt từ Excel / CSV',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: 580,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFBFDBFE)),
                      ),
                      child: const Text(
                        '💡 Hướng dẫn: Sao chép từ Excel hoặc nhập theo cú pháp mỗi dòng:\n'
                        'Mã_SKU, Số_lượng_nhập, Ghi_chú (tuỳ chọn) — chấp nhận dấu phẩy (,), chấm phẩy (;) hoặc Tab.',
                        style: TextStyle(fontSize: 12.5, color: Color(0xFF1E40AF), height: 1.4),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: csvController,
                      maxLines: 6,
                      onChanged: (_) => setDialogState(() {}),
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                      decoration: const InputDecoration(
                        labelText: 'Dữ liệu CSV / Excel (Mã SKU, Số lượng, Ghi chú)',
                        alignLabelWithHint: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: defaultReasonController,
                      decoration: const InputDecoration(
                        isDense: true,
                        labelText: 'Lý do mặc định (nếu dòng không ghi chú riêng)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '✓ Hợp lệ: ${matched.length} dòng',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF15803D),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (unmatched.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEE2E2),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '⚠ Lỗi/Không khớp: ${unmatched.length} dòng',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFB91C1C),
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (unmatched.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Dòng chưa khớp: ${unmatched.take(3).join(" | ")}',
                        style: const TextStyle(fontSize: 11.5, color: Color(0xFFB91C1C)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                child: const Text('Đóng'),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.brand600,
                  foregroundColor: Colors.white,
                ),
                icon: isSubmitting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.playlist_add_check_rounded, size: 18),
                label: Text('Nhập kho ${matched.length} dòng hợp lệ'),
                onPressed: isSubmitting || matched.isEmpty
                    ? null
                    : () async {
                        setDialogState(() => isSubmitting = true);
                        final staffUid =
                            ref.read(firebaseAuthProvider).currentUser?.uid ?? 'seller';
                        try {
                          final count = await ref
                              .read(sellerRepositoryProvider)
                              .batchAdjustStock(
                                items: matched
                                    .map((m) => (
                                          productId: m.item.productId,
                                          deltaQuantity: m.qty,
                                          customReason: m.note,
                                        ))
                                    .toList(),
                                defaultReason: defaultReasonController.text.trim().isEmpty
                                    ? 'Nhập kho từ CSV/Excel'
                                    : defaultReasonController.text.trim(),
                                staffUid: staffUid,
                              );
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Đã nhập kho hàng loạt thành công $count dòng!'),
                                backgroundColor: const Color(0xFF16A34A),
                              ),
                            );
                          }
                        } catch (e) {
                          setDialogState(() => isSubmitting = false);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red),
                            );
                          }
                        }
                      },
              ),
            ],
          );
        },
      ),
    );
  }
}
