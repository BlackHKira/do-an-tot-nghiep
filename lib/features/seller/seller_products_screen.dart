// lib/features/seller/seller_products_screen.dart
// Màn hình Quản lý Sản phẩm cho Người bán & Admin (danh sách, lọc, bulk actions, CSV).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/csv_exporter.dart';
import '../../core/firebase_providers.dart';
import '../../core/theme.dart';
import '../../core/widgets/app_product_image.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../repositories/seller_repository.dart';
import '../catalog/catalog_providers.dart';
import 'dialogs/seller_category_manager_dialog.dart';
import 'dialogs/seller_import_products_dialog.dart';
import 'dialogs/seller_product_detail_dialog.dart';
import 'dialogs/seller_product_form_dialog.dart';
import 'dialogs/seller_quick_stock_dialog.dart';
import 'seller_providers.dart';
import 'widgets/seller_shared.dart';

export 'dialogs/seller_product_detail_dialog.dart'
    show SellerProductDetailDialog;
export 'dialogs/seller_product_form_dialog.dart' show SellerProductFormDialog;
export 'dialogs/seller_quick_stock_dialog.dart' show showSellerQuickStockDialog;

class SellerProductsScreen extends ConsumerStatefulWidget {
  const SellerProductsScreen({super.key});

  @override
  ConsumerState<SellerProductsScreen> createState() =>
      _SellerProductsScreenState();
}

class _SellerProductsScreenState extends ConsumerState<SellerProductsScreen> {
  final _searchCtrl = TextEditingController();
  final _moneyFmt = NumberFormat('#,###', 'vi_VN');
  final Set<String> _selectedIds = {};

  int _currentPage = 1;
  bool _isPerformingBulkAction = false;
  static const int _pageSize = 20;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final q = ref.read(sellerProductSearchQueryProvider);
      if (q.isNotEmpty) _searchCtrl.text = q;
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _applySearch() {
    ref.read(sellerProductSearchQueryProvider.notifier).set(_searchCtrl.text);
    setState(() => _currentPage = 1);
  }

  void _resetFilters() {
    _searchCtrl.clear();
    ref.read(sellerProductSearchQueryProvider.notifier).set('');
    ref.read(sellerProductCategoryFilterProvider.notifier).set(null);
    ref
        .read(sellerProductStatusFilterProvider.notifier)
        .set(SellerProductStatusFilter.all);
    setState(() {
      _currentPage = 1;
      _selectedIds.clear();
    });
  }

  Future<void> _exportProductsCsv(
    List<SellerStockItem> items,
    Map<String, String> catNames,
    Map<String, int> salesMap,
  ) async {
    final dateStr = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final filename = 'Danhsach_Sanpham_$dateStr.csv';
    final downloaded = await CsvExporter.exportCsv(
      filename: filename,
      headers: const [
        'Mã sản phẩm',
        'Mã SKU',
        'Tên sản phẩm',
        'Danh mục',
        'Giá niêm yết (VNĐ)',
        'Kho thực tế',
        'Giữ chỗ',
        'Tồn khả dụng',
        'Đã bán',
        'Trạng thái kinh doanh',
      ],
      rows: items
          .map((i) => [
                i.productId,
                i.sku,
                i.productName,
                catNames[i.categoryId] ?? i.categoryId,
                i.price.toStringAsFixed(0),
                '${i.stockOnHand}',
                '${i.stockReserved}',
                '${i.stockAvailable}',
                '${salesMap[i.productId] ?? 0}',
                i.isAvailable ? 'Đang mở bán' : 'Đang tạm ẩn',
              ])
          .toList(),
    );
    if (!mounted) return;
    AppFeedback.showSnackBar(
      context,
      downloaded
          ? 'Đã xuất file "$filename" (${items.length} sản phẩm)!'
          : 'Đã sao chép ${items.length} sản phẩm (CSV) vào bộ nhớ tạm!',
    );
  }

  Future<void> _toggleAvailability(SellerStockItem item) async {
    final nextState = !item.isAvailable;
    try {
      await ref.read(sellerRepositoryProvider).toggleProductAvailability(
            productId: item.productId,
            isAvailable: nextState,
          );
      ref.read(catalogRepositoryProvider).invalidateProductCache();
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          nextState
              ? 'Đã mở bán "${item.productName}"'
              : 'Đã tạm ẩn "${item.productName}"',
        );
      }
    } catch (e) {
      if (mounted) {
        AppFeedback.showSnackBar(context, 'Lỗi cập nhật trạng thái: $e', isError: true);
      }
    }
  }

  Future<void> _deleteSingle(SellerStockItem item) async {
    if (item.stockReserved > 0) {
      AppFeedback.showSnackBar(
        context,
        'Không thể xoá "${item.productName}" vì đang có ${item.stockReserved} sản phẩm được giữ chỗ trong đơn hàng.',
        isError: true,
      );
      return;
    }
    final ok = await AppFeedback.confirmDialog(
      context,
      title: 'Xoá vĩnh viễn sản phẩm',
      message: 'Bạn có chắc muốn xoá "${item.productName}" (SKU: ${item.sku})?',
      confirmLabel: 'Xoá sản phẩm',
      isDestructive: true,
    );
    if (!ok || !mounted) return;
    try {
      final user = ref.read(firebaseAuthProvider).currentUser;
      await ref.read(sellerRepositoryProvider).deleteProduct(
            item: item,
            adminUid: user?.uid ?? 'seller',
            adminEmail: user?.email,
          );
      _invalidateCatalogStreams();
      setState(() => _selectedIds.remove(item.productId));
      if (mounted) {
        AppFeedback.showSnackBar(context, 'Đã xoá sản phẩm "${item.productName}".');
      }
    } catch (e) {
      if (mounted) {
        AppFeedback.showSnackBar(context, 'Lỗi xoá sản phẩm: $e', isError: true);
      }
    }
  }

  Future<void> _performBulkAvailability(bool isAvailable) async {
    if (_selectedIds.isEmpty || _isPerformingBulkAction) return;
    setState(() => _isPerformingBulkAction = true);
    try {
      final count = await ref.read(sellerRepositoryProvider).batchToggleAvailability(
            productIds: _selectedIds.toList(),
            isAvailable: isAvailable,
          );
      _invalidateCatalogStreams();
      setState(() => _selectedIds.clear());
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          'Đã ${isAvailable ? 'mở bán' : 'tạm ẩn'} $count sản phẩm.',
        );
      }
    } catch (e) {
      if (mounted) {
        AppFeedback.showSnackBar(context, 'Lỗi thao tác hàng loạt: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _isPerformingBulkAction = false);
    }
  }

  Future<void> _performBulkDelete(List<SellerStockItem> allItems) async {
    final selected =
        allItems.where((i) => _selectedIds.contains(i.productId)).toList();
    final canDelete = selected.where((i) => i.stockReserved == 0).toList();
    final blockedCount = selected.length - canDelete.length;
    if (canDelete.isEmpty) {
      AppFeedback.showSnackBar(
        context,
        'Tất cả sản phẩm đã chọn đều đang có đơn đặt trước nên không thể xoá.',
        isError: true,
      );
      return;
    }
    final ok = await AppFeedback.confirmDialog(
      context,
      title: 'Xoá hàng loạt sản phẩm',
      message: blockedCount > 0
          ? 'Sẽ xoá ${canDelete.length} sản phẩm (bỏ qua $blockedCount sản phẩm đang giữ chỗ). Tiếp tục?'
          : 'Bạn có chắc muốn xoá vĩnh viễn ${canDelete.length} sản phẩm đã chọn?',
      confirmLabel: 'Xoá (${canDelete.length})',
      isDestructive: true,
    );
    if (!ok || !mounted) return;
    setState(() => _isPerformingBulkAction = true);
    try {
      final user = ref.read(firebaseAuthProvider).currentUser;
      final res = await ref.read(sellerRepositoryProvider).batchDeleteProducts(
            items: canDelete,
            staffUid: user?.uid ?? 'seller',
            staffEmail: user?.email,
          );
      _invalidateCatalogStreams();
      setState(() => _selectedIds.clear());
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          'Đã xoá thành công ${res.deletedCount} sản phẩm.',
        );
      }
    } catch (e) {
      if (mounted) {
        AppFeedback.showSnackBar(context, 'Lỗi xoá hàng loạt: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _isPerformingBulkAction = false);
    }
  }

  void _invalidateCatalogStreams() {
    ref.read(catalogRepositoryProvider).invalidateProductCache();
    ref.invalidate(allCatalogProductsProvider);
    ref.invalidate(sellerProductsStreamProvider);
    ref.invalidate(filteredSellerProductsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(sellerProductsStreamProvider);
    final categories = ref.watch(categoriesProvider).value ?? [];
    final catNames = {for (final c in categories) c.id: c.name};
    final salesMap = ref.watch(productSalesCountMapProvider);
    final selectedCat = ref.watch(sellerProductCategoryFilterProvider);
    final statusFilter = ref.watch(sellerProductStatusFilterProvider);
    final filtered =
        ref.watch(filteredSellerProductsProvider).value ?? const <SellerStockItem>[];

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: productsAsync.when(
        loading: () => const AppLoadingState(message: 'Đang tải danh sách sản phẩm...'),
        error: (err, _) => AppErrorState(message: 'Lỗi tải sản phẩm: $err'),
        data: (allItems) {
          final slice = AppPaginationBar.slice(
            filtered,
            page: _currentPage,
            pageSize: _pageSize,
          );
          final pageIds = slice.items.map((e) => e.productId).toSet();
          final allPageSelected =
              pageIds.isNotEmpty && pageIds.every(_selectedIds.contains);

          return LayoutBuilder(
            builder: (context, constraints) {
              final isMobile = constraints.maxWidth < 760;
              return SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: isMobile ? 16 : 28,
                  vertical: isMobile ? 16 : 24,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1280),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeader(isMobile, filtered, catNames, salesMap),
                        const SizedBox(height: 18),
                        _buildFilterCard(
                          categories: categories,
                          selectedCat: selectedCat,
                          statusFilter: statusFilter,
                          isMobile: isMobile,
                        ),
                        if (_selectedIds.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          _buildBulkActionBar(allItems, isMobile),
                        ],
                        const SizedBox(height: 16),
                        if (slice.items.isEmpty)
                          AppEmptyState(
                            icon: Icons.inventory_2_outlined,
                            title: 'Không có sản phẩm nào phù hợp',
                            subtitle: 'Thử đổi từ khoá hoặc bộ lọc danh mục/trạng thái.',
                            action: OutlinedButton.icon(
                              onPressed: _resetFilters,
                              icon: const Icon(Icons.refresh_rounded, size: 17),
                              label: const Text('Đặt lại bộ lọc'),
                            ),
                          )
                        else if (isMobile)
                          _buildMobileProductList(
                            slice: slice,
                            totalItems: filtered.length,
                            pageIds: pageIds,
                            allPageSelected: allPageSelected,
                            catNames: catNames,
                            salesMap: salesMap,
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
                                  minWidth: 900,
                                  columnWidths: const {
                                    0: FixedColumnWidth(40),
                                    1: FlexColumnWidth(2.4),
                                    2: FlexColumnWidth(1.1),
                                    3: FlexColumnWidth(1.1),
                                    4: FlexColumnWidth(1.3),
                                    5: FlexColumnWidth(1.0),
                                    6: FixedColumnWidth(64),
                                    7: FlexColumnWidth(1.1),
                                    8: FixedColumnWidth(148),
                                  },
                                  rows: [
                                    TableRow(
                                      decoration: const BoxDecoration(
                                        color: AppColors.surfaceLow,
                                        border: Border(
                                          bottom: BorderSide(color: AppColors.line),
                                        ),
                                      ),
                                      children: [
                                        Checkbox(
                                          value: allPageSelected,
                                          onChanged: (checked) =>
                                              _togglePageSelection(pageIds, checked == true),
                                        ),
                                        sellerTableHeaderCell('Sản phẩm'),
                                        sellerTableHeaderCell('Mã SKU'),
                                        sellerTableHeaderCell('Danh mục'),
                                        sellerTableHeaderCell('Giá bán'),
                                        sellerTableHeaderCell('Tồn kho'),
                                        sellerTableHeaderCell('Đã bán', alignCenter: true),
                                        sellerTableHeaderCell('Trạng thái'),
                                        sellerTableHeaderCell('Thao tác', alignCenter: true),
                                      ],
                                    ),
                                    for (final item in slice.items)
                                      _buildProductRow(
                                        item,
                                        catNames[item.categoryId] ?? item.categoryId,
                                        salesMap[item.productId] ?? 0,
                                      ),
                                  ],
                                ),
                                _buildPaginationContainer(slice, filtered.length),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildHeader(
    bool isMobile,
    List<SellerStockItem> filtered,
    Map<String, String> catNames,
    Map<String, int> salesMap,
  ) {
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
                'KÊNH NGƯỜI BÁN  ›  SẢN PHẨM & SKU',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navyPrimary,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Quản lý Sản phẩm',
                style: TextStyle(
                  fontSize: isMobile ? 21 : 25,
                  fontWeight: FontWeight.w800,
                  color: AppColors.onSurface,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${filtered.length} sản phẩm đang hiển thị',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => const CategoryManagerDialog(),
                ),
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppColors.surfaceLow,
                  foregroundColor: AppColors.navyPrimary,
                  side: const BorderSide(color: AppColors.line),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.category_outlined, size: 17),
                label: const Text('Danh mục'),
              ),
              OutlinedButton.icon(
                onPressed: () => _exportProductsCsv(filtered, catNames, salesMap),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.onSurface,
                  side: const BorderSide(color: AppColors.line2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.download_rounded, size: 17),
                label: const Text('Xuất Excel'),
              ),
              OutlinedButton.icon(
                onPressed: () => showDialog<void>(
                  context: context,
                  barrierDismissible: false,
                  builder: (_) => const ImportProductsDialog(),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.onSurface,
                  side: const BorderSide(color: AppColors.line2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.upload_file_rounded, size: 17),
                label: const Text('Nhập Excel'),
              ),
              ElevatedButton.icon(
                onPressed: () => showDialog<void>(
                  context: context,
                  barrierDismissible: false,
                  builder: (_) => const SellerProductFormDialog(),
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text(
                  'Thêm sản phẩm',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.navyPrimary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterCard({
    required List categories,
    required String? selectedCat,
    required SellerProductStatusFilter statusFilter,
    required bool isMobile,
  }) {
    final statusChips = [
      (SellerProductStatusFilter.all, 'Tất cả'),
      (SellerProductStatusFilter.available, 'Đang mở bán'),
      (SellerProductStatusFilter.hidden, 'Đang tạm ẩn'),
      (SellerProductStatusFilter.outOfStock, 'Hết hàng'),
      (SellerProductStatusFilter.lowStock, 'Sắp hết hàng'),
    ];

    return Container(
      padding: EdgeInsets.all(isMobile ? 14 : 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
        boxShadow: AppTokens.cardShadows,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final s in statusChips)
                AppFilterChip(
                  label: s.$2,
                  isSelected: statusFilter == s.$1,
                  onTap: () {
                    ref.read(sellerProductStatusFilterProvider.notifier).set(s.$1);
                    setState(() => _currentPage = 1);
                  },
                ),
              SizedBox(
                width: isMobile ? double.infinity : 220,
                child: DropdownButtonFormField<String?>(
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
                  hint: const Text('Tất cả danh mục', style: TextStyle(fontSize: 13)),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Tất cả danh mục', style: TextStyle(fontSize: 13)),
                    ),
                    for (final c in categories)
                      DropdownMenuItem<String?>(
                        value: c.id,
                        child: Text(c.name, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) {
                    ref.read(sellerProductCategoryFilterProvider.notifier).set(v);
                    setState(() => _currentPage = 1);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SellerSearchFilterRow(
            controller: _searchCtrl,
            hintText: 'Tìm theo tên sản phẩm, mã SKU...',
            isMobile: isMobile,
            onApply: _applySearch,
            onReset: _resetFilters,
            onChanged: () => setState(() {}),
          ),
        ],
      ),
    );
  }

  Widget _buildBulkActionBar(List<SellerStockItem> allItems, bool isMobile) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 12 : 16,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.navyPrimary.withValues(alpha: 0.25)),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            'Đã chọn ${_selectedIds.length} sản phẩm:',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.navyPrimary,
            ),
          ),
          OutlinedButton.icon(
            onPressed:
                _isPerformingBulkAction ? null : () => _performBulkAvailability(true),
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.emerald,
              side: const BorderSide(color: AppColors.line),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            icon: const Icon(Icons.visibility, size: 16),
            label: const Text('Mở bán hàng loạt', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
          ),
          OutlinedButton.icon(
            onPressed:
                _isPerformingBulkAction ? null : () => _performBulkAvailability(false),
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.onSurface,
              side: const BorderSide(color: AppColors.line),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            icon: const Icon(Icons.visibility_off, size: 16),
            label: const Text('Tạm ẩn hàng loạt', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
          ),
          OutlinedButton.icon(
            onPressed:
                _isPerformingBulkAction ? null : () => _performBulkDelete(allItems),
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.crimsonBg,
              foregroundColor: AppColors.crimson,
              side: BorderSide(color: AppColors.crimson.withValues(alpha: 0.3)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            icon: const Icon(Icons.delete_outline, size: 16),
            label: const Text('Xoá hàng loạt', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
          ),
          TextButton(
            onPressed: () => setState(() => _selectedIds.clear()),
            child: const Text(
              'Bỏ chọn tất cả',
              style: TextStyle(color: AppColors.onSurfaceVariant, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  void _togglePageSelection(Set<String> pageIds, bool selected) {
    setState(() {
      if (selected) {
        _selectedIds.addAll(pageIds);
      } else {
        _selectedIds.removeAll(pageIds);
      }
    });
  }

  void _toggleItemSelection(String productId, bool selected) {
    setState(() {
      if (selected) {
        _selectedIds.add(productId);
      } else {
        _selectedIds.remove(productId);
      }
    });
  }

  String _formatPriceRange(SellerStockItem item, {bool multiline = false}) {
    final range = item.priceRange;
    if (range.minPrice == range.maxPrice) {
      return '${_moneyFmt.format(range.minPrice)}đ';
    }
    final sep = multiline ? '\n– ' : ' – ';
    return '${_moneyFmt.format(range.minPrice)}đ$sep${_moneyFmt.format(range.maxPrice)}đ';
  }

  Color _stockStateColor(SellerStockItem item) => item.isOutOfStock
      ? AppColors.crimson
      : (item.isLowStock ? AppColors.amberWarn : AppColors.emerald);

  Widget _buildSkuTap(SellerStockItem item, {bool showPrefix = false}) {
    final displaySku = item.sku.isNotEmpty ? item.sku : '—';
    return InkWell(
      onTap: item.sku.isEmpty
          ? null
          : () {
              Clipboard.setData(ClipboardData(text: item.sku));
              AppFeedback.showSnackBar(context, 'Đã sao chép SKU ${item.sku}');
            },
      borderRadius: BorderRadius.circular(4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              showPrefix ? 'SKU: $displaySku' : displaySku,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5, color: Color(0xFF334155)),
            ),
          ),
          if (showPrefix && item.sku.isNotEmpty) ...[
            const SizedBox(width: 4),
            const Icon(Icons.copy_rounded, size: 12, color: Color(0xFF94A3B8)),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusPill(SellerStockItem item) {
    return Tooltip(
      message: item.isAvailable
          ? 'Đang mở bán — Bấm để Tạm ẩn (Ngừng kinh doanh)'
          : 'Đang tạm ẩn — Bấm để Mở bán lại',
      child: InkWell(
        onTap: () => _toggleAvailability(item),
        borderRadius: BorderRadius.circular(6),
        child: SellerStatusPill(
          label: item.isAvailable ? 'Đang bán' : 'Tạm ẩn',
          bgColor: item.isAvailable
              ? AppColors.emeraldBg
              : AppColors.surfaceLow,
          fgColor: item.isAvailable
              ? AppColors.emerald
              : AppColors.onSurfaceVariant,
        ),
      ),
    );
  }

  Widget _buildProductActions(
    SellerStockItem item,
    int soldCount, {
    MainAxisAlignment alignment = MainAxisAlignment.center,
    bool isMobile = false,
  }) {
    final btnSize = isMobile ? 40.0 : 30.0;
    final btnPadding = EdgeInsets.all(isMobile ? 8 : 4);
    final iconSize = isMobile ? 20.0 : 18.0;
    final constraints = BoxConstraints(minWidth: btnSize, minHeight: btnSize);

    return Row(
      mainAxisAlignment: alignment,
      mainAxisSize: alignment == MainAxisAlignment.center
          ? MainAxisSize.max
          : MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Xem chi tiết sản phẩm',
          constraints: constraints,
          padding: btnPadding,
          icon: Icon(Icons.visibility_outlined, size: iconSize, color: AppColors.navyPrimary),
          onPressed: () => showDialog<void>(
            context: context,
            builder: (_) => SellerProductDetailDialog(
              item: item,
              soldCount: soldCount,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Sửa thông tin sản phẩm',
          constraints: constraints,
          padding: btnPadding,
          icon: Icon(Icons.edit_outlined, size: iconSize, color: AppColors.brand600),
          onPressed: () => showDialog<void>(
            context: context,
            barrierDismissible: false,
            builder: (_) => SellerProductFormDialog(item: item),
          ),
        ),
        IconButton(
          tooltip: 'Nhập/Điều chỉnh kho nhanh',
          constraints: constraints,
          padding: btnPadding,
          icon: Icon(Icons.add_shopping_cart, size: iconSize, color: AppColors.emerald),
          onPressed: () => showSellerQuickStockDialog(context, ref, item),
        ),
        IconButton(
          tooltip: 'Xoá vĩnh viễn sản phẩm',
          constraints: constraints,
          padding: btnPadding,
          icon: Icon(Icons.delete_outline_rounded, size: iconSize, color: AppColors.crimson),
          onPressed: () => _deleteSingle(item),
        ),
      ],
    );
  }

  Widget _buildPaginationContainer(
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
        itemLabel: 'sản phẩm',
        showPageNumbers: true,
        onPageChanged: (p) => setState(() => _currentPage = p),
      ),
    );
  }

  Widget _buildMobileProductList({
    required ({List<SellerStockItem> items, int currentPage, int totalPages, int startIndex, int endIndex}) slice,
    required int totalItems,
    required Set<String> pageIds,
    required bool allPageSelected,
    required Map<String, String> catNames,
    required Map<String, int> salesMap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Checkbox(
                value: allPageSelected,
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                onChanged: (checked) =>
                    _togglePageSelection(pageIds, checked == true),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: InkWell(
                  onTap: () => _togglePageSelection(pageIds, !allPageSelected),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Text(
                      'Chọn tất cả trang này',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                ),
              ),
              if (_selectedIds.isNotEmpty)
                Text(
                  '${_selectedIds.length} đã chọn',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.brand600,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        for (final item in slice.items) ...[
          _buildMobileProductCard(
            item,
            catNames[item.categoryId] ?? item.categoryId,
            salesMap[item.productId] ?? 0,
          ),
          const SizedBox(height: 10),
        ],
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          clipBehavior: Clip.antiAlias,
          child: _buildPaginationContainer(slice, totalItems),
        ),
      ],
    );
  }

  Widget _buildMobileProductCard(
    SellerStockItem item,
    String catName,
    int soldCount,
  ) {
    final isSelected = _selectedIds.contains(item.productId);
    final stockColor = _stockStateColor(item);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isSelected ? AppColors.navyPrimary : AppColors.line,
          width: isSelected ? 1.5 : 1,
        ),
        boxShadow: AppTokens.cardShadows,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                value: isSelected,
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                onChanged: (checked) =>
                    _toggleItemSelection(item.productId, checked == true),
              ),
              const SizedBox(width: 4),
              AppProductImage(
                image: item.imageData,
                width: 52,
                height: 52,
                borderRadius: BorderRadius.circular(10),
                borderColor: AppColors.line,
                backgroundColor: AppColors.surfaceLow,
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
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (catName.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              catName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFF475569),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        _buildSkuTap(item, showPrefix: true),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  _formatPriceRange(item),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: AppColors.flame,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _buildStatusPill(item),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceLow,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Wrap(
              spacing: 14,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Tồn kho: ',
                      style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                    Text(
                      '${item.stockAvailable}',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: stockColor,
                      ),
                    ),
                    if (item.stockReserved > 0)
                      Text(
                        ' (Giữ chỗ: ${item.stockReserved})',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFD97706),
                        ),
                      ),
                  ],
                ),
                Text(
                  'Đã bán: $soldCount',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF475569),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 16, color: Color(0xFFF1F5F9)),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                const Text(
                  'Thao tác:',
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
                _buildProductActions(
                  item,
                  soldCount,
                  alignment: MainAxisAlignment.end,
                  isMobile: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  TableRow _buildProductRow(
    SellerStockItem item,
    String catName,
    int soldCount,
  ) {
    return TableRow(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
      ),
      children: [
        Checkbox(
          value: _selectedIds.contains(item.productId),
          onChanged: (checked) =>
              _toggleItemSelection(item.productId, checked == true),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Row(
            children: [
              AppProductImage(
                image: item.imageData,
                width: 44,
                height: 44,
                borderRadius: BorderRadius.circular(8),
                borderColor: const Color(0xFFE2E8F0),
                backgroundColor: const Color(0xFFF1F5F9),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  item.productName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: _buildSkuTap(item),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Text(
            catName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Text(
            _formatPriceRange(item, multiline: true),
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13,
              color: AppColors.flame,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${item.stockAvailable}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: _stockStateColor(item),
                ),
              ),
              if (item.stockReserved > 0)
                Text(
                  'Giữ chỗ: ${item.stockReserved}',
                  style: const TextStyle(fontSize: 11, color: Color(0xFFD97706)),
                ),
            ],
          ),
        ),
        Center(
          child: Text(
            '$soldCount',
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: _buildStatusPill(item),
        ),
        _buildProductActions(item, soldCount),
      ],
    );
  }
}
