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

  Future<void> _openBatchPriceDialog(List<SellerStockItem> catProducts) async {
    final targets =
        catProducts.where((p) => _selectedIds.contains(p.productId)).toList();
    if (targets.isEmpty) return;
    final priceCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        insetPadding: adminDialogInsetPadding(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: adminDialogTitle(
          Icons.price_change_outlined,
          AppColors.flame,
          'Cập nhật giá hàng loạt (${targets.length} SP)',
        ),
        content: adminDialogBody(
          maxWidth: 440,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Áp dụng đồng giá niêm yết mới cho ${targets.length} sản phẩm đang chọn trong "${widget.category.name}".',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: priceCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: const [
                    ThousandsSeparatorInputFormatter(allowNegative: false),
                  ],
                  decoration: adminInputDecoration(
                    label: 'Đơn giá niêm yết mới (VNĐ) *',
                    hint: 'VD: 19.990.000',
                    suffixText: '₫',
                    isDense: true,
                  ),
                  validator: (v) {
                    final parsed =
                        num.tryParse((v ?? '').replaceAll('.', '').trim());
                    return (parsed == null || parsed < 0)
                        ? 'Vui lòng nhập giá hợp lệ (>= 0)'
                        : null;
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reasonCtrl,
                  decoration: adminInputDecoration(
                    label: 'Lý do điều chỉnh hàng loạt (Audit Log)',
                    hint: 'VD: Chiến dịch đồng giá Flash Sale...',
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Huỷ'),
          ),
          ElevatedButton(
            style: adminPrimaryButtonStyle(backgroundColor: AppColors.flame),
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final newPrice =
                  num.parse(priceCtrl.text.replaceAll('.', '').trim());
              final reason = reasonCtrl.text;
              Navigator.pop(ctx);
              setState(() => _isBusy = true);
              try {
                final (uid, email) =
                    await AdminRepository.readAdminActorFromRef(ref);
                final repo = ref.read(adminRepositoryProvider);
                for (final item in targets) {
                  await repo.quickUpdateProductPrice(
                    productId: item.productId,
                    productName: item.productName,
                    oldPrice: item.price,
                    newPrice: newPrice,
                    adminUid: uid,
                    adminEmail: email,
                    reason: reason,
                  );
                }
                ref.read(catalogRepositoryProvider).invalidateProductCache();
                if (mounted) {
                  setState(() => _selectedIds.clear());
                  AppFeedback.showSnackBar(
                    context,
                    'Đã cập nhật đồng giá ${formatPrice(newPrice)} cho ${targets.length} SP.',
                    backgroundColor: AppColors.emerald,
                  );
                }
              } catch (e) {
                if (mounted) {
                  AppFeedback.showSnackBar(context, 'Lỗi: $e', isError: true);
                }
              } finally {
                if (mounted) setState(() => _isBusy = false);
              }
            },
            child: const Text('Áp dụng giá mới'),
          ),
        ],
      ),
    ).whenComplete(() {
      priceCtrl.dispose();
      reasonCtrl.dispose();
    });
  }

  Future<void> _openQuickPriceDialog(SellerStockItem item) async {
    final priceCtrl = TextEditingController(text: formatThousands(item.price));
    final reasonCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        insetPadding: adminDialogInsetPadding(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: adminDialogTitle(
          Icons.sell_outlined,
          AppColors.navyPrimary,
          'Thay đổi giá nhanh',
        ),
        content: adminDialogBody(
          maxWidth: 420,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.productName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Giá hiện tại: ${formatPrice(item.price)}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: priceCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: const [
                    ThousandsSeparatorInputFormatter(allowNegative: false),
                  ],
                  decoration: adminInputDecoration(
                    label: 'Đơn giá niêm yết mới (VNĐ) *',
                    suffixText: '₫',
                    isDense: true,
                  ),
                  validator: (v) {
                    final parsed =
                        num.tryParse((v ?? '').replaceAll('.', '').trim());
                    return (parsed == null || parsed < 0)
                        ? 'Vui lòng nhập giá hợp lệ (>= 0)'
                        : null;
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reasonCtrl,
                  decoration: adminInputDecoration(
                    label: 'Lý do thay đổi giá (ghi Audit Log)',
                    hint: 'VD: Điều chỉnh giá khuyến mãi cuối tuần...',
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Huỷ'),
          ),
          ElevatedButton(
            style: adminPrimaryButtonStyle(),
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final newPrice =
                  num.parse(priceCtrl.text.replaceAll('.', '').trim());
              final reason = reasonCtrl.text;
              Navigator.pop(ctx);
              await runAdminActorAction<void>(
                ref: ref,
                context: context,
                errorPrefix: 'Lỗi cập nhật giá',
                successMessage:
                    'Đã cập nhật giá "${item.productName}" thành ${formatPrice(newPrice)}.',
                action: (uid, email) async {
                  await ref.read(adminRepositoryProvider).quickUpdateProductPrice(
                        productId: item.productId,
                        productName: item.productName,
                        oldPrice: item.price,
                        newPrice: newPrice,
                        adminUid: uid,
                        adminEmail: email,
                        reason: reason,
                      );
                  ref.read(catalogRepositoryProvider).invalidateProductCache();
                },
              );
            },
            child: const Text('Lưu giá mới'),
          ),
        ],
      ),
    ).whenComplete(() {
      priceCtrl.dispose();
      reasonCtrl.dispose();
    });
  }

  Future<void> _openMoveCategoryDialog({
    required List<String> productIds,
    required List<Category> allCategories,
    String? singleProductName,
  }) async {
    final targets =
        allCategories.where((c) => c.id != widget.category.id).toList();
    if (targets.isEmpty) {
      AppFeedback.showSnackBar(
        context,
        'Chưa có danh mục khác để chuyển sang.',
        backgroundColor: AppColors.inverseSurface,
      );
      return;
    }
    String targetId = targets.first.id;
    final reasonCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (_, setDialogState) => AlertDialog(
          backgroundColor: AppColors.card,
          surfaceTintColor: Colors.transparent,
          insetPadding: adminDialogInsetPadding(ctx),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: adminDialogTitle(
            Icons.drive_file_move_outlined,
            AppColors.navyPrimary,
            'Chuyển danh mục sản phẩm',
          ),
          content: adminDialogBody(
            maxWidth: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  singleProductName != null
                      ? 'Chuyển "$singleProductName" sang danh mục khác:'
                      : 'Chuyển ${productIds.length} sản phẩm đã chọn sang danh mục khác:',
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: targetId,
                  isExpanded: true,
                  decoration: adminInputDecoration(
                    label: 'Danh mục đích *',
                    isDense: true,
                  ),
                  items: targets
                      .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => targetId = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reasonCtrl,
                  decoration: adminInputDecoration(
                    label: 'Lý do chuyển danh mục (ghi Audit Log)',
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Huỷ'),
            ),
            ElevatedButton(
              style: adminPrimaryButtonStyle(),
              onPressed: () async {
                final targetName =
                    targets.firstWhere((c) => c.id == targetId).name;
                final reason = reasonCtrl.text;
                Navigator.pop(ctx);
                setState(() => _isBusy = true);
                try {
                  final (uid, email) =
                      await AdminRepository.readAdminActorFromRef(ref);
                  final moved = await ref
                      .read(adminRepositoryProvider)
                      .moveSelectedProductsCategory(
                        productIds: productIds,
                        targetCategoryId: targetId,
                        targetCategoryName: targetName,
                        adminUid: uid,
                        adminEmail: email,
                        reason: reason,
                      );
                  ref.read(catalogRepositoryProvider).invalidateProductCache();
                  setState(() => _selectedIds.clear());
                  if (mounted) {
                    AppFeedback.showSnackBar(
                      context,
                      'Đã chuyển $moved SP sang "$targetName".',
                      backgroundColor: AppColors.emerald,
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    AppFeedback.showSnackBar(context, 'Lỗi: $e', isError: true);
                  }
                } finally {
                  if (mounted) setState(() => _isBusy = false);
                }
              },
              child: const Text('Chuyển ngay'),
            ),
          ],
        ),
      ),
    ).whenComplete(reasonCtrl.dispose);
  }

  Future<void> _confirmDeleteProduct(SellerStockItem item) async {
    final hasReserved = item.stockReserved > 0;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        insetPadding: adminDialogInsetPadding(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: adminDialogTitle(
          Icons.warning_amber_rounded,
          AppColors.crimson,
          'Xoá vĩnh viễn sản phẩm',
          fontSize: 18,
        ),
        content: adminDialogBody(
          maxWidth: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bạn có chắc muốn xoá "${item.productName}" (SKU: ${item.sku.isNotEmpty ? item.sku : item.productId})?',
                style: const TextStyle(fontSize: 14, color: AppColors.onSurface),
              ),
              if (hasReserved) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.crimsonBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '⛔ Sản phẩm đang có ${item.stockReserved} mặt hàng giữ chỗ trong đơn chưa hoàn tất. Không thể xoá — hãy dùng "Tạm ẩn".',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.onCrimsonBg,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Huỷ'),
          ),
          ElevatedButton(
            style: adminPrimaryButtonStyle(backgroundColor: AppColors.crimson),
            onPressed: hasReserved ? null : () => Navigator.pop(ctx, true),
            child: const Text('Xoá vĩnh viễn'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await runAdminActorAction<void>(
      ref: ref,
      context: context,
      errorPrefix: 'Lỗi xoá sản phẩm',
      successMessage: 'Đã xoá sản phẩm "${item.productName}".',
      successColor: AppColors.crimson,
      action: (uid, email) async {
        await ref.read(sellerRepositoryProvider).deleteProduct(
              item: item,
              adminUid: uid,
              adminEmail: email,
            );
        ref.read(catalogRepositoryProvider).invalidateProductCache();
        setState(() => _selectedIds.remove(item.productId));
      },
    );
  }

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

  Widget _buildSkuPill(SellerStockItem item) {
    return InkWell(
      onTap: () => _copyText(
        item.sku.isNotEmpty ? item.sku : item.productId,
        'mã SKU',
      ),
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: adminCardDecoration(
          color: AppColors.surfaceLow,
          radius: 6,
          shadow: false,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                item.sku.isNotEmpty ? item.sku : '---',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.copy_rounded, size: 12, color: AppColors.outline),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceTrigger(SellerStockItem item) {
    final range = item.priceRange;
    final hasRange = range.minPrice != range.maxPrice;
    return InkWell(
      onTap: () => _openQuickPriceDialog(item),
      borderRadius: BorderRadius.circular(6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasRange
                      ? '${formatPrice(range.minPrice)} - ${formatPrice(range.maxPrice)}'
                      : formatPrice(item.price),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: AppColors.flame,
                  ),
                ),
                if (hasRange)
                  Text(
                    '${item.options.length} nhóm phân loại',
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.navyPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          const Tooltip(
            message: 'Bấm để thay đổi giá nhanh',
            child: Icon(
              Icons.edit_outlined,
              size: 14,
              color: AppColors.navyPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStockInfo(SellerStockItem item) {
    final stockFg = item.isOutOfStock
        ? AppColors.crimson
        : (item.isLowStock ? AppColors.amberWarn : AppColors.emerald);
    final stockBg = item.isOutOfStock
        ? AppColors.crimsonBg
        : (item.isLowStock ? AppColors.amberBg : AppColors.emeraldBg);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 5,
      runSpacing: 4,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: stockBg,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            '${item.stockAvailable}',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 12.5,
              color: stockFg,
            ),
          ),
        ),
        Text(
          '(Kho: ${item.stockOnHand} | Đặt: ${item.stockReserved})',
          style: const TextStyle(fontSize: 11, color: AppColors.outline),
        ),
      ],
    );
  }

  Widget _buildSoldBadge(int soldCount) => adminPillBadge(
        '$soldCount sp',
        fg: soldCount > 0 ? AppColors.emerald : AppColors.outline,
        bg: soldCount > 0 ? AppColors.emeraldBg : AppColors.surfaceLow,
        borderColor: soldCount > 0
            ? AppColors.emerald.withValues(alpha: 0.25)
            : AppColors.line,
        radius: 6,
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      );

  Widget _buildAvailabilityPill(SellerStockItem item) => InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => _toggleAvailability(item),
        child: adminPillBadge(
          item.isAvailable ? 'Đang bán' : 'Tạm ẩn',
          icon: item.isAvailable
              ? Icons.check_circle_outline_rounded
              : Icons.visibility_off_outlined,
          fg: item.isAvailable ? AppColors.emerald : AppColors.onSurfaceVariant,
          bg: item.isAvailable ? AppColors.emeraldBg : AppColors.surfaceLow,
          borderColor: item.isAvailable
              ? AppColors.emerald.withValues(alpha: 0.25)
              : AppColors.line,
          radius: 999,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        ),
      );

  List<Widget> _buildActionButtons({
    required SellerStockItem item,
    required int soldCount,
    required List<Category> allCategories,
  }) {
    return [
      for (final (tooltip, icon, color, onTap) in [
        (
          'Xem chi tiết sản phẩm',
          Icons.visibility_outlined,
          AppColors.navyPrimary,
          () => showDialog<void>(
                context: context,
                builder: (_) => SellerProductDetailDialog(
                  item: item,
                  soldCount: soldCount,
                ),
              ),
        ),
        (
          'Sửa đầy đủ thông tin, giá, ảnh, biến thể',
          Icons.edit_outlined,
          AppColors.tertiaryContainer,
          () => showDialog<void>(
                context: context,
                barrierDismissible: false,
                builder: (_) => SellerProductFormDialog(item: item),
              ),
        ),
        (
          'Điều chỉnh kho nhanh (+/-)',
          Icons.add_shopping_cart_rounded,
          AppColors.emerald,
          () => showSellerQuickStockDialog(context, ref, item),
        ),
        (
          'Chuyển sang danh mục khác',
          Icons.drive_file_move_outlined,
          AppColors.amberWarn,
          () => _openMoveCategoryDialog(
                productIds: [item.productId],
                allCategories: allCategories,
                singleProductName: item.productName,
              ),
        ),
        (
          'Xoá sản phẩm',
          Icons.delete_outline_rounded,
          AppColors.crimson,
          () => _confirmDeleteProduct(item),
        ),
      ])
        IconButton(
          tooltip: tooltip,
          visualDensity: VisualDensity.compact,
          icon: Icon(icon, size: 18, color: color),
          onPressed: onTap,
        ),
    ];
  }

  Widget _buildTable({
    required List<SellerStockItem> paged,
    required Map<String, int> salesMap,
    required List<Category> allCategories,
    required bool isAllPageSelected,
  }) {
    const headerLabels = [
      'Sản phẩm',
      'Mã SKU',
      'Đơn giá niêm yết',
      'Tồn kho khả dụng',
      'Đã bán',
      'Trạng thái',
      'Thao tác',
    ];
    return LayoutBuilder(
      builder: (_, constraints) {
        if (constraints.maxWidth < 760) {
          return _buildMobileProductList(
            paged: paged,
            salesMap: salesMap,
            allCategories: allCategories,
            isAllPageSelected: isAllPageSelected,
          );
        }
        const minTableW = 1100.0;
        final scrollable = constraints.maxWidth < minTableW;
        final table = SizedBox(
          width: scrollable ? minTableW : constraints.maxWidth,
          child: Table(
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            columnWidths: const {
              0: FixedColumnWidth(44),
              1: FlexColumnWidth(3.1),
              2: FlexColumnWidth(1.3),
              3: FlexColumnWidth(1.8),
              4: FlexColumnWidth(1.9),
              5: FixedColumnWidth(92),
              6: FixedColumnWidth(154),
              7: FixedColumnWidth(214),
            },
            border: const TableBorder(
              horizontalInside: BorderSide(color: AppColors.line, width: 1),
              verticalInside: BorderSide(color: AppColors.surfaceLow, width: 1),
            ),
            children: [
              TableRow(
                decoration: const BoxDecoration(color: AppColors.canvas),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                    child: Checkbox(
                      value: isAllPageSelected,
                      tristate: !isAllPageSelected &&
                          paged.any((p) => _selectedIds.contains(p.productId)),
                      activeColor: AppColors.navyPrimary,
                      onChanged: (checked) => _togglePageSelection(paged, checked),
                    ),
                  ),
                  for (var i = 0; i < headerLabels.length; i++)
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: i == 0 ? 12 : 10,
                        vertical: 12,
                      ),
                      child: Text(
                        headerLabels[i],
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
              ...paged.map((item) => _buildRow(
                    item: item,
                    soldCount: salesMap[item.productId] ?? 0,
                    allCategories: allCategories,
                  )),
            ],
          ),
        );
        return scrollable
            ? SingleChildScrollView(scrollDirection: Axis.horizontal, child: table)
            : table;
      },
    );
  }

  Widget _buildMobileProductList({
    required List<SellerStockItem> paged,
    required Map<String, int> salesMap,
    required List<Category> allCategories,
    required bool isAllPageSelected,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: const BoxDecoration(
            color: AppColors.surfaceLow,
            border: Border(bottom: BorderSide(color: AppColors.line)),
          ),
          child: Row(
            children: [
              Checkbox(
                value: isAllPageSelected,
                tristate: !isAllPageSelected &&
                    paged.any((p) => _selectedIds.contains(p.productId)),
                activeColor: AppColors.navyPrimary,
                onChanged: (checked) => _togglePageSelection(paged, checked),
              ),
              const Expanded(
                child: Text(
                  'Chọn tất cả trang này',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              if (_selectedIds.isNotEmpty)
                Text(
                  'Đã chọn ${_selectedIds.length}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: AppColors.navyPrimary,
                  ),
                ),
            ],
          ),
        ),
        for (int i = 0; i < paged.length; i++)
          _buildMobileProductCard(
            item: paged[i],
            soldCount: salesMap[paged[i].productId] ?? 0,
            allCategories: allCategories,
            isLast: i == paged.length - 1,
          ),
      ],
    );
  }

  Widget _buildMobileProductCard({
    required SellerStockItem item,
    required int soldCount,
    required List<Category> allCategories,
    required bool isLast,
  }) {
    final isSelected = _selectedIds.contains(item.productId);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isSelected ? AppColors.surfaceLow : Colors.transparent,
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                visualDensity: VisualDensity.compact,
                value: isSelected,
                activeColor: AppColors.navyPrimary,
                onChanged: (c) => _toggleItemSelection(item.productId, c),
              ),
              AdminCategoryThumb(
                rawImage: _productThumbUrl(item),
                fallbackIcon: fallbackCategoryIcon(widget.category.id),
                size: 44,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: InkWell(
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (_) => SellerProductDetailDialog(
                      item: item,
                      soldCount: soldCount,
                    ),
                  ),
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
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _buildSkuPill(item),
                          _buildAvailabilityPill(item),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _buildPriceTrigger(item),
              _buildStockInfo(item),
              _buildSoldBadge(soldCount),
            ],
          ),
          const SizedBox(height: 6),
          const Divider(height: 1, color: AppColors.surfaceContainer),
          const SizedBox(height: 2),
          Wrap(
            spacing: 2,
            runSpacing: 2,
            alignment: WrapAlignment.end,
            children: _buildActionButtons(
              item: item,
              soldCount: soldCount,
              allCategories: allCategories,
            ),
          ),
        ],
      ),
    );
  }

  TableRow _buildRow({
    required SellerStockItem item,
    required int soldCount,
    required List<Category> allCategories,
  }) {
    final isSelected = _selectedIds.contains(item.productId);
    final prodImg = _productThumbUrl(item);

    return TableRow(
      decoration: BoxDecoration(
        color: isSelected ? AppColors.surfaceLow : Colors.transparent,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Checkbox(
            value: isSelected,
            activeColor: AppColors.navyPrimary,
            onChanged: (checked) => _toggleItemSelection(item.productId, checked),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: InkWell(
            onTap: () => showDialog<void>(
              context: context,
              builder: (_) => SellerProductDetailDialog(
                item: item,
                soldCount: soldCount,
              ),
            ),
            child: Row(
              children: [
                AdminCategoryThumb(
                  rawImage: prodImg,
                  fallbackIcon: fallbackCategoryIcon(widget.category.id),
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
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'ID: ${item.productId}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.outline,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Align(
            alignment: Alignment.centerLeft,
            child: _buildSkuPill(item),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: _buildPriceTrigger(item),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: _buildStockInfo(item),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: _buildSoldBadge(soldCount),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: _buildAvailabilityPill(item),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: _buildActionButtons(
              item: item,
              soldCount: soldCount,
              allCategories: allCategories,
            ),
          ),
        ),
      ],
    );
  }
}
