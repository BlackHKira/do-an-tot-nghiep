// lib/features/seller/seller_inventory_screen.dart
// Màn hình Quản lý Tồn kho & Lịch sử phiếu nhập/xuất kho (stock_movements) cho Người bán.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/csv_exporter.dart';
import '../../core/theme.dart';
import '../../core/widgets/app_product_image.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/category.dart';
import '../../repositories/seller_repository.dart';
import '../catalog/catalog_providers.dart';
import 'dialogs/seller_inventory_dialogs.dart';
import 'seller_providers.dart';
import 'widgets/seller_movements_tab.dart';
import 'widgets/seller_shared.dart';

class SellerInventoryScreen extends ConsumerStatefulWidget {
  const SellerInventoryScreen({super.key});

  @override
  ConsumerState<SellerInventoryScreen> createState() =>
      _SellerInventoryScreenState();
}

class _SellerInventoryScreenState extends ConsumerState<SellerInventoryScreen> {
  final _searchCtrl = TextEditingController();
  Timer? _searchDebounce;

  int _activeTab = 0; // 0: Tồn kho mặt hàng, 1: Lịch sử phiếu nhập xuất
  String _stockFilter = 'all'; // 'all' | 'in_stock' | 'reserved' | 'low_or_out'
  int _inventoryPage = 1;
  static const int _pageSize = 20;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _toggleStockFilter(String filter) => setState(() {
        _stockFilter = _stockFilter == filter ? 'all' : filter;
        _inventoryPage = 1;
      });

  bool _matchesStockFilter(SellerStockItem item) => switch (_stockFilter) {
        'in_stock' => !item.isOutOfStock && !item.isLowStock,
        'reserved' => item.stockReserved > 0,
        'low_or_out' => item.isOutOfStock || item.isLowStock,
        _ => true,
      };

  Future<void> _exportInventoryCsv(
    List<SellerStockItem> items,
    Map<String, String> catNames,
  ) async {
    final nowStr = DateFormat('ddMMyyyy_HHmm').format(DateTime.now());
    final filename = 'bao_cao_ton_kho_$nowStr.csv';
    final downloaded = await CsvExporter.exportCsv(
      filename: filename,
      headers: const [
        'Mã SKU',
        'Tên sản phẩm',
        'Danh mục',
        'Giá bán (VNĐ)',
        'Tồn thực tế (On-hand)',
        'Đang giữ chỗ (Reserved)',
        'Khả dụng bán (Available)',
        'Tình trạng kho',
      ],
      rows: items.map((i) {
        final status = i.isOutOfStock
            ? 'Hết hàng'
            : (i.isLowStock ? 'Sắp hết hàng' : 'Đủ hàng');
        return [
          i.sku.isNotEmpty ? i.sku : i.productId,
          i.productName,
          catNames[i.categoryId] ?? i.categoryId,
          i.price.toStringAsFixed(0),
          '${i.stockOnHand}',
          '${i.stockReserved}',
          '${i.stockAvailable}',
          status,
        ];
      }).toList(),
    );
    if (!mounted) return;
    AppFeedback.showSnackBar(
      context,
      downloaded
          ? 'Đã tải xuống báo cáo "$filename" (${items.length} mặt hàng)!'
          : 'Đã sao chép dữ liệu CSV (${items.length} mặt hàng) vào bộ nhớ tạm!',
      backgroundColor: const Color(0xFF15803D),
    );
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(sellerProductsStreamProvider);
    final categories = ref.watch(categoriesProvider).value ?? <Category>[];
    final catNames = {for (final c in categories) c.id: c.name};
    final selectedCat = ref.watch(sellerProductCategoryFilterProvider);
    final currentQuery = ref.watch(sellerProductSearchQueryProvider);

    if (_searchCtrl.text.isEmpty && currentQuery.isNotEmpty) {
      _searchCtrl.text = currentQuery;
    }

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isMobile = constraints.maxWidth < 760;
          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 16 : 28,
              vertical: isMobile ? 16 : 24,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1240),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(isMobile),
                    const SizedBox(height: 20),
                    if (_activeTab == 0)
                      _buildInventoryTab(
                        productsAsync: productsAsync,
                        categories: categories,
                        catNames: catNames,
                        selectedCat: selectedCat,
                        isMobile: isMobile,
                      )
                    else
                      SellerMovementsTab(
                        allItems: productsAsync.value ?? [],
                        isMobile: isMobile,
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader(bool isMobile) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isMobile ? 16 : 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
        boxShadow: AppTokens.cardShadows,
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'KÊNH NGƯỜI BÁN  ›  TỒN KHO & NHẬP XUẤT',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navyPrimary,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Quản lý Tồn kho',
                style: TextStyle(
                  fontSize: isMobile ? 21 : 25,
                  fontWeight: FontWeight.w800,
                  color: AppColors.onSurface,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Theo dõi tồn thực tế, tồn đặt trước và lịch sử ghi phiếu nhập/xuất kho (stock_movements).',
                style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                showCheckmark: false,
                avatar: Icon(
                  Icons.inventory_2_outlined,
                  size: 17,
                  color: _activeTab == 0 ? Colors.white : AppColors.onSurfaceVariant,
                ),
                label: Text(
                  'Tồn kho mặt hàng',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                    color: _activeTab == 0 ? Colors.white : AppColors.onSurfaceVariant,
                  ),
                ),
                selected: _activeTab == 0,
                backgroundColor: AppColors.surfaceLow,
                selectedColor: AppColors.navyPrimary,
                side: BorderSide(
                  color: _activeTab == 0 ? AppColors.navyPrimary : AppColors.line,
                ),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                onSelected: (_) => setState(() => _activeTab = 0),
              ),
              ChoiceChip(
                showCheckmark: false,
                avatar: Icon(
                  Icons.receipt_long_outlined,
                  size: 17,
                  color: _activeTab == 1 ? Colors.white : AppColors.onSurfaceVariant,
                ),
                label: Text(
                  isMobile
                      ? 'Lịch sử phiếu'
                      : 'Lịch sử phiếu nhập xuất (stock_movements)',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                    color: _activeTab == 1 ? Colors.white : AppColors.onSurfaceVariant,
                  ),
                ),
                selected: _activeTab == 1,
                backgroundColor: AppColors.surfaceLow,
                selectedColor: AppColors.navyPrimary,
                side: BorderSide(
                  color: _activeTab == 1 ? AppColors.navyPrimary : AppColors.line,
                ),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                onSelected: (_) => setState(() => _activeTab = 1),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInventoryTab({
    required AsyncValue<List<SellerStockItem>> productsAsync,
    required List<Category> categories,
    required Map<String, String> catNames,
    required String? selectedCat,
    required bool isMobile,
  }) {
    return productsAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(40),
        child: AppLoadingState(),
      ),
      error: (err, _) => AppErrorState(message: 'Lỗi tải tồn kho: $err'),
      data: (allItems) {
        final totalOnHand = allItems.fold<int>(0, (s, i) => s + i.stockOnHand);
        final totalReserved = allItems.fold<int>(0, (s, i) => s + i.stockReserved);
        final reservedSkuCount = allItems.where((i) => i.stockReserved > 0).length;
        final lowOrOutItems =
            allItems.where((i) => i.isOutOfStock || i.isLowStock).toList();
        final inStockCount = allItems.length - lowOrOutItems.length;

        final baseFiltered =
            ref.watch(filteredSellerProductsProvider).value ?? const <SellerStockItem>[];
        final filtered = baseFiltered.where(_matchesStockFilter).toList();
        final slice = AppPaginationBar.slice(
          filtered,
          page: _inventoryPage,
          pageSize: _pageSize,
        );

        final kpis = [
          (
            id: 'all',
            title: 'Tổng mã hàng (SKU)',
            value: '${allItems.length}',
            subtitle: 'Bấm để xem tất cả',
            icon: Icons.qr_code_2_rounded,
            color: AppColors.navyPrimary,
          ),
          (
            id: 'in_stock',
            title: 'Tổng tồn trong kho',
            value: '$totalOnHand ($inStockCount mã đủ)',
            subtitle: 'Bấm lọc SP đủ hàng',
            icon: Icons.warehouse_outlined,
            color: AppColors.emerald,
          ),
          (
            id: 'reserved',
            title: 'Đang giữ chỗ (Đã đặt)',
            value: '$totalReserved ($reservedSkuCount SP)',
            subtitle: 'Bấm xem SP đang đặt',
            icon: Icons.lock_clock_outlined,
            color: AppColors.amberWarn,
          ),
          (
            id: 'low_or_out',
            title: 'Hết hàng / Sắp hết',
            value: '${lowOrOutItems.length} mã',
            subtitle: 'Bấm xem SP cần nhập',
            icon: Icons.warning_amber_rounded,
            color: AppColors.crimson,
          ),
        ];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LayoutBuilder(
              builder: (context, kpiConstraints) {
                final cols = isMobile ? 2 : 4;
                const spacing = 12.0;
                final cardWidth =
                    ((kpiConstraints.maxWidth - spacing * (cols - 1)) / cols)
                        .floorToDouble();
                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: [
                    for (final k in kpis)
                      SizedBox(
                        width: cardWidth,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: _stockFilter == k.id
                                ? Border.all(color: k.color, width: 1.6)
                                : null,
                          ),
                          child: AppMetricCard(
                            title: k.title,
                            value: k.value,
                            subtitle: k.subtitle,
                            subtitleColor: k.color,
                            icon: k.icon,
                            color: k.color,
                            valueColor: const Color(0xFF0F172A),
                            onTap: () => _toggleStockFilter(k.id),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 16),
            _buildInventoryToolbar(
              categories: categories,
              selectedCat: selectedCat,
              allItems: allItems,
              lowOrOutItems: lowOrOutItems,
              filtered: filtered,
              catNames: catNames,
              isMobile: isMobile,
            ),
            const SizedBox(height: 16),
            if (slice.items.isEmpty)
              AppEmptyState(
                icon: Icons.inventory_2_outlined,
                title: 'Không có mặt hàng nào khớp bộ lọc',
                action: _stockFilter != 'all'
                    ? OutlinedButton.icon(
                        onPressed: () => setState(() {
                          _stockFilter = 'all';
                          _inventoryPage = 1;
                        }),
                        icon: const Icon(Icons.refresh_rounded, size: 17),
                        label: const Text('Bỏ lọc — Hiển thị tất cả sản phẩm'),
                      )
                    : null,
              )
            else if (isMobile)
              _buildMobileInventoryList(
                slice: slice,
                totalItems: filtered.length,
                catNames: catNames,
              )
            else
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.line),
                  boxShadow: AppTokens.cardShadows,
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    SellerResponsiveTable(
                      minWidth: 940,
                      columnWidths: const {
                        0: FlexColumnWidth(2.6),
                        1: FlexColumnWidth(1.2),
                        2: FlexColumnWidth(1.0),
                        3: FlexColumnWidth(1.0),
                        4: FlexColumnWidth(1.0),
                        5: FlexColumnWidth(1.3),
                        6: FixedColumnWidth(156),
                      },
                      rows: [
                        TableRow(
                          decoration: const BoxDecoration(
                            color: AppColors.surfaceLow,
                            border: Border(bottom: BorderSide(color: AppColors.line)),
                          ),
                          children: [
                            sellerTableHeaderCell('Mặt hàng'),
                            sellerTableHeaderCell('Mã SKU'),
                            sellerTableHeaderCell('Tồn thực tế', subtitle: '(On-hand)'),
                            sellerTableHeaderCell('Đang giữ chỗ', subtitle: '(Reserved)'),
                            sellerTableHeaderCell('Khả dụng bán', subtitle: '(Available)'),
                            sellerTableHeaderCell('Tình trạng'),
                            sellerTableHeaderCell('Hành động', alignCenter: true),
                          ],
                        ),
                        for (final item in slice.items)
                          _buildInventoryRow(item, catNames[item.categoryId] ?? ''),
                      ],
                    ),
                    _buildInventoryPagination(slice, filtered.length),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildInventoryToolbar({
    required List<Category> categories,
    required String? selectedCat,
    required List<SellerStockItem> allItems,
    required List<SellerStockItem> lowOrOutItems,
    required List<SellerStockItem> filtered,
    required Map<String, String> catNames,
    required bool isMobile,
  }) {
    final searchField = TextField(
      controller: _searchCtrl,
      onChanged: (val) {
        _searchDebounce?.cancel();
        _searchDebounce = Timer(const Duration(milliseconds: 250), () {
          if (!mounted) return;
          ref.read(sellerProductSearchQueryProvider.notifier).set(val);
          setState(() => _inventoryPage = 1);
        });
      },
      decoration: InputDecoration(
        hintText: 'Tìm theo tên sản phẩm hoặc mã SKU...',
        prefixIcon: const Icon(Icons.search, color: AppColors.navyPrimary),
        suffixIcon: _searchCtrl.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear, size: 18),
                onPressed: () {
                  _searchCtrl.clear();
                  ref.read(sellerProductSearchQueryProvider.notifier).set('');
                  setState(() => _inventoryPage = 1);
                },
              )
            : null,
        isDense: true,
        filled: true,
        fillColor: AppColors.surfaceLow,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.line),
        ),
      ),
    );

    final categoryDropdown = DropdownButtonFormField<String?>(
      value: categories.any((c) => c.id == selectedCat) ? selectedCat : null,
      isExpanded: true,
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: AppColors.surfaceLow,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
      hint: const Text('Tất cả danh mục', style: TextStyle(fontSize: 14)),
      items: [
        const DropdownMenuItem<String?>(
          value: null,
          child: Text('Tất cả danh mục', style: TextStyle(fontSize: 14)),
        ),
        for (final c in categories)
          DropdownMenuItem<String?>(
            value: c.id,
            child: Text(c.name, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (val) {
        ref.read(sellerProductCategoryFilterProvider.notifier).set(val);
        setState(() => _inventoryPage = 1);
      },
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
        boxShadow: AppTokens.cardShadows,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isMobile) ...[
            searchField,
            const SizedBox(height: 10),
            categoryDropdown,
          ] else
            Row(
              children: [
                Expanded(flex: 3, child: searchField),
                const SizedBox(width: 12),
                Expanded(flex: 2, child: categoryDropdown),
              ],
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              ElevatedButton.icon(
                onPressed: () => showSellerAutoRestockDialog(
                  context: context,
                  ref: ref,
                  lowOrOutItems: lowOrOutItems,
                ),
                icon: const Icon(Icons.flash_on_rounded, size: 17),
                label: Text('Bù nhanh SP sắp hết (${lowOrOutItems.length})'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.flameBright,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => showSellerInventoryCsvImportDialog(
                  context: context,
                  ref: ref,
                  allItems: allItems,
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.navyPrimary,
                  backgroundColor: AppColors.surfaceLow,
                  side: const BorderSide(color: AppColors.line),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.upload_file_rounded, size: 17),
                label: const Text('Nhập kho từ Excel / CSV'),
              ),
              OutlinedButton.icon(
                onPressed: () => _exportInventoryCsv(filtered, catNames),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.onSurface,
                  side: const BorderSide(color: AppColors.line2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.download_rounded, size: 17),
                label: const Text('Xuất báo cáo Tồn kho (.CSV)'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  (String, Color, Color) _stockStatusBadge(SellerStockItem item) {
    if (item.isOutOfStock) {
      return ('Hết hàng', AppColors.crimsonBg, AppColors.crimson);
    }
    if (item.isLowStock) {
      return ('Sắp hết hàng', AppColors.amberBg, AppColors.amberWarn);
    }
    return ('Đủ hàng', AppColors.emeraldBg, AppColors.emerald);
  }

  Color _availableColor(SellerStockItem item) => item.isOutOfStock
      ? AppColors.crimson
      : (item.isLowStock ? AppColors.amberWarn : AppColors.emerald);

  Widget _buildInventoryPagination(
    ({List<SellerStockItem> items, int currentPage, int totalPages, int startIndex, int endIndex}) slice,
    int totalItems,
  ) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAFC),
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: AppPaginationBar(
        currentPage: slice.currentPage,
        totalPages: slice.totalPages,
        totalItems: totalItems,
        startIndex: slice.startIndex,
        endIndex: slice.endIndex,
        itemLabel: 'mặt hàng',
        showPageNumbers: true,
        onPageChanged: (p) => setState(() => _inventoryPage = p),
      ),
    );
  }

  Widget _buildMobileInventoryList({
    required ({List<SellerStockItem> items, int currentPage, int totalPages, int startIndex, int endIndex}) slice,
    required int totalItems,
    required Map<String, String> catNames,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in slice.items) ...[
          _buildMobileInventoryCard(item, catNames[item.categoryId] ?? ''),
          const SizedBox(height: 10),
        ],
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          clipBehavior: Clip.antiAlias,
          child: _buildInventoryPagination(slice, totalItems),
        ),
      ],
    );
  }

  Widget _buildMobileInventoryCard(SellerStockItem item, String catName) {
    final badge = _stockStatusBadge(item);
    final availableColor = _availableColor(item);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
        boxShadow: AppTokens.cardShadows,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppProductImage(
                image: item.imageData,
                width: 44,
                height: 44,
                borderRadius: BorderRadius.circular(6),
                borderColor: const Color(0xFFE2E8F0),
                backgroundColor: const Color(0xFFF1F5F9),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.productName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 8,
                      runSpacing: 2,
                      children: [
                        if (catName.isNotEmpty)
                          Text(
                            catName,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        Text(
                          'SKU: ${item.sku.isNotEmpty ? item.sku : '—'}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SellerStatusPill(
                label: badge.$1,
                bgColor: badge.$2,
                fgColor: badge.$3,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceLow,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _buildMobileStockStat(
                    'Tồn thực tế',
                    '${item.stockOnHand}',
                    const Color(0xFF0F172A),
                  ),
                ),
                Expanded(
                  child: _buildMobileStockStat(
                    'Đang giữ chỗ',
                    '${item.stockReserved}',
                    item.stockReserved > 0
                        ? const Color(0xFFD97706)
                        : const Color(0xFF64748B),
                  ),
                ),
                Expanded(
                  child: _buildMobileStockStat(
                    'Khả dụng bán',
                    '${item.stockAvailable}',
                    availableColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(44),
                backgroundColor: AppColors.surfaceLow,
                foregroundColor: AppColors.navyPrimary,
                side: const BorderSide(color: AppColors.line),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => showSellerStockAdjustmentDialog(
                context: context,
                ref: ref,
                item: item,
              ),
              icon: const Icon(Icons.edit_note_rounded, size: 18),
              label: const Text(
                'Điều chỉnh kho',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileStockStat(String label, String value, Color valueColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 14,
            color: valueColor,
          ),
        ),
      ],
    );
  }

  TableRow _buildInventoryRow(SellerStockItem item, String catName) {
    final statusBadge = _stockStatusBadge(item);

    return TableRow(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              AppProductImage(
                image: item.imageData,
                width: 42,
                height: 42,
                borderRadius: BorderRadius.circular(6),
                borderColor: const Color(0xFFE2E8F0),
                backgroundColor: const Color(0xFFF1F5F9),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.productName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    if (catName.isNotEmpty)
                      Text(
                        catName,
                        style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Text(
            item.sku.isNotEmpty ? item.sku : '—',
            style: const TextStyle(fontSize: 12.5, color: Color(0xFF334155)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Text(
            '${item.stockOnHand}',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Text(
            '${item.stockReserved}',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13.5,
              color: item.stockReserved > 0
                  ? const Color(0xFFD97706)
                  : const Color(0xFF64748B),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Text(
            '${item.stockAvailable}',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14,
              color: _availableColor(item),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Align(
            alignment: Alignment.centerLeft,
            child: SellerStatusPill(
              label: statusBadge.$1,
              bgColor: statusBadge.$2,
              fgColor: statusBadge.$3,
            ),
          ),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: OutlinedButton.icon(
              onPressed: () => showSellerStockAdjustmentDialog(
                context: context,
                ref: ref,
                item: item,
              ),
              icon: const Icon(Icons.edit_note_rounded, size: 17),
              label: const Text(
                'Điều chỉnh kho',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
              style: OutlinedButton.styleFrom(
                backgroundColor: AppColors.surfaceLow,
                foregroundColor: AppColors.navyPrimary,
                side: const BorderSide(color: AppColors.line),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
