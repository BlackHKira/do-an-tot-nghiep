// lib/features/admin/admin_categories_screen.dart
// Màn hình Quản lý Danh mục Sản phẩm dành cho Admin.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/csv_exporter.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/category.dart';
import '../../repositories/admin_repository.dart';
import '../../repositories/seller_repository.dart';
import '../catalog/catalog_providers.dart';
import '../seller/seller_providers.dart';
import 'widgets/admin_ui_helpers.dart';
import 'widgets/category_products_dialog.dart';

class _CategoryStats {
  const _CategoryStats({
    this.totalProducts = 0,
    this.availableProducts = 0,
    this.outOfStockProducts = 0,
    this.totalStockUnits = 0,
    this.stockValue = 0,
    this.representativeImage,
    this.products = const [],
  });

  final int totalProducts;
  final int availableProducts;
  final int outOfStockProducts;
  final int totalStockUnits;
  final num stockValue;
  final String? representativeImage;
  final List<SellerStockItem> products;
}

class AdminCategoriesScreen extends ConsumerStatefulWidget {
  const AdminCategoriesScreen({super.key});

  @override
  ConsumerState<AdminCategoriesScreen> createState() =>
      _AdminCategoriesScreenState();
}

class _AdminCategoriesScreenState extends ConsumerState<AdminCategoriesScreen> {
  String _searchQuery = '';
  String _filterMode = 'all';

  Map<String, _CategoryStats> _computeStatsByCategory(
    List<SellerStockItem> allProducts,
  ) {
    final grouped = <String, List<SellerStockItem>>{};
    for (final item in allProducts) {
      grouped.putIfAbsent(item.categoryId, () => []).add(item);
    }
    return grouped.map((catId, list) {
      int available = 0, outOfStock = 0, units = 0;
      num value = 0;
      String? firstImg, preferredImg;
      for (final p in list) {
        if (p.isAvailable) available++;
        if (p.stockAvailable <= 0) outOfStock++;
        units += p.stockAvailable;
        value += p.price * p.stockAvailable;
        final candidate = (p.imageData?.trim().isNotEmpty ?? false)
            ? p.imageData!.trim()
            : (p.images.isNotEmpty && p.images.first.trim().isNotEmpty
                ? p.images.first.trim()
                : null);
        if (candidate != null) {
          firstImg ??= candidate;
          if (preferredImg == null && p.isAvailable && p.stockAvailable > 0) {
            preferredImg = candidate;
          }
        }
      }
      return MapEntry(
        catId,
        _CategoryStats(
          totalProducts: list.length,
          availableProducts: available,
          outOfStockProducts: outOfStock,
          totalStockUnits: units,
          stockValue: value,
          representativeImage: preferredImg ?? firstImg,
          products: list,
        ),
      );
    });
  }

  Future<void> _exportCsv(
    List<Category> categories,
    Map<String, _CategoryStats> statsMap,
  ) async {
    const headers = [
      'ID Danh mục',
      'Icon',
      'Tên danh mục',
      'Slug',
      'Thứ tự',
      'Trạng thái hiển thị',
      'Tổng sản phẩm',
      'Đang bán',
      'Hết hàng',
      'Tổng tồn kho (chiếc)',
      'Giá trị tồn kho (VNĐ)',
    ];
    final rows = categories.map((c) {
      final st = statsMap[c.id] ?? const _CategoryStats();
      return [
        c.id,
        c.icon ?? '',
        c.name,
        c.slug ?? '',
        c.sortOrder.toString(),
        c.isActive ? 'Đang hiển thị' : 'Đang tạm ẩn',
        st.totalProducts.toString(),
        st.availableProducts.toString(),
        st.outOfStockProducts.toString(),
        st.totalStockUnits.toString(),
        st.stockValue.round().toString(),
      ];
    }).toList();

    final downloaded = await CsvExporter.exportCsv(
      filename: 'dhhshop_danh_muc_${DateTime.now().millisecondsSinceEpoch}.csv',
      headers: headers,
      rows: rows,
    );
    if (!mounted) return;
    AppFeedback.showSnackBar(
      context,
      downloaded
          ? 'Đã xuất file CSV thống kê ${categories.length} danh mục.'
          : 'Đã sao chép bảng CSV vào bộ nhớ tạm.',
      backgroundColor: AppColors.ok,
    );
  }

  Future<void> _toggleActive(Category category) async {
    final nextActive = !category.isActive;
    await runAdminActorAction<void>(
      ref: ref,
      context: context,
      errorPrefix: 'Lỗi cập nhật hiển thị',
      successMessage: nextActive
          ? 'Đã bật hiển thị danh mục "${category.name}" trên cửa hàng.'
          : 'Đã tạm ẩn danh mục "${category.name}" khỏi trang cửa hàng.',
      successColor: nextActive ? AppColors.ok : const Color(0xFFD97706),
      action: (uid, email) =>
          ref.read(adminRepositoryProvider).toggleCategoryActive(
                categoryId: category.id,
                categoryName: category.name,
                nextActive: nextActive,
                adminUid: uid,
                adminEmail: email,
              ),
    );
  }

  void _openCategoryEditorDialog({Category? existing}) {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final slugCtrl = TextEditingController(text: existing?.slug ?? '');
    final sortCtrl =
        TextEditingController(text: (existing?.sortOrder ?? 10).toString());
    final iconCtrl = TextEditingController(text: existing?.icon ?? '📦');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final reasonCtrl = TextEditingController();
    bool isActive = existing?.isActive ?? true;
    const presetIcons = [
      '💻', '🖥️', '📱', '🎧', '⌨️', '🖱️', '💾', '🔌', '📷', '🎮', '⌚', '📡', '📦',
    ];

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (_, setDialogState) => AlertDialog(
          insetPadding: adminDialogInsetPadding(dialogCtx),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: adminDialogTitle(
            Icons.category_rounded,
            AppColors.brand600,
            existing == null ? 'Thêm danh mục sản phẩm' : 'Chỉnh sửa danh mục',
            fontSize: 18,
          ),
          content: adminDialogBody(
            maxWidth: 500,
            child: Form(
              key: formKey,
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: nameCtrl,
                      maxLength: 60,
                      decoration: const InputDecoration(
                        labelText: 'Tên danh mục *',
                        hintText: 'VD: Laptop Gaming, Card đồ hoạ VGA...',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Vui lòng nhập tên danh mục'
                          : null,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: TextFormField(
                            controller: slugCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Slug (tuỳ chọn)',
                              hintText: 'Tự tạo nếu để trống',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: sortCtrl,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Thứ tự',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Biểu tượng (Emoji Icon):',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final emoji in presetIcons)
                          InkWell(
                            onTap: () => setDialogState(() => iconCtrl.text = emoji),
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: iconCtrl.text == emoji
                                    ? AppColors.brand50
                                    : const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: iconCtrl.text == emoji
                                      ? AppColors.brand600
                                      : AppColors.line,
                                ),
                              ),
                              child: Text(emoji, style: const TextStyle(fontSize: 17)),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: descCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Mô tả danh mục (tuỳ chọn)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Hiển thị trên Trang chủ & Menu khách hàng',
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text(
                        'Tắt để tạm ẩn danh mục và các sản phẩm liên quan khỏi thanh điều hướng.',
                        style: TextStyle(fontSize: 11.5, color: AppColors.ink3),
                      ),
                      value: isActive,
                      onChanged: (v) => setDialogState(() => isActive = v),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: reasonCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Ghi chú / Lý do (ghi vào Audit Log)',
                        hintText: 'VD: Mở ngành hàng mới quý IV...',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ],
                ),
              ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Huỷ'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brand600,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final sortOrder = int.tryParse(sortCtrl.text.trim()) ?? 0;
                final savedName = nameCtrl.text.trim();
                Navigator.pop(dialogCtx);
                await runAdminActorAction<void>(
                  ref: ref,
                  context: context,
                  successMessage: existing == null
                      ? 'Đã thêm danh mục "$savedName".'
                      : 'Đã cập nhật danh mục "$savedName".',
                  action: (uid, email) =>
                      ref.read(adminRepositoryProvider).saveCategoryAdmin(
                            categoryId: existing?.id,
                            name: nameCtrl.text,
                            sortOrder: sortOrder,
                            icon: iconCtrl.text,
                            slug: slugCtrl.text,
                            description: descCtrl.text,
                            isActive: isActive,
                            adminUid: uid,
                            adminEmail: email,
                            reason: reasonCtrl.text,
                          ),
                );
              },
              child: Text(existing == null ? 'Tạo danh mục' : 'Lưu thay đổi'),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      for (final c in [nameCtrl, slugCtrl, sortCtrl, iconCtrl, descCtrl, reasonCtrl]) {
        c.dispose();
      }
    });
  }

  void _openMigrateDeleteDialog({
    required Category category,
    required _CategoryStats stats,
    required List<Category> allCategories,
  }) {
    final otherCats = allCategories.where((c) => c.id != category.id).toList();
    String? targetCatId = otherCats.isNotEmpty ? otherCats.first.id : null;
    bool deleteSource = true;
    final reasonCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (_, setDialogState) => AlertDialog(
          insetPadding: adminDialogInsetPadding(dialogCtx),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(
                stats.totalProducts > 0
                    ? Icons.drive_file_move_rounded
                    : Icons.delete_outline_rounded,
                color: stats.totalProducts > 0
                    ? const Color(0xFFD97706)
                    : AppColors.err,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  stats.totalProducts > 0
                      ? 'Chuyển sản phẩm & Xoá danh mục'
                      : 'Xoá danh mục "${category.name}"',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
                ),
              ),
            ],
          ),
          content: adminDialogBody(
            maxWidth: 480,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (stats.totalProducts > 0) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: adminCardDecoration(
                      color: AppColors.warnLight,
                      borderColor: const Color(0xFFFDE68A),
                      radius: 8,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.warning_amber_rounded,
                            color: Color(0xFFB45309), size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Danh mục "${category.name}" hiện đang có ${stats.totalProducts} sản phẩm. Để tránh làm mất liên kết dữ liệu, bạn phải chọn danh mục đích để chuyển toàn bộ sản phẩm sang trước khi xoá.',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF92400E),
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (otherCats.isEmpty)
                    const Text(
                      'Không còn danh mục khác để chuyển sản phẩm sang!',
                      style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                    )
                  else ...[
                    DropdownButtonFormField<String>(
                      value: targetCatId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText:
                            'Chuyển ${stats.totalProducts} sản phẩm sang danh mục *',
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: otherCats
                          .map((c) => DropdownMenuItem(
                                value: c.id,
                                child: Text('${c.icon ?? '📦'} ${c.name}'),
                              ))
                          .toList(),
                      onChanged: (v) => setDialogState(() => targetCatId = v),
                    ),
                    const SizedBox(height: 10),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: deleteSource,
                      onChanged: (v) =>
                          setDialogState(() => deleteSource = v ?? true),
                      title: Text(
                        'Xoá luôn danh mục "${category.name}" sau khi chuyển xong',
                        style: const TextStyle(fontSize: 13),
                      ),
                      controlAffinity: ListTileControlAffinity.leading,
                    ),
                  ],
                ] else
                  Text(
                    'Danh mục "${category.name}" chưa có sản phẩm nào. Bạn có chắc muốn xoá vĩnh viễn danh mục này không?',
                    style: const TextStyle(fontSize: 14, color: AppColors.ink2),
                  ),
                const SizedBox(height: 12),
                TextField(
                  controller: reasonCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Lý do thao tác (ghi vào Audit Log)',
                    hintText: 'VD: Gộp danh mục trùng lặp...',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Huỷ'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.err,
                foregroundColor: Colors.white,
              ),
              onPressed: (stats.totalProducts > 0 && targetCatId == null)
                  ? null
                  : () async {
                      final targetName = otherCats
                          .where((c) => c.id == targetCatId)
                          .firstOrNull
                          ?.name;
                      Navigator.pop(dialogCtx);
                      await runAdminActorAction<void>(
                        ref: ref,
                        context: context,
                        action: (uid, email) async {
                          final moved = await ref
                              .read(adminRepositoryProvider)
                              .migrateProductsAndDeleteCategory(
                                sourceCategoryId: category.id,
                                sourceCategoryName: category.name,
                                targetCategoryId: targetCatId,
                                targetCategoryName: targetName,
                                deleteSourceAfterMove:
                                    stats.totalProducts == 0 ? true : deleteSource,
                                adminUid: uid,
                                adminEmail: email,
                                reason: reasonCtrl.text,
                              );
                          if (mounted) {
                            AppFeedback.showSnackBar(
                              context,
                              moved > 0
                                  ? 'Đã chuyển $moved SP sang "$targetName"${deleteSource ? ' và xoá danh mục cũ' : ''}.'
                                  : 'Đã xoá danh mục "${category.name}".',
                              backgroundColor: AppColors.ok,
                            );
                          }
                        },
                      );
                    },
              child: Text(
                stats.totalProducts > 0
                    ? (deleteSource ? 'Chuyển SP & Xoá' : 'Chỉ chuyển SP')
                    : 'Xoá danh mục',
              ),
            ),
          ],
        ),
      ),
    ).whenComplete(reasonCtrl.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);
    final productsAsync = ref.watch(sellerProductsStreamProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: categoriesAsync.when(
        loading: () => const AppLoadingState(),
        error: (err, _) => AppErrorState(
          message: 'Không tải được danh mục: $err',
          onRetry: () => ref.invalidate(categoriesProvider),
        ),
        data: (categories) {
          final allProducts = productsAsync.value ?? const <SellerStockItem>[];
          final statsMap = _computeStatsByCategory(allProducts);
          final activeCats = categories.where((c) => c.isActive).length;
          final hiddenCats = categories.length - activeCats;
          final totalStockValue =
              statsMap.values.fold<num>(0, (acc, s) => acc + s.stockValue);
          final totalAssignedProducts =
              statsMap.values.fold<int>(0, (acc, s) => acc + s.totalProducts);

          final q = _searchQuery.trim().toLowerCase();
          final normQ = normalizeSearch(_searchQuery);
          final filtered = categories.where((c) {
            if (q.isNotEmpty) {
              final matchName = c.name.toLowerCase().contains(q) ||
                  (normQ.isNotEmpty && normalizeSearch(c.name).contains(normQ));
              if (!matchName &&
                  !c.id.toLowerCase().contains(q) &&
                  !(c.slug ?? '').toLowerCase().contains(q)) {
                return false;
              }
            }
            final st = statsMap[c.id] ?? const _CategoryStats();
            return switch (_filterMode) {
              'active' => c.isActive,
              'hidden' => !c.isActive,
              'out_of_stock' => st.outOfStockProducts > 0,
              'empty' => st.totalProducts == 0,
              _ => true,
            };
          }).toList()
            ..sort((a, b) {
              final cmp = a.sortOrder.compareTo(b.sortOrder);
              return cmp != 0 ? cmp : a.name.compareTo(b.name);
            });

          final isMobile = MediaQuery.sizeOf(context).width < 600;
          return ListView(
            padding: EdgeInsets.all(isMobile ? 14 : 24),
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Quản lý Danh mục Sản phẩm',
                        style: TextStyle(
                          fontSize: isMobile ? 20 : 24,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink1,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Theo dõi số lượng SP & giá trị tồn theo danh mục, bật/tắt hiển thị trên trang chủ và chuyển SP an toàn.',
                        style: TextStyle(fontSize: 13.5, color: AppColors.ink3),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: categories.isEmpty
                            ? null
                            : () => _exportCsv(filtered, statsMap),
                        icon: const Icon(Icons.download_rounded, size: 18),
                        label: const Text('Xuất CSV'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: () => _openCategoryEditorDialog(),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Thêm danh mục',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.brand600,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),
              LayoutBuilder(
                builder: (_, constraints) {
                  final w = constraints.maxWidth > 760
                      ? (constraints.maxWidth - 36) / 4
                      : (constraints.maxWidth - 12) / 2;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      AppMetricCard(
                        title: 'TỔNG DANH MỤC',
                        value: '${categories.length}',
                        subtitle: '$totalAssignedProducts sản phẩm thuộc DM',
                        icon: Icons.category_rounded,
                        color: const Color(0xFF3B82F6),
                        width: w,
                      ),
                      AppMetricCard(
                        title: 'ĐANG HIỂN THỊ',
                        value: '$activeCats',
                        subtitle: 'Hiển thị trên Trang chủ & Menu',
                        icon: Icons.visibility_rounded,
                        color: const Color(0xFF10B981),
                        width: w,
                      ),
                      AppMetricCard(
                        title: 'ĐANG TẠM ẨN',
                        value: '$hiddenCats',
                        subtitle: 'Ẩn khỏi storefront khách hàng',
                        icon: Icons.visibility_off_rounded,
                        color: AppColors.warn,
                        width: w,
                      ),
                      AppMetricCard(
                        title: 'GIÁ TRỊ TỒN KHO',
                        value: formatPrice(totalStockValue),
                        subtitle: 'Tính theo tồn khả dụng × giá bán',
                        icon: Icons.inventory_rounded,
                        color: const Color(0xFF8B5CF6),
                        width: w,
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 20),
              AppSearchFilterHeader(
                hintText: 'Tìm kiếm theo tên danh mục, slug hoặc ID...',
                onSearchChanged: (val) => setState(() => _searchQuery = val),
                padding: const EdgeInsets.all(16),
                filters: [
                  for (final (key, label) in [
                    ('all', 'Tất cả (${categories.length})'),
                    ('active', 'Đang hiển thị ($activeCats)'),
                    ('hidden', 'Đang tạm ẩn ($hiddenCats)'),
                    ('out_of_stock', 'Có SP hết hàng'),
                    ('empty', 'Danh mục trống (0 SP)'),
                  ])
                    AppFilterChip(
                      label: label,
                      isSelected: _filterMode == key,
                      onTap: () => setState(() => _filterMode = key),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                decoration: adminCardDecoration(radius: 12),
                child: filtered.isEmpty
                    ? const AppEmptyState(
                        icon: Icons.category_outlined,
                        title: 'Không có danh mục nào phù hợp bộ lọc.',
                      )
                    : LayoutBuilder(
                        builder: (_, constraints) {
                          final isCompact = constraints.maxWidth < 820;
                          return Column(
                            children: [
                              if (!isCompact)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 20, vertical: 14),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.vertical(
                                        top: Radius.circular(12)),
                                    border: Border(
                                        bottom: BorderSide(color: AppColors.line)),
                                  ),
                                  child: const Row(
                                    children: [
                                      SizedBox(
                                          width: 64,
                                          child: Text('THỨ TỰ', style: _colStyle)),
                                      Expanded(
                                          flex: 3,
                                          child: Text('DANH MỤC / SLUG', style: _colStyle)),
                                      Expanded(
                                          flex: 2,
                                          child: Text('SẢN PHẨM', style: _colStyle)),
                                      Expanded(
                                          flex: 2,
                                          child: Text('TỒN KHO & GIÁ TRỊ', style: _colStyle)),
                                      Expanded(
                                          flex: 2,
                                          child: Text('HIỂN THỊ', style: _colStyle)),
                                      SizedBox(
                                        width: 200,
                                        child: Text('THAO TÁC',
                                            style: _colStyle, textAlign: TextAlign.right),
                                      ),
                                    ],
                                  ),
                                ),
                              for (int i = 0; i < filtered.length; i++)
                                _CategoryRow(
                                  category: filtered[i],
                                  stats: statsMap[filtered[i].id] ??
                                      const _CategoryStats(),
                                  isCompact: isCompact,
                                  isLast: i == filtered.length - 1,
                                  onViewProducts: () => showDialog<void>(
                                    context: context,
                                    builder: (_) => CategoryProductsManagerDialog(
                                      category: filtered[i],
                                    ),
                                  ),
                                  onToggleActive: () => _toggleActive(filtered[i]),
                                  onEdit: () => _openCategoryEditorDialog(
                                      existing: filtered[i]),
                                  onMigrateOrDelete: () =>
                                      _openMigrateDeleteDialog(
                                    category: filtered[i],
                                    stats: statsMap[filtered[i].id] ??
                                        const _CategoryStats(),
                                    allCategories: categories,
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  static const _colStyle = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.bold,
    color: AppColors.ink3,
    letterSpacing: 0.5,
  );
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.category,
    required this.stats,
    required this.isCompact,
    required this.isLast,
    required this.onViewProducts,
    required this.onToggleActive,
    required this.onEdit,
    required this.onMigrateOrDelete,
  });

  final Category category;
  final _CategoryStats stats;
  final bool isCompact;
  final bool isLast;
  final VoidCallback onViewProducts;
  final VoidCallback onToggleActive;
  final VoidCallback onEdit;
  final VoidCallback onMigrateOrDelete;

  String? _resolveThumb() {
    if (category.imageData?.trim().isNotEmpty ?? false) {
      return category.imageData!.trim();
    }
    if (isCategoryImageSource(category.icon)) {
      return category.icon!.trim();
    }
    if (stats.representativeImage?.trim().isNotEmpty ?? false) {
      return stats.representativeImage!.trim();
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final activeColor =
        category.isActive ? const Color(0xFF10B981) : const Color(0xFFD97706);
    final activeBadge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: category.isActive ? const Color(0xFFECFDF5) : AppColors.warnLight,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(shape: BoxShape.circle, color: activeColor),
          ),
          const SizedBox(width: 5),
          Text(
            category.isActive ? 'Hiển thị' : 'Đang ẩn',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: category.isActive
                  ? const Color(0xFF047857)
                  : const Color(0xFFB45309),
            ),
          ),
        ],
      ),
    );

    final thumb = AdminCategoryThumb(
      rawImage: _resolveThumb(),
      emojiIcon: category.icon,
      fallbackIcon: fallbackCategoryIcon(category.id),
      size: 42,
    );

    return Container(
      padding: isCompact
          ? const EdgeInsets.all(14)
          : const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: category.isActive ? Colors.transparent : const Color(0xFFFFFBEB),
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
      ),
      child: isCompact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    thumb,
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(category.name,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 14.5)),
                          Text(
                            'Thứ tự: #${category.sortOrder} • ${stats.totalProducts} SP • Tồn: ${stats.totalStockUnits} (${formatPrice(stats.stockValue)})',
                            style: const TextStyle(fontSize: 12, color: AppColors.ink3),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    activeBadge,
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    OutlinedButton.icon(
                      onPressed: onViewProducts,
                      icon: const Icon(Icons.list_alt_rounded, size: 15),
                      label: Text('Xem ${stats.totalProducts} SP',
                          style: const TextStyle(fontSize: 12)),
                    ),
                    OutlinedButton.icon(
                      onPressed: onToggleActive,
                      icon: Icon(
                        category.isActive
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 15,
                      ),
                      label: Text(category.isActive ? 'Ẩn' : 'Hiện',
                          style: const TextStyle(fontSize: 12)),
                    ),
                    OutlinedButton.icon(
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined, size: 15),
                      label: const Text('Sửa', style: TextStyle(fontSize: 12)),
                    ),
                    OutlinedButton.icon(
                      onPressed: onMigrateOrDelete,
                      icon: Icon(
                        stats.totalProducts > 0
                            ? Icons.drive_file_move_outlined
                            : Icons.delete_outline,
                        size: 15,
                        color: AppColors.err,
                      ),
                      label: Text(
                        stats.totalProducts > 0 ? 'Chuyển & Xoá' : 'Xoá',
                        style: const TextStyle(fontSize: 12, color: AppColors.err),
                      ),
                    ),
                  ],
                ),
              ],
            )
          : Row(
              children: [
                SizedBox(
                  width: 64,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.bg,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text('#${category.sortOrder}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 12.5)),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Row(
                    children: [
                      thumb,
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              category.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: AppColors.ink1,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              'ID: ${category.id}${category.slug != null && category.slug!.isNotEmpty ? ' • /${category.slug}' : ''}',
                              style: const TextStyle(fontSize: 11.5, color: AppColors.ink3),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: InkWell(
                    onTap: onViewProducts,
                    borderRadius: BorderRadius.circular(6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${stats.totalProducts} sản phẩm',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: AppColors.brand600,
                          ),
                        ),
                        Text(
                          '${stats.availableProducts} đang bán${stats.outOfStockProducts > 0 ? ' • ${stats.outOfStockProducts} hết hàng' : ''}',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: stats.outOfStockProducts > 0
                                ? AppColors.err
                                : AppColors.ink3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${stats.totalStockUnits} chiếc',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 13)),
                      Text(formatPrice(stats.stockValue),
                          style: const TextStyle(fontSize: 11.5, color: AppColors.ink3)),
                    ],
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: activeBadge,
                  ),
                ),
                SizedBox(
                  width: 200,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      for (final (tooltip, icon, color, onTap) in [
                        (
                          'Xem danh sách sản phẩm thuộc danh mục',
                          Icons.list_alt_rounded,
                          const Color(0xFF475569),
                          onViewProducts,
                        ),
                        (
                          category.isActive
                              ? 'Tạm ẩn khỏi cửa hàng'
                              : 'Hiện lên cửa hàng',
                          category.isActive
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          category.isActive
                              ? const Color(0xFF059669)
                              : const Color(0xFFD97706),
                          onToggleActive,
                        ),
                        (
                          'Chỉnh sửa danh mục',
                          Icons.edit_outlined,
                          const Color(0xFF4338CA),
                          onEdit,
                        ),
                        (
                          stats.totalProducts > 0
                              ? 'Chuyển sản phẩm & Xoá danh mục'
                              : 'Xoá danh mục trống',
                          stats.totalProducts > 0
                              ? Icons.drive_file_move_outlined
                              : Icons.delete_outline_rounded,
                          AppColors.err,
                          onMigrateOrDelete,
                        ),
                      ])
                        Tooltip(
                          message: tooltip,
                          child: IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: onTap,
                            icon: Icon(icon, size: 18, color: color),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
