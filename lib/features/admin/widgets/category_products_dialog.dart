import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/csv_exporter.dart';
import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../../../core/widgets/app_product_image.dart';
import '../../../core/widgets/app_ui_components.dart';
import '../../../models/category.dart';
import '../../../repositories/admin_repository.dart';
import '../../../repositories/seller_repository.dart';
import '../../catalog/catalog_providers.dart';
import '../../seller/seller_products_screen.dart';
import '../../seller/seller_providers.dart';
import 'admin_ui_helpers.dart';
part 'category_products_dialog_actions.dart';
part 'category_products_dialog_sections.dart';


bool isCategoryImageSource(String? value) {
  final t = value?.trim() ?? '';
  return t.startsWith('http://') ||
      t.startsWith('https://') ||
      t.startsWith('assets/') ||
      t.startsWith('/assets/') ||
      t.startsWith('data:image');
}

const Map<String, IconData> _kCategoryFallbackIcons = {
  'dien-thoai': Icons.phone_iphone_rounded,
  'laptop': Icons.laptop_mac_rounded,
  'may-tinh-bang': Icons.tablet_mac_rounded,
  'linh-kien-pc': Icons.memory_rounded,
  'pc-nguyen-bo': Icons.desktop_windows_rounded,
  'pc-gaming': Icons.desktop_windows_rounded,
  'pc-mini': Icons.desktop_windows_rounded,
  'man-hinh': Icons.tv_rounded,
  'gaming-gear': Icons.sports_esports_rounded,
  'am-thanh': Icons.headphones_rounded,
  'camera': Icons.photo_camera_rounded,
  'smartwatch': Icons.watch_rounded,
  'phu-kien': Icons.devices_other_rounded,
};

IconData fallbackCategoryIcon(String categoryId) =>
    _kCategoryFallbackIcons[categoryId] ?? Icons.category_rounded;

class AdminCategoryThumb extends StatelessWidget {
  const AdminCategoryThumb({
    super.key,
    required this.rawImage,
    required this.fallbackIcon,
    this.emojiIcon,
    this.size = 42,
  });

  final String? rawImage;
  final IconData fallbackIcon;
  final String? emojiIcon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final customEmoji = emojiIcon?.trim() ?? '';
    final useEmoji = customEmoji.isNotEmpty &&
        customEmoji != '📦' &&
        !isCategoryImageSource(customEmoji);
    return AppProductImage(
      image: rawImage ?? '',
      width: size,
      height: size,
      borderRadius: BorderRadius.circular(10),
      backgroundColor: AppColors.surfaceLow,
      borderColor: AppColors.line,
      fallbackIcon: fallbackIcon,
      fallbackIconSize: size * 0.52,
      fallbackIconColor: AppColors.navyPrimary,
      fallback: useEmoji
          ? Center(
              child: Text(customEmoji, style: TextStyle(fontSize: size * 0.52)),
            )
          : null,
    );
  }
}

enum _CategoryProdSort {
  nameAsc('Tên A → Z'),
  priceAsc('Giá thấp → cao'),
  priceDesc('Giá cao → thấp'),
  stockAsc('Tồn kho ít nhất'),
  soldDesc('Bán chạy nhất');

  const _CategoryProdSort(this.label);
  final String label;
}

class CategoryProductsManagerDialog extends ConsumerStatefulWidget {
  const CategoryProductsManagerDialog({super.key, required this.category});

  final Category category;

  @override
  ConsumerState<CategoryProductsManagerDialog> createState() =>
      _CategoryProductsManagerDialogState();
}

class _CategoryProductsManagerDialogState
    extends ConsumerState<CategoryProductsManagerDialog> {
  final _pendingSearchCtrl = TextEditingController();
  String _appliedSearch = '';
  SellerProductStatusFilter _pendingStatus = SellerProductStatusFilter.all;
  SellerProductStatusFilter _appliedStatus = SellerProductStatusFilter.all;
  _CategoryProdSort _pendingSort = _CategoryProdSort.nameAsc;
  _CategoryProdSort _appliedSort = _CategoryProdSort.nameAsc;

  final Set<String> _selectedIds = {};
  bool _isBusy = false;
  int _currentPage = 1;
  static const int _pageSize = 15;

  @override
  void dispose() {
    _pendingSearchCtrl.dispose();
    super.dispose();
  }

  void _applyFilters() {
    setState(() {
      _appliedSearch = _pendingSearchCtrl.text.trim();
      _appliedStatus = _pendingStatus;
      _appliedSort = _pendingSort;
      _currentPage = 1;
      _selectedIds.clear();
    });
  }

  void _resetFilters() {
    setState(() {
      _pendingSearchCtrl.clear();
      _appliedSearch = '';
      _pendingStatus = SellerProductStatusFilter.all;
      _appliedStatus = SellerProductStatusFilter.all;
      _pendingSort = _CategoryProdSort.nameAsc;
      _appliedSort = _CategoryProdSort.nameAsc;
      _currentPage = 1;
      _selectedIds.clear();
    });
  }

  void _copyText(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    AppFeedback.showSnackBar(
      context,
      'Đã sao chép $label: $text',
      backgroundColor: AppColors.inverseSurface,
      duration: const Duration(seconds: 2),
    );
  }

  Future<void> _exportCsv(
    List<SellerStockItem> items,
    Map<String, int> salesMap,
  ) async {
    const headers = [
      'Mã sản phẩm',
      'Mã SKU',
      'Tên sản phẩm',
      'Danh mục',
      'Đơn giá (VNĐ)',
      'Kho thực tế',
      'Giữ chỗ',
      'Tồn khả dụng',
      'Đã bán',
      'Trạng thái',
    ];
    final rows = items
        .map((p) => [
              p.productId,
              p.sku,
              p.productName,
              widget.category.name,
              p.price.round().toString(),
              p.stockOnHand.toString(),
              p.stockReserved.toString(),
              p.stockAvailable.toString(),
              (salesMap[p.productId] ?? 0).toString(),
              p.isAvailable ? 'Đang bán' : 'Tạm ẩn',
            ])
        .toList();
    final downloaded = await CsvExporter.exportCsv(
      filename:
          'dhhshop_${widget.category.id}_${DateTime.now().millisecondsSinceEpoch}.csv',
      headers: headers,
      rows: rows,
    );
    if (!mounted) return;
    AppFeedback.showSnackBar(
      context,
      downloaded
          ? 'Đã xuất Excel CSV ${items.length} sản phẩm trong "${widget.category.name}".'
          : 'Đã sao chép bảng CSV vào bộ nhớ tạm.',
      backgroundColor: AppColors.emerald,
    );
  }

  Future<void> _toggleAvailability(SellerStockItem item) async {
    final next = !item.isAvailable;
    try {
      await ref.read(sellerRepositoryProvider).toggleProductAvailability(
            productId: item.productId,
            isAvailable: next,
          );
      ref.read(catalogRepositoryProvider).invalidateProductCache();
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          next
              ? 'Đã mở bán lại "${item.productName}"'
              : 'Đã tạm ẩn "${item.productName}"',
          backgroundColor: next ? AppColors.emerald : AppColors.inverseSurface,
        );
      }
    } catch (e) {
      if (mounted) {
        AppFeedback.showSnackBar(context, 'Lỗi đổi trạng thái: $e', isError: true);
      }
    }
  }

  Future<void> _bulkToggleAvailability(bool isAvailable) async {
    if (_selectedIds.isEmpty) return;
    setState(() => _isBusy = true);
    try {
      final count =
          await ref.read(sellerRepositoryProvider).batchToggleAvailability(
                productIds: _selectedIds.toList(),
                isAvailable: isAvailable,
              );
      ref.read(catalogRepositoryProvider).invalidateProductCache();
      setState(() => _selectedIds.clear());
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          'Đã ${isAvailable ? "mở bán" : "tạm ẩn"} $count sản phẩm.',
          backgroundColor:
              isAvailable ? AppColors.emerald : AppColors.inverseSurface,
        );
      }
    } catch (e) {
      if (mounted) AppFeedback.showSnackBar(context, 'Lỗi: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  void _updateState(VoidCallback fn) => setState(fn);

  List<SellerStockItem> _filterAndSort(
    List<SellerStockItem> catProducts,
    Map<String, int> salesMap,
  ) {
    final q = _appliedSearch.toLowerCase();
    final normQ = normalizeSearch(_appliedSearch);
    final filtered = catProducts.where((item) {
      switch (_appliedStatus) {
        case SellerProductStatusFilter.all:
          break;
        case SellerProductStatusFilter.available:
          if (!item.isAvailable) return false;
        case SellerProductStatusFilter.hidden:
          if (item.isAvailable) return false;
        case SellerProductStatusFilter.outOfStock:
          if (!item.isOutOfStock) return false;
        case SellerProductStatusFilter.lowStock:
          if (!item.isLowStock) return false;
      }
      if (q.isNotEmpty) {
        final mName = item.productName.toLowerCase().contains(q) ||
            (normQ.isNotEmpty && normalizeSearch(item.productName).contains(normQ));
        if (!mName &&
            !item.sku.toLowerCase().contains(q) &&
            !item.productId.toLowerCase().contains(q)) {
          return false;
        }
      }
      return true;
    }).toList();

    filtered.sort((a, b) => switch (_appliedSort) {
          _CategoryProdSort.nameAsc => a.productName.compareTo(b.productName),
          _CategoryProdSort.priceAsc => a.price.compareTo(b.price),
          _CategoryProdSort.priceDesc => b.price.compareTo(a.price),
          _CategoryProdSort.stockAsc => a.stockAvailable.compareTo(b.stockAvailable),
          _CategoryProdSort.soldDesc => () {
              final cmp = (salesMap[b.productId] ?? 0)
                  .compareTo(salesMap[a.productId] ?? 0);
              return cmp != 0 ? cmp : a.productName.compareTo(b.productName);
            }(),
        });
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final allProductsAsync = ref.watch(sellerProductsStreamProvider);
    final categoriesAsync = ref.watch(categoriesProvider);
    final salesMap = ref.watch(productSalesCountMapProvider);
    final isMobile = MediaQuery.sizeOf(context).width < 760;

    return Dialog(
      insetPadding: EdgeInsets.all(isMobile ? 8 : 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: AppColors.canvas,
      surfaceTintColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1220, maxHeight: 840),
        child: allProductsAsync.when(
          loading: () => const SizedBox(
            height: 360,
            child: AppLoadingState(),
          ),
          error: (e, _) => SizedBox(
            height: 300,
            child: AppErrorState(message: 'Lỗi tải sản phẩm: $e'),
          ),
          data: (allProducts) {
            final catProducts = allProducts
                .where((p) => p.categoryId == widget.category.id)
                .toList();
            String? repImg;
            for (final p in catProducts) {
              final cImg = (p.imageData?.trim().isNotEmpty ?? false)
                  ? p.imageData!.trim()
                  : (p.images.isNotEmpty ? p.images.first.trim() : null);
              if (cImg != null && cImg.isNotEmpty) {
                repImg ??= cImg;
                if (p.isAvailable && p.stockAvailable > 0) {
                  repImg = cImg;
                  break;
                }
              }
            }

            final availableCount = catProducts.where((p) => p.isAvailable).length;
            final hiddenCount = catProducts.length - availableCount;
            final outOfStockCount = catProducts.where((p) => p.isOutOfStock).length;

            final filtered = _filterAndSort(catProducts, salesMap);
            final slice = AppPaginationBar.slice(
              filtered,
              page: _currentPage,
              pageSize: _pageSize,
            );
            final paged = slice.items;
            final isAllPageSelected = paged.isNotEmpty &&
                paged.every((p) => _selectedIds.contains(p.productId));
            final allCategories = categoriesAsync.value ?? const <Category>[];

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(
                  repImg: repImg,
                  isMobile: isMobile,
                  totalCount: catProducts.length,
                  availableCount: availableCount,
                  hiddenCount: hiddenCount,
                  outOfStockCount: outOfStockCount,
                  onExport: filtered.isEmpty
                      ? null
                      : () => _exportCsv(filtered, salesMap),
                ),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.all(isMobile ? 12 : 18),
                    children: [
                      _buildFilterBar(isMobile),
                      if (_selectedIds.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        _buildBulkBar(allCategories, catProducts),
                      ],
                      const SizedBox(height: 12),
                      Container(
                        decoration: adminCardDecoration(radius: 14),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (paged.isEmpty)
                                AppEmptyState(
                                  icon: Icons.inventory_2_outlined,
                                  title: catProducts.isEmpty
                                      ? 'Danh mục "${widget.category.name}" chưa có sản phẩm nào.'
                                      : 'Không tìm thấy sản phẩm nào khớp bộ lọc.',
                                )
                              else
                                _buildTable(
                                  paged: paged,
                                  salesMap: salesMap,
                                  allCategories: allCategories,
                                  isAllPageSelected: isAllPageSelected,
                                ),
                              if (filtered.isNotEmpty)
                                AppPaginationBar(
                                  currentPage: slice.currentPage,
                                  totalPages: slice.totalPages,
                                  totalItems: filtered.length,
                                  startIndex: slice.startIndex,
                                  endIndex: slice.endIndex,
                                  pageSize: _pageSize,
                                  itemLabel: 'sản phẩm',
                                  onPageChanged: (p) =>
                                      setState(() => _currentPage = p),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader({
    required String? repImg,
    required bool isMobile,
    required int totalCount,
    required int availableCount,
    required int hiddenCount,
    required int outOfStockCount,
    required VoidCallback? onExport,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 14 : 22, vertical: 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminCategoryThumb(
            rawImage: widget.category.imageData ?? repImg,
            emojiIcon: widget.category.icon,
            fallbackIcon: fallbackCategoryIcon(widget.category.id),
            size: 46,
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
                      'Danh sách SP: ${widget.category.name}',
                      style: TextStyle(
                        fontSize: isMobile ? 16.5 : 19,
                        fontWeight: FontWeight.w800,
                        color: AppColors.onSurface,
                      ),
                    ),
                    adminPillBadge(
                      '$totalCount SP ($availableCount đang bán • $hiddenCount ẩn • $outOfStockCount hết hàng)',
                      fg: AppColors.navyPrimary,
                      bg: AppColors.surfaceLow,
                      borderColor: AppColors.primaryFixed,
                      padding:
                          const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: onExport,
                      icon: const Icon(Icons.file_download_outlined, size: 17),
                      label: const Text(
                        'Xuất Excel CSV',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: adminOutlinedButtonStyle(
                        foregroundColor: AppColors.navyPrimary,
                        backgroundColor: AppColors.surfaceLow,
                        borderColor: AppColors.primaryFixed,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        ref
                            .read(sellerProductCategoryFilterProvider.notifier)
                            .set(widget.category.id);
                        Navigator.pop(context);
                        try {
                          context.go('/seller/products');
                        } catch (_) {}
                      },
                      icon: const Icon(Icons.open_in_new_rounded, size: 16),
                      label: const Text(
                        'Mở ở Quản lý SP',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: adminOutlinedButtonStyle(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () => showDialog<void>(
                        context: context,
                        barrierDismissible: false,
                        builder: (_) => SellerProductFormDialog(
                          initialCategoryId: widget.category.id,
                        ),
                      ),
                      icon: const Icon(Icons.add_circle_outline_rounded, size: 17),
                      label: const Text(
                        'Thêm sản phẩm',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: adminPrimaryButtonStyle(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close_rounded),
            tooltip: 'Đóng',
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar(bool isMobile) {
    final filterDec = adminInputDecoration(
      fillColor: AppColors.surfaceLow,
      isDense: true,
    );
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: adminCardDecoration(radius: 14),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: isMobile ? double.infinity : 280,
            child: TextField(
              controller: _pendingSearchCtrl,
              onSubmitted: (_) => _applyFilters(),
              onChanged: (_) => setState(() {}),
              decoration: filterDec.copyWith(
                hintText: 'Tên sản phẩm, mã SKU, ID...',
                hintStyle: const TextStyle(fontSize: 13.5, color: AppColors.outline),
                prefixIcon: const Icon(
                  Icons.search,
                  size: 19,
                  color: AppColors.onSurfaceVariant,
                ),
                suffixIcon: _pendingSearchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 16),
                        onPressed: () {
                          _pendingSearchCtrl.clear();
                          setState(() {});
                        },
                      )
                    : null,
              ),
            ),
          ),
          SizedBox(
            width: isMobile ? double.infinity : 195,
            child: DropdownButtonFormField<SellerProductStatusFilter>(
              value: _pendingStatus,
              isExpanded: true,
              decoration: filterDec,
              items: SellerProductStatusFilter.values
                  .map((s) => DropdownMenuItem(
                        value: s,
                        child: Text(s.label, style: const TextStyle(fontSize: 13)),
                      ))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _pendingStatus = v);
              },
            ),
          ),
          SizedBox(
            width: isMobile ? double.infinity : 175,
            child: DropdownButtonFormField<_CategoryProdSort>(
              value: _pendingSort,
              isExpanded: true,
              decoration: filterDec,
              items: _CategoryProdSort.values
                  .map((s) => DropdownMenuItem(
                        value: s,
                        child: Text(s.label, style: const TextStyle(fontSize: 13)),
                      ))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _pendingSort = v);
              },
            ),
          ),
          Wrap(
            spacing: 8,
            children: [
              ElevatedButton.icon(
                style: adminPrimaryButtonStyle(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                ),
                onPressed: _applyFilters,
                icon: const Icon(Icons.filter_alt_outlined, size: 17),
                label: const Text(
                  'Áp dụng',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
              OutlinedButton.icon(
                style: adminOutlinedButtonStyle(
                  foregroundColor: AppColors.onSurfaceVariant,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                ),
                onPressed: _resetFilters,
                icon: const Icon(Icons.refresh, size: 17),
                label: const Text('Đặt lại', style: TextStyle(fontSize: 13)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBulkBar(
    List<Category> allCategories,
    List<SellerStockItem> catProducts,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: adminCardDecoration(
        color: AppColors.surfaceLow,
        borderColor: AppColors.primaryFixed,
        radius: 12,
        shadow: false,
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.navyPrimary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Đã chọn ${_selectedIds.length} sản phẩm',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.navyPrimary,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          ElevatedButton.icon(
            onPressed: _isBusy ? null : () => _bulkToggleAvailability(true),
            icon: const Icon(Icons.visibility_outlined, size: 16),
            label: const Text('Mở bán', style: TextStyle(fontSize: 12.5)),
            style: adminPrimaryButtonStyle(
              backgroundColor: AppColors.emerald,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          ),
          ElevatedButton.icon(
            onPressed: _isBusy ? null : () => _bulkToggleAvailability(false),
            icon: const Icon(Icons.visibility_off_outlined, size: 16),
            label: const Text('Tạm ẩn', style: TextStyle(fontSize: 12.5)),
            style: adminPrimaryButtonStyle(
              backgroundColor: AppColors.inverseSurface,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          ),
          OutlinedButton.icon(
            onPressed: _isBusy ? null : () => _openBatchPriceDialog(catProducts),
            icon: const Icon(Icons.price_change_outlined, size: 16),
            label: const Text('Đổi giá hàng loạt',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
            style: adminOutlinedButtonStyle(
              foregroundColor: AppColors.flame,
              backgroundColor: Colors.white,
              borderColor: AppColors.flameSoft,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          ),
          OutlinedButton.icon(
            onPressed: _isBusy
                ? null
                : () => _openMoveCategoryDialog(
                      productIds: _selectedIds.toList(),
                      allCategories: allCategories,
                    ),
            icon: const Icon(Icons.drive_file_move_outlined, size: 16),
            label: const Text('Chuyển danh mục', style: TextStyle(fontSize: 12.5)),
            style: adminOutlinedButtonStyle(
              foregroundColor: AppColors.navyPrimary,
              backgroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          ),
          TextButton(
            onPressed: () => setState(() => _selectedIds.clear()),
            child: const Text('Bỏ chọn'),
          ),
        ],
      ),
    );
  }

  void _togglePageSelection(List<SellerStockItem> paged, bool? checked) {
    setState(() {
      for (final p in paged) {
        if (checked == true) {
          _selectedIds.add(p.productId);
        } else {
          _selectedIds.remove(p.productId);
        }
      }
    });
  }

  void _toggleItemSelection(String productId, bool? checked) {
    setState(() {
      if (checked == true) {
        _selectedIds.add(productId);
      } else {
        _selectedIds.remove(productId);
      }
    });
  }

  String? _productThumbUrl(SellerStockItem item) {
    if (item.imageData?.trim().isNotEmpty ?? false) {
      return item.imageData!.trim();
    }
    return item.images.isNotEmpty ? item.images.first : null;
  }

}
