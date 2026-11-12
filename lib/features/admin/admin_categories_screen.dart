// lib/features/admin/admin_categories_screen.dart
// Màn hình Quản lý Danh mục Sản phẩm nâng cao dành cho Admin:
// - Thống kê chi tiết theo từng danh mục (số sản phẩm, đang bán, hết hàng, tổng tồn kho & giá trị tồn)
// - Thêm / Sửa / Bật-Tắt ẩn-hiện danh mục trên storefront (kèm emoji icon picker & thứ tự hiển thị)
// - Bảo vệ xoá nhầm: bắt buộc chuyển toàn bộ sản phẩm sang danh mục khác trước khi xoá danh mục có SP
// - Xem nhanh sản phẩm trong danh mục & Xuất CSV thống kê danh mục
// - Mọi thao tác đều ghi nhật ký kiểm toán audit_logs.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/csv_exporter.dart';
import '../../core/format.dart';
import '../../core/image_cache_helper.dart';
import '../../core/theme.dart';
import '../../models/category.dart';
import '../../repositories/admin_repository.dart';
import '../../repositories/seller_repository.dart';
import '../catalog/catalog_providers.dart';
import '../seller/seller_products_screen.dart';
import '../seller/seller_providers.dart';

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
  String _filterMode = 'all'; // all, active, hidden, out_of_stock, empty

  Map<String, _CategoryStats> _computeStatsByCategory(
    List<SellerStockItem> allProducts,
  ) {
    final grouped = <String, List<SellerStockItem>>{};
    for (final item in allProducts) {
      grouped.putIfAbsent(item.categoryId, () => []).add(item);
    }
    return grouped.map((catId, list) {
      int available = 0;
      int outOfStock = 0;
      int units = 0;
      num value = 0;
      String? firstValidImage;
      String? preferredActiveImage;

      for (final p in list) {
        if (p.isAvailable) available++;
        if (p.stockAvailable <= 0) outOfStock++;
        units += p.stockAvailable;
        value += p.price * p.stockAvailable;

        final candidate = (p.imageData != null && p.imageData!.trim().isNotEmpty)
            ? p.imageData!.trim()
            : (p.images.isNotEmpty && p.images.first.trim().isNotEmpty
                ? p.images.first.trim()
                : null);
        if (candidate != null) {
          firstValidImage ??= candidate;
          if (preferredActiveImage == null && p.isAvailable && p.stockAvailable > 0) {
            preferredActiveImage = candidate;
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
          representativeImage: preferredActiveImage ?? firstValidImage,
          products: list,
        ),
      );
    });
  }

  Future<(String uid, String email)> _currentAdmin() {
    return AdminRepository.readAdminActorFromRef(ref);
  }

  Future<void> _exportCsv(
    List<Category> categories,
    Map<String, _CategoryStats> statsMap,
  ) async {
    final headers = [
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          downloaded
              ? 'Đã xuất file CSV thống kê ${categories.length} danh mục.'
              : 'Đã sao chép bảng CSV vào bộ nhớ tạm.',
        ),
        backgroundColor: const Color(0xFF10B981),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);
    final productsAsync = ref.watch(sellerProductsStreamProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: categoriesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, color: AppColors.errDark, size: 48),
              const SizedBox(height: 12),
              Text(
                'Không tải được danh mục: $err',
                style: const TextStyle(color: AppColors.ink1, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () => ref.invalidate(categoriesProvider),
                child: const Text('Thử lại'),
              ),
            ],
          ),
        ),
        data: (categories) {
          final allProducts = productsAsync.value ?? const <SellerStockItem>[];
          final statsMap = _computeStatsByCategory(allProducts);

          final totalCats = categories.length;
          final activeCats = categories.where((c) => c.isActive).length;
          final hiddenCats = categories.where((c) => !c.isActive).length;
          final totalStockValue = statsMap.values.fold<num>(
            0,
            (acc, s) => acc + s.stockValue,
          );
          final totalAssignedProducts = statsMap.values.fold<int>(
            0,
            (acc, s) => acc + s.totalProducts,
          );

          final q = _searchQuery.trim().toLowerCase();
          final normQ = normalizeSearch(_searchQuery);
          final filtered = categories.where((c) {
            if (q.isNotEmpty) {
              final matchName = c.name.toLowerCase().contains(q) ||
                  (normQ.isNotEmpty && normalizeSearch(c.name).contains(normQ));
              final matchId = c.id.toLowerCase().contains(q);
              final matchSlug = (c.slug ?? '').toLowerCase().contains(q);
              if (!matchName && !matchId && !matchSlug) return false;
            }
            final st = statsMap[c.id] ?? const _CategoryStats();
            switch (_filterMode) {
              case 'active':
                return c.isActive;
              case 'hidden':
                return !c.isActive;
              case 'out_of_stock':
                return st.outOfStockProducts > 0;
              case 'empty':
                return st.totalProducts == 0;
              default:
                return true;
            }
          }).toList()
            ..sort((a, b) {
              final cmp = a.sortOrder.compareTo(b.sortOrder);
              return cmp != 0 ? cmp : a.name.compareTo(b.name);
            });

          final isMobile = MediaQuery.sizeOf(context).width < 600;

          return ListView(
            padding: EdgeInsets.all(isMobile ? 14 : 24),
            children: [
              // Header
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
                          color: const Color(0xFF0F172A),
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Theo dõi số lượng SP & giá trị tồn theo danh mục, bật/tắt hiển thị trên trang chủ và chuyển SP an toàn.',
                        style: TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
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
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: () => _openCategoryEditorDialog(),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text(
                          'Thêm danh mục',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.brand600,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Metric cards
              LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth > 760;
                  final w = isWide
                      ? (constraints.maxWidth - 36) / 4
                      : (constraints.maxWidth - 12) / 2;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _CategoryMetricCard(
                        title: 'TỔNG DANH MỤC',
                        value: '$totalCats',
                        subtitle: '$totalAssignedProducts sản phẩm thuộc DM',
                        icon: Icons.category_rounded,
                        color: const Color(0xFF3B82F6),
                        width: w,
                      ),
                      _CategoryMetricCard(
                        title: 'ĐANG HIỂN THỊ',
                        value: '$activeCats',
                        subtitle: 'Hiển thị trên Trang chủ & Menu',
                        icon: Icons.visibility_rounded,
                        color: const Color(0xFF10B981),
                        width: w,
                      ),
                      _CategoryMetricCard(
                        title: 'ĐANG TẠM ẨN',
                        value: '$hiddenCats',
                        subtitle: 'Ẩn khỏi storefront khách hàng',
                        icon: Icons.visibility_off_rounded,
                        color: const Color(0xFFF59E0B),
                        width: w,
                      ),
                      _CategoryMetricCard(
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

              // Search + Filter Chips
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      decoration: InputDecoration(
                        hintText: 'Tìm kiếm theo tên danh mục, slug hoặc ID...',
                        hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
                        prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF64748B)),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                      ),
                      onChanged: (val) => setState(() => _searchQuery = val),
                    ),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _CatFilterChip(
                            label: 'Tất cả ($totalCats)',
                            isSelected: _filterMode == 'all',
                            onTap: () => setState(() => _filterMode = 'all'),
                          ),
                          const SizedBox(width: 8),
                          _CatFilterChip(
                            label: 'Đang hiển thị ($activeCats)',
                            isSelected: _filterMode == 'active',
                            onTap: () => setState(() => _filterMode = 'active'),
                          ),
                          const SizedBox(width: 8),
                          _CatFilterChip(
                            label: 'Đang tạm ẩn ($hiddenCats)',
                            isSelected: _filterMode == 'hidden',
                            onTap: () => setState(() => _filterMode = 'hidden'),
                          ),
                          const SizedBox(width: 8),
                          _CatFilterChip(
                            label: 'Có SP hết hàng',
                            isSelected: _filterMode == 'out_of_stock',
                            onTap: () => setState(() => _filterMode = 'out_of_stock'),
                          ),
                          const SizedBox(width: 8),
                          _CatFilterChip(
                            label: 'Danh mục trống (0 SP)',
                            isSelected: _filterMode == 'empty',
                            onTap: () => setState(() => _filterMode = 'empty'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Table / Cards
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: filtered.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(
                          child: Text(
                            'Không có danh mục nào phù hợp bộ lọc.',
                            style: TextStyle(color: Color(0xFF64748B), fontSize: 15),
                          ),
                        ),
                      )
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          final isCompact = constraints.maxWidth < 820;
                          return Column(
                            children: [
                              if (!isCompact)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 14,
                                  ),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.vertical(
                                      top: Radius.circular(12),
                                    ),
                                    border: Border(
                                      bottom: BorderSide(color: Color(0xFFE2E8F0)),
                                    ),
                                  ),
                                  child: const Row(
                                    children: [
                                      SizedBox(
                                        width: 64,
                                        child: Text('THỨ TỰ', style: _colStyle),
                                      ),
                                      Expanded(
                                        flex: 3,
                                        child: Text('DANH MỤC / SLUG', style: _colStyle),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Text('SẢN PHẨM', style: _colStyle),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Text('TỒN KHO & GIÁ TRỊ', style: _colStyle),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Text('HIỂN THỊ', style: _colStyle),
                                      ),
                                      SizedBox(
                                        width: 200,
                                        child: Text(
                                          'THAO TÁC',
                                          style: _colStyle,
                                          textAlign: TextAlign.right,
                                        ),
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
                                  onViewProducts: () => _openCategoryProductsDialog(
                                    filtered[i],
                                    statsMap[filtered[i].id] ??
                                        const _CategoryStats(),
                                  ),
                                  onToggleActive: () => _toggleActive(filtered[i]),
                                  onEdit: () => _openCategoryEditorDialog(
                                    existing: filtered[i],
                                  ),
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
    color: Color(0xFF64748B),
    letterSpacing: 0.5,
  );

  Future<void> _toggleActive(Category category) async {
    final nextActive = !category.isActive;
    try {
      final (uid, email) = await _currentAdmin();
      await ref.read(adminRepositoryProvider).toggleCategoryActive(
            categoryId: category.id,
            categoryName: category.name,
            nextActive: nextActive,
            adminUid: uid,
            adminEmail: email,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nextActive
                ? 'Đã bật hiển thị danh mục "${category.name}" trên cửa hàng.'
                : 'Đã tạm ẩn danh mục "${category.name}" khỏi trang cửa hàng.',
          ),
          backgroundColor: nextActive ? const Color(0xFF10B981) : const Color(0xFFF59E0B),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi cập nhật hiển thị: $e'), backgroundColor: Colors.red),
      );
    }
  }

  void _openCategoryProductsDialog(Category category, _CategoryStats stats) {
    showDialog(
      context: context,
      builder: (ctx) => _CategoryProductsManagerDialog(category: category),
    );
  }

  void _openCategoryEditorDialog({Category? existing}) {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final slugCtrl = TextEditingController(text: existing?.slug ?? '');
    final sortCtrl =
        TextEditingController(text: (existing?.sortOrder ?? 10).toString());
    final iconCtrl = TextEditingController(text: existing?.icon ?? '💻');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final reasonCtrl = TextEditingController();
    bool isActive = existing?.isActive ?? true;

    const presetIcons = [
      '💻', '🖥️', '📱', '🎧', '⌨️', '🖱️', '💾', '🔌', '📷', '🎮', '⌚', '📡', '📦',
    ];

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              const Icon(Icons.category_rounded, color: AppColors.brand600),
              const SizedBox(width: 10),
              Text(
                existing == null ? 'Thêm danh mục sản phẩm' : 'Chỉnh sửa danh mục',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
              ),
            ],
          ),
          content: SizedBox(
            width: 500,
            child: SingleChildScrollView(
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
                                    ? const Color(0xFFEFF6FF)
                                    : const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: iconCtrl.text == emoji
                                      ? AppColors.brand600
                                      : const Color(0xFFE2E8F0),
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
                        style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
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

                Navigator.pop(dialogCtx);
                try {
                  final (uid, email) = await _currentAdmin();
                  await ref.read(adminRepositoryProvider).saveCategoryAdmin(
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
                      );
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          existing == null
                              ? 'Đã thêm danh mục "${nameCtrl.text.trim()}".'
                              : 'Đã cập nhật danh mục "${nameCtrl.text.trim()}".',
                        ),
                        backgroundColor: const Color(0xFF10B981),
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red),
                    );
                  }
                }
              },
              child: Text(existing == null ? 'Tạo danh mục' : 'Lưu thay đổi'),
            ),
          ],
        ),
      ),
    );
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

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(
                stats.totalProducts > 0
                    ? Icons.drive_file_move_rounded
                    : Icons.delete_outline_rounded,
                color: stats.totalProducts > 0
                    ? const Color(0xFFD97706)
                    : const Color(0xFFDC2626),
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
          content: SizedBox(
            width: 480,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (stats.totalProducts > 0) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          color: Color(0xFFB45309),
                          size: 20,
                        ),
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
                      decoration: const InputDecoration(
                        labelText: 'Chuyển ${0} sản phẩm sang danh mục *',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ).copyWith(
                        labelText:
                            'Chuyển ${stats.totalProducts} sản phẩm sang danh mục *',
                      ),
                      items: otherCats
                          .map(
                            (c) => DropdownMenuItem(
                              value: c.id,
                              child: Text('${c.icon ?? '📦'} ${c.name}'),
                            ),
                          )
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
                    style: const TextStyle(fontSize: 14, color: Color(0xFF334155)),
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
                backgroundColor: const Color(0xFFDC2626),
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
                      try {
                        final (uid, email) = await _currentAdmin();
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
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                moved > 0
                                    ? 'Đã chuyển $moved SP sang "$targetName"${deleteSource ? ' và xoá danh mục cũ' : ''}.'
                                    : 'Đã xoá danh mục "${category.name}".',
                              ),
                              backgroundColor: const Color(0xFF10B981),
                            ),
                          );
                        }
                      } catch (e) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Lỗi: $e'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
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
    );
  }
}

class _CategoryMetricCard extends StatelessWidget {
  const _CategoryMetricCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.width,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF64748B),
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: color,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CatFilterChip extends StatelessWidget {
  const _CatFilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : const Color(0xFF475569),
          ),
        ),
      ),
    );
  }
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

  @override
  Widget build(BuildContext context) {
    final activeBadge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: category.isActive ? const Color(0xFFECFDF5) : const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: category.isActive
                  ? const Color(0xFF10B981)
                  : const Color(0xFFD97706),
            ),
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

    if (isCompact) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: category.isActive ? Colors.transparent : const Color(0xFFFFFBEB),
          border: isLast ? null : const Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _FirestoreThumb(
                  rawImage: _resolveCategoryThumb(category, stats),
                  emojiIcon: category.icon,
                  fallbackIcon: _fallbackCategoryIcon(category.id),
                  size: 42,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category.name,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                      ),
                      Text(
                        'Thứ tự: #${category.sortOrder} • ${stats.totalProducts} SP • Tồn: ${stats.totalStockUnits} (${formatPrice(stats.stockValue)})',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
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
                  label: Text('Xem ${stats.totalProducts} SP', style: const TextStyle(fontSize: 12)),
                ),
                OutlinedButton.icon(
                  onPressed: onToggleActive,
                  icon: Icon(
                    category.isActive ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                    size: 15,
                  ),
                  label: Text(category.isActive ? 'Ẩn' : 'Hiện', style: const TextStyle(fontSize: 12)),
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
                    color: const Color(0xFFDC2626),
                  ),
                  label: Text(
                    stats.totalProducts > 0 ? 'Chuyển & Xoá' : 'Xoá',
                    style: const TextStyle(fontSize: 12, color: Color(0xFFDC2626)),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: category.isActive ? Colors.transparent : const Color(0xFFFFFBEB),
        border: isLast ? null : const Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 64,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '#${category.sortOrder}',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Row(
              children: [
                _FirestoreThumb(
                  rawImage: _resolveCategoryThumb(category, stats),
                  emojiIcon: category.icon,
                  fallbackIcon: _fallbackCategoryIcon(category.id),
                  size: 42,
                ),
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
                          color: Color(0xFF0F172A),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'ID: ${category.id}${category.slug != null && category.slug!.isNotEmpty ? ' • /${category.slug}' : ''}',
                        style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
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
                          ? const Color(0xFFDC2626)
                          : const Color(0xFF64748B),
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
                Text(
                  '${stats.totalStockUnits} chiếc',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                Text(
                  formatPrice(stats.stockValue),
                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                ),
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
                Tooltip(
                  message: 'Xem danh sách sản phẩm thuộc danh mục',
                  child: IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: onViewProducts,
                    icon: const Icon(Icons.list_alt_rounded, size: 18, color: Color(0xFF475569)),
                  ),
                ),
                Tooltip(
                  message: category.isActive ? 'Tạm ẩn khỏi cửa hàng' : 'Hiện lên cửa hàng',
                  child: IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: onToggleActive,
                    icon: Icon(
                      category.isActive
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 18,
                      color: category.isActive
                          ? const Color(0xFF059669)
                          : const Color(0xFFD97706),
                    ),
                  ),
                ),
                Tooltip(
                  message: 'Chỉnh sửa danh mục',
                  child: IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 18, color: Color(0xFF4338CA)),
                  ),
                ),
                Tooltip(
                  message: stats.totalProducts > 0
                      ? 'Chuyển sản phẩm & Xoá danh mục'
                      : 'Xoá danh mục trống',
                  child: IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: onMigrateOrDelete,
                    icon: Icon(
                      stats.totalProducts > 0
                          ? Icons.drive_file_move_outlined
                          : Icons.delete_outline_rounded,
                      size: 18,
                      color: const Color(0xFFDC2626),
                    ),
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

bool _isImageSourceString(String? value) {
  if (value == null) return false;
  final trimmed = value.trim();
  return trimmed.startsWith('http://') ||
      trimmed.startsWith('https://') ||
      trimmed.startsWith('assets/') ||
      trimmed.startsWith('/assets/') ||
      trimmed.startsWith('data:image');
}

String? _resolveCategoryThumb(Category category, _CategoryStats stats) {
  if (category.imageData != null && category.imageData!.trim().isNotEmpty) {
    return category.imageData!.trim();
  }
  if (_isImageSourceString(category.icon)) {
    return category.icon!.trim();
  }
  if (stats.representativeImage != null &&
      stats.representativeImage!.trim().isNotEmpty) {
    return stats.representativeImage!.trim();
  }
  return null;
}

IconData _fallbackCategoryIcon(String categoryId) {
  switch (categoryId) {
    case 'dien-thoai':
      return Icons.phone_iphone_rounded;
    case 'laptop':
      return Icons.laptop_mac_rounded;
    case 'may-tinh-bang':
      return Icons.tablet_mac_rounded;
    case 'linh-kien-pc':
      return Icons.memory_rounded;
    case 'pc-nguyen-bo':
    case 'pc-gaming':
    case 'pc-mini':
      return Icons.desktop_windows_rounded;
    case 'man-hinh':
      return Icons.tv_rounded;
    case 'gaming-gear':
      return Icons.sports_esports_rounded;
    case 'am-thanh':
      return Icons.headphones_rounded;
    case 'camera':
      return Icons.photo_camera_rounded;
    case 'smartwatch':
      return Icons.watch_rounded;
    case 'phu-kien':
      return Icons.devices_other_rounded;
    default:
      return Icons.category_rounded;
  }
}

class _FirestoreThumb extends StatelessWidget {
  const _FirestoreThumb({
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
    final child = _buildImage();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }

  Widget _buildImage() {
    final value = rawImage?.trim() ?? '';
    if (value.isNotEmpty) {
      if (value.startsWith('http://') || value.startsWith('https://')) {
        return Image.network(
          value,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, _, _) => _buildFallback(),
        );
      }
      if (value.startsWith('assets/') || value.startsWith('/assets/')) {
        return Image.network(
          value.startsWith('/') ? value.substring(1) : value,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, _, _) => _buildFallback(),
        );
      }
      final bytes = Base64ImageCache.decode(value);
      if (bytes != null && bytes.isNotEmpty) {
        return Image.memory(
          bytes,
          fit: BoxFit.cover,
          cacheWidth: bytes.length >= 256 ? 160 : null,
          gaplessPlayback: true,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, _, _) => _buildFallback(),
        );
      }
    }
    return _buildFallback();
  }

  Widget _buildFallback() {
    final customEmoji = emojiIcon?.trim() ?? '';
    if (customEmoji.isNotEmpty &&
        customEmoji != '📦' &&
        !_isImageSourceString(customEmoji)) {
      return Center(
        child: Text(customEmoji, style: TextStyle(fontSize: size * 0.52)),
      );
    }
    return Center(
      child: Icon(
        fallbackIcon,
        size: size * 0.52,
        color: const Color(0xFF475569),
      ),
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

class _CategoryProductsManagerDialog extends ConsumerStatefulWidget {
  const _CategoryProductsManagerDialog({required this.category});

  final Category category;

  @override
  ConsumerState<_CategoryProductsManagerDialog> createState() =>
      _CategoryProductsManagerDialogState();
}

class _CategoryProductsManagerDialogState
    extends ConsumerState<_CategoryProductsManagerDialog> {
  final TextEditingController _pendingSearchCtrl = TextEditingController();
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

  Future<(String uid, String email)> _currentAdmin() {
    return AdminRepository.readAdminActorFromRef(ref);
  }

  void _copyText(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Đã sao chép $label: $text'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _exportCategoryProductsCsv(
    List<SellerStockItem> items,
    Map<String, int> salesMap,
  ) async {
    final headers = [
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
    final rows = items.map((p) {
      return [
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
      ];
    }).toList();

    final ok = await CsvExporter.exportCsv(
      filename:
          'sp_${widget.category.id}_${DateTime.now().millisecondsSinceEpoch}.csv',
      headers: headers,
      rows: rows,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Đã xuất CSV ${items.length} sản phẩm trong "${widget.category.name}".'
              : 'Đã sao chép bảng CSV vào bộ nhớ tạm.',
        ),
        backgroundColor: const Color(0xFF16A34A),
      ),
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
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            next
                ? 'Đã mở bán lại "${item.productName}"'
                : 'Đã tạm ẩn "${item.productName}"',
          ),
          backgroundColor:
              next ? const Color(0xFF16A34A) : const Color(0xFF475569),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi đổi trạng thái: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _bulkToggleAvailability(bool isAvailable) async {
    if (_selectedIds.isEmpty) return;
    setState(() => _isBusy = true);
    try {
      final count = await ref.read(sellerRepositoryProvider).batchToggleAvailability(
            productIds: _selectedIds.toList(),
            isAvailable: isAvailable,
          );
      ref.read(catalogRepositoryProvider).invalidateProductCache();
      setState(() => _selectedIds.clear());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Đã ${isAvailable ? "mở bán" : "tạm ẩn"} $count sản phẩm.',
          ),
          backgroundColor:
              isAvailable ? const Color(0xFF16A34A) : const Color(0xFF475569),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _openQuickPriceDialog(SellerStockItem item) async {
    final priceCtrl = TextEditingController(text: formatThousands(item.price));
    final reasonCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Row(
          children: [
            Icon(Icons.sell_outlined, color: AppColors.brand600),
            SizedBox(width: 8),
            Text('Thay đổi giá nhanh', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
          ],
        ),
        content: SizedBox(
          width: 420,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.productName,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(height: 4),
                Text(
                  'Giá hiện tại: ${formatPrice(item.price)}',
                  style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: priceCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: const [
                    ThousandsSeparatorInputFormatter(allowNegative: false),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Đơn giá niêm yết mới (VNĐ) *',
                    suffixText: '₫',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  validator: (v) {
                    final clean = (v ?? '').replaceAll('.', '').trim();
                    final parsed = num.tryParse(clean);
                    if (parsed == null || parsed < 0) {
                      return 'Vui lòng nhập giá hợp lệ (>= 0)';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reasonCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Lý do thay đổi giá (ghi Audit Log)',
                    hintText: 'VD: Điều chỉnh giá khuyến mãi cuối tuần...',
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
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Huỷ'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.brand600,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final clean = priceCtrl.text.replaceAll('.', '').trim();
              final newPrice = num.parse(clean);
              Navigator.pop(ctx);
              try {
                final (uid, email) = await _currentAdmin();
                await ref.read(adminRepositoryProvider).quickUpdateProductPrice(
                      productId: item.productId,
                      productName: item.productName,
                      oldPrice: item.price,
                      newPrice: newPrice,
                      adminUid: uid,
                      adminEmail: email,
                      reason: reasonCtrl.text,
                    );
                ref.read(catalogRepositoryProvider).invalidateProductCache();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Đã cập nhật giá "${item.productName}" thành ${formatPrice(newPrice)}.',
                      ),
                      backgroundColor: const Color(0xFF16A34A),
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Lỗi cập nhật giá: $e'), backgroundColor: Colors.red),
                  );
                }
              }
            },
            child: const Text('Lưu giá mới'),
          ),
        ],
      ),
    );
  }

  Future<void> _openMoveCategoryDialog({
    required List<String> productIds,
    required List<Category> allCategories,
    String? singleProductName,
  }) async {
    final targets =
        allCategories.where((c) => c.id != widget.category.id).toList();
    if (targets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Chưa có danh mục khác để chuyển sang.')),
      );
      return;
    }
    String targetId = targets.first.id;
    final reasonCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: const Row(
            children: [
              Icon(Icons.drive_file_move_outlined, color: AppColors.brand600),
              SizedBox(width: 8),
              Text('Chuyển danh mục sản phẩm', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
            ],
          ),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  singleProductName != null
                      ? 'Chuyển "$singleProductName" sang danh mục khác:'
                      : 'Chuyển ${productIds.length} sản phẩm đã chọn sang danh mục khác:',
                  style: const TextStyle(fontSize: 13.5, color: Color(0xFF334155)),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: targetId,
                  decoration: const InputDecoration(
                    labelText: 'Danh mục đích *',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: targets
                      .map(
                        (c) => DropdownMenuItem(
                          value: c.id,
                          child: Text(c.name),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => targetId = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reasonCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Lý do chuyển danh mục (ghi Audit Log)',
                    border: OutlineInputBorder(),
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
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brand600,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                final targetName =
                    targets.firstWhere((c) => c.id == targetId).name;
                Navigator.pop(ctx);
                setState(() => _isBusy = true);
                try {
                  final (uid, email) = await _currentAdmin();
                  final moved = await ref
                      .read(adminRepositoryProvider)
                      .moveSelectedProductsCategory(
                        productIds: productIds,
                        targetCategoryId: targetId,
                        targetCategoryName: targetName,
                        adminUid: uid,
                        adminEmail: email,
                        reason: reasonCtrl.text,
                      );
                  ref.read(catalogRepositoryProvider).invalidateProductCache();
                  setState(() => _selectedIds.clear());
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Đã chuyển $moved SP sang "$targetName".'),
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
                  if (mounted) setState(() => _isBusy = false);
                }
              },
              child: const Text('Chuyển ngay'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDeleteProduct(SellerStockItem item) async {
    final hasReserved = item.stockReserved > 0;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Color(0xFFDC2626)),
            SizedBox(width: 8),
            Text('Xoá vĩnh viễn sản phẩm', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bạn có chắc muốn xoá "${item.productName}" (SKU: ${item.sku.isNotEmpty ? item.sku : item.productId})?',
                style: const TextStyle(fontSize: 14),
              ),
              if (hasReserved) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '⛔ Sản phẩm đang có ${item.stockReserved} mặt hàng giữ chỗ trong đơn chưa hoàn tất. Không thể xoá — hãy dùng "Tạm ẩn".',
                    style: const TextStyle(fontSize: 12.5, color: Color(0xFFB91C1C), fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Huỷ')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: hasReserved ? null : () => Navigator.pop(ctx, true),
            child: const Text('Xoá vĩnh viễn'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final (uid, email) = await _currentAdmin();
      await ref.read(sellerRepositoryProvider).deleteProduct(
            item: item,
            adminUid: uid,
            adminEmail: email,
          );
      ref.read(catalogRepositoryProvider).invalidateProductCache();
      _selectedIds.remove(item.productId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Đã xoá sản phẩm "${item.productName}".'),
            backgroundColor: const Color(0xFFDC2626),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi xoá sản phẩm: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final allProductsAsync = ref.watch(sellerProductsStreamProvider);
    final categoriesAsync = ref.watch(categoriesProvider);
    final salesMap = ref.watch(productSalesCountMapProvider);

    final size = MediaQuery.sizeOf(context);
    final isMobile = size.width < 700;

    return Dialog(
      insetPadding: EdgeInsets.all(isMobile ? 8 : 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: const Color(0xFFF8FAFC),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1220, maxHeight: 840),
        child: allProductsAsync.when(
          loading: () => const SizedBox(
            height: 360,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => SizedBox(
            height: 300,
            child: Center(
              child: Text('Lỗi tải sản phẩm: $e', style: const TextStyle(color: Colors.red)),
            ),
          ),
          data: (allProducts) {
            final catProducts = allProducts
                .where((p) => p.categoryId == widget.category.id)
                .toList();

            // Tính ảnh đại diện từ danh sách SP của danh mục
            String? repImg;
            for (final p in catProducts) {
              final cImg = (p.imageData != null && p.imageData!.trim().isNotEmpty)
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

            // Áp dụng tìm kiếm + trạng thái + sắp xếp
            final q = _appliedSearch.toLowerCase();
            final normQ = normalizeSearch(_appliedSearch);

            final filtered = catProducts.where((item) {
              switch (_appliedStatus) {
                case SellerProductStatusFilter.all:
                  break;
                case SellerProductStatusFilter.available:
                  if (!item.isAvailable) return false;
                  break;
                case SellerProductStatusFilter.hidden:
                  if (item.isAvailable) return false;
                  break;
                case SellerProductStatusFilter.outOfStock:
                  if (!item.isOutOfStock) return false;
                  break;
                case SellerProductStatusFilter.lowStock:
                  if (!item.isLowStock) return false;
                  break;
              }
              if (q.isNotEmpty) {
                final mName = item.productName.toLowerCase().contains(q) ||
                    (normQ.isNotEmpty &&
                        normalizeSearch(item.productName).contains(normQ));
                final mSku = item.sku.toLowerCase().contains(q);
                final mId = item.productId.toLowerCase().contains(q);
                if (!mName && !mSku && !mId) return false;
              }
              return true;
            }).toList();

            filtered.sort((a, b) {
              switch (_appliedSort) {
                case _CategoryProdSort.nameAsc:
                  return a.productName.compareTo(b.productName);
                case _CategoryProdSort.priceAsc:
                  return a.price.compareTo(b.price);
                case _CategoryProdSort.priceDesc:
                  return b.price.compareTo(a.price);
                case _CategoryProdSort.stockAsc:
                  return a.stockAvailable.compareTo(b.stockAvailable);
                case _CategoryProdSort.soldDesc:
                  final sa = salesMap[a.productId] ?? 0;
                  final sb = salesMap[b.productId] ?? 0;
                  final cmp = sb.compareTo(sa);
                  return cmp != 0 ? cmp : a.productName.compareTo(b.productName);
              }
            });

            final totalItems = filtered.length;
            final totalPages = totalItems == 0 ? 1 : (totalItems / _pageSize).ceil();
            final safePage = _currentPage.clamp(1, totalPages);
            final startIndex = (safePage - 1) * _pageSize;
            final endIndex = (startIndex + _pageSize) > totalItems
                ? totalItems
                : (startIndex + _pageSize);
            final paged = filtered.sublist(startIndex, endIndex);
            final isAllPageSelected = paged.isNotEmpty &&
                paged.every((p) => _selectedIds.contains(p.productId));

            final allCategories = categoriesAsync.value ?? const <Category>[];

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Header bar giống Quản lý Sản phẩm
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isMobile ? 14 : 22,
                    vertical: 16,
                  ),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                    border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _FirestoreThumb(
                        rawImage: widget.category.imageData ?? repImg,
                        emojiIcon: widget.category.icon,
                        fallbackIcon: _fallbackCategoryIcon(widget.category.id),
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
                                    color: const Color(0xFF0F172A),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEFF6FF),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    '${catProducts.length} SP ($availableCount đang bán • $hiddenCount ẩn • $outOfStockCount hết hàng)',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.brand600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: filtered.isEmpty
                                      ? null
                                      : () => _exportCategoryProductsCsv(
                                            filtered,
                                            salesMap,
                                          ),
                                  icon: const Icon(Icons.file_download_outlined, size: 17),
                                  label: const Text('Xuất Excel CSV', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: const Color(0xFF0369A1),
                                    side: const BorderSide(color: Color(0xFFBAE6FD)),
                                    backgroundColor: const Color(0xFFF0F9FF),
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                                  label: const Text('Mở ở Quản lý SP', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  ),
                                ),
                                ElevatedButton.icon(
                                  onPressed: () {
                                    showDialog(
                                      context: context,
                                      barrierDismissible: false,
                                      builder: (_) => SellerProductFormDialog(
                                        initialCategoryId: widget.category.id,
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.add_circle_outline_rounded, size: 17),
                                  label: const Text('Thêm sản phẩm', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.brand600,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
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
                ),

                // 2. Body cuộn với Filter bar + Bulk bar + Bảng SP
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.all(isMobile ? 12 : 18),
                    children: [
                      // Filter bar giống hệt SellerProductsScreen
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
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
                                decoration: InputDecoration(
                                  hintText: 'Tên sản phẩm, mã SKU, ID...',
                                  hintStyle: const TextStyle(fontSize: 13.5, color: Color(0xFF94A3B8)),
                                  prefixIcon: const Icon(Icons.search, size: 19, color: Color(0xFF94A3B8)),
                                  suffixIcon: _pendingSearchCtrl.text.isNotEmpty
                                      ? IconButton(
                                          icon: const Icon(Icons.clear, size: 16),
                                          onPressed: () {
                                            _pendingSearchCtrl.clear();
                                            setState(() {});
                                          },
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
                            SizedBox(
                              width: isMobile ? double.infinity : 195,
                              child: DropdownButtonFormField<SellerProductStatusFilter>(
                                value: _pendingStatus,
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
                                items: SellerProductStatusFilter.values
                                    .map(
                                      (s) => DropdownMenuItem(
                                        value: s,
                                        child: Text(s.label, style: const TextStyle(fontSize: 13)),
                                      ),
                                    )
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
                                items: _CategoryProdSort.values
                                    .map(
                                      (s) => DropdownMenuItem(
                                        value: s,
                                        child: Text(s.label, style: const TextStyle(fontSize: 13)),
                                      ),
                                    )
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
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.brand600,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  ),
                                  onPressed: _applyFilters,
                                  icon: const Icon(Icons.filter_alt_outlined, size: 17),
                                  label: const Text('Áp dụng', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                ),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: const Color(0xFF64748B),
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  ),
                                  onPressed: _resetFilters,
                                  icon: const Icon(Icons.refresh, size: 17),
                                  label: const Text('Đặt lại', style: TextStyle(fontSize: 13)),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      // Thanh Thao tác hàng loạt
                      if (_selectedIds.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFBFDBFE)),
                          ),
                          child: Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Đã chọn ${_selectedIds.length} sản phẩm',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.brand600,
                                  fontSize: 13,
                                ),
                              ),
                              ElevatedButton.icon(
                                onPressed: _isBusy ? null : () => _bulkToggleAvailability(true),
                                icon: const Icon(Icons.visibility_outlined, size: 16),
                                label: const Text('Mở bán', style: TextStyle(fontSize: 12.5)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF16A34A),
                                  foregroundColor: Colors.white,
                                ),
                              ),
                              ElevatedButton.icon(
                                onPressed: _isBusy ? null : () => _bulkToggleAvailability(false),
                                icon: const Icon(Icons.visibility_off_outlined, size: 16),
                                label: const Text('Tạm ẩn', style: TextStyle(fontSize: 12.5)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF475569),
                                  foregroundColor: Colors.white,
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
                              ),
                              TextButton(
                                onPressed: () => setState(() => _selectedIds.clear()),
                                child: const Text('Bỏ chọn'),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),

                      // Bảng danh sách sản phẩm chuẩn SellerProductsScreen
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (paged.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.all(42),
                                  child: Column(
                                    children: [
                                      const Icon(Icons.inventory_2_outlined, size: 48, color: Color(0xFF94A3B8)),
                                      const SizedBox(height: 10),
                                      Text(
                                        catProducts.isEmpty
                                            ? 'Danh mục "${widget.category.name}" chưa có sản phẩm nào.'
                                            : 'Không tìm thấy sản phẩm nào khớp bộ lọc.',
                                        style: const TextStyle(color: Color(0xFF64748B), fontSize: 14),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                LayoutBuilder(
                                  builder: (context, constraints) {
                                    const minTableW = 1100.0;
                                    final scrollable = constraints.maxWidth < minTableW;
                                    final table = SizedBox(
                                      width: scrollable ? minTableW : constraints.maxWidth,
                                      child: Table(
                                        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                                        columnWidths: const {
                                          0: FixedColumnWidth(44), // Checkbox
                                          1: FlexColumnWidth(3.1), // Sản phẩm
                                          2: FlexColumnWidth(1.3), // SKU
                                          3: FlexColumnWidth(1.8), // Đơn giá (+ Đổi giá nhanh)
                                          4: FlexColumnWidth(1.9), // Tồn kho
                                          5: FixedColumnWidth(92), // Đã bán
                                          6: FixedColumnWidth(154), // Trạng thái
                                          7: FixedColumnWidth(214), // Thao tác
                                        },
                                        border: const TableBorder(
                                          horizontalInside: BorderSide(color: Color(0xFFE2E8F0), width: 1),
                                          verticalInside: BorderSide(color: Color(0xFFF1F5F9), width: 1),
                                        ),
                                        children: [
                                          TableRow(
                                            decoration: const BoxDecoration(color: Color(0xFFF1F5F9)),
                                            children: [
                                              Padding(
                                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                                                child: Checkbox(
                                                  value: isAllPageSelected,
                                                  tristate: !isAllPageSelected &&
                                                      paged.any((p) => _selectedIds.contains(p.productId)),
                                                  onChanged: (checked) {
                                                    setState(() {
                                                      if (checked == true) {
                                                        for (final p in paged) {
                                                          _selectedIds.add(p.productId);
                                                        }
                                                      } else {
                                                        for (final p in paged) {
                                                          _selectedIds.remove(p.productId);
                                                        }
                                                      }
                                                    });
                                                  },
                                                ),
                                              ),
                                              const Padding(
                                                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                                child: Text('Sản phẩm', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: Color(0xFF334155))),
                                              ),
                                              const Padding(
                                                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                                                child: Text('Mã SKU', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: Color(0xFF334155))),
                                              ),
                                              const Padding(
                                                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                                                child: Text('Đơn giá niêm yết', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: Color(0xFF334155))),
                                              ),
                                              const Padding(
                                                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                                                child: Text('Tồn kho khả dụng', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: Color(0xFF334155))),
                                              ),
                                              const Padding(
                                                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                                                child: Text('Đã bán', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: Color(0xFF334155))),
                                              ),
                                              const Padding(
                                                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                                                child: Text('Trạng thái', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: Color(0xFF334155))),
                                              ),
                                              const Padding(
                                                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                                                child: Text('Thao tác', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: Color(0xFF334155))),
                                              ),
                                            ],
                                          ),
                                          ...paged.map((item) {
                                            final isSelected = _selectedIds.contains(item.productId);
                                            final soldCount = salesMap[item.productId] ?? 0;
                                            final range = item.priceRange;
                                            final hasPriceRange = range.minPrice != range.maxPrice;
                                            final prodImg = (item.imageData != null && item.imageData!.trim().isNotEmpty)
                                                ? item.imageData!.trim()
                                                : (item.images.isNotEmpty ? item.images.first : null);

                                            return TableRow(
                                              decoration: BoxDecoration(
                                                color: isSelected ? const Color(0xFFF0FDF4) : Colors.transparent,
                                              ),
                                              children: [
                                                Padding(
                                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                                                  child: Checkbox(
                                                    value: isSelected,
                                                    onChanged: (checked) {
                                                      setState(() {
                                                        if (checked == true) {
                                                          _selectedIds.add(item.productId);
                                                        } else {
                                                          _selectedIds.remove(item.productId);
                                                        }
                                                      });
                                                    },
                                                  ),
                                                ),
                                                Padding(
                                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                                  child: InkWell(
                                                    onTap: () => showDialog(
                                                      context: context,
                                                      builder: (_) => SellerProductDetailDialog(
                                                        item: item,
                                                        soldCount: soldCount,
                                                      ),
                                                    ),
                                                    child: Row(
                                                      children: [
                                                        _FirestoreThumb(
                                                          rawImage: prodImg,
                                                          fallbackIcon: _fallbackCategoryIcon(widget.category.id),
                                                          size: 42,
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
                                                                  fontSize: 13.5,
                                                                  color: Color(0xFF1E293B),
                                                                ),
                                                              ),
                                                              const SizedBox(height: 2),
                                                              Text(
                                                                'ID: ${item.productId}',
                                                                style: const TextStyle(
                                                                  fontSize: 11,
                                                                  color: Color(0xFF94A3B8),
                                                                  fontFamily: 'monospace',
                                                                ),
                                                                overflow: TextOverflow.ellipsis,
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
                                                    child: InkWell(
                                                      onTap: () => _copyText(
                                                        item.sku.isNotEmpty ? item.sku : item.productId,
                                                        'mã SKU',
                                                      ),
                                                      borderRadius: BorderRadius.circular(6),
                                                      child: Container(
                                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                                                        decoration: BoxDecoration(
                                                          color: const Color(0xFFF8FAFC),
                                                          borderRadius: BorderRadius.circular(6),
                                                          border: Border.all(color: const Color(0xFFE2E8F0)),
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
                                                                  fontWeight: FontWeight.w600,
                                                                ),
                                                              ),
                                                            ),
                                                            const SizedBox(width: 4),
                                                            const Icon(Icons.copy_rounded, size: 12, color: Color(0xFF94A3B8)),
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                                Padding(
                                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                                                  child: InkWell(
                                                    onTap: () => _openQuickPriceDialog(item),
                                                    borderRadius: BorderRadius.circular(6),
                                                    child: Row(
                                                      children: [
                                                        Expanded(
                                                          child: Column(
                                                            crossAxisAlignment: CrossAxisAlignment.start,
                                                            children: [
                                                              Text(
                                                                hasPriceRange
                                                                    ? '${formatPrice(range.minPrice)} - ${formatPrice(range.maxPrice)}'
                                                                    : formatPrice(item.price),
                                                                style: const TextStyle(
                                                                  fontWeight: FontWeight.bold,
                                                                  fontSize: 13,
                                                                  color: Color(0xFF0F172A),
                                                                ),
                                                              ),
                                                              if (hasPriceRange)
                                                                Text(
                                                                  '${item.options.length} nhóm phân loại',
                                                                  style: const TextStyle(
                                                                    fontSize: 10.5,
                                                                    color: Color(0xFF2563EB),
                                                                    fontWeight: FontWeight.w600,
                                                                  ),
                                                                ),
                                                            ],
                                                          ),
                                                        ),
                                                        const Tooltip(
                                                          message: 'Bấm để thay đổi giá nhanh',
                                                          child: Icon(Icons.edit_outlined, size: 14, color: AppColors.brand600),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                                Padding(
                                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                                                  child: Wrap(
                                                    crossAxisAlignment: WrapCrossAlignment.center,
                                                    spacing: 5,
                                                    runSpacing: 4,
                                                    children: [
                                                      Container(
                                                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                                        decoration: BoxDecoration(
                                                          color: item.isOutOfStock
                                                              ? const Color(0xFFFEE2E2)
                                                              : (item.isLowStock
                                                                  ? const Color(0xFFFEF3C7)
                                                                  : const Color(0xFFDCFCE7)),
                                                          borderRadius: BorderRadius.circular(6),
                                                        ),
                                                        child: Text(
                                                          '${item.stockAvailable}',
                                                          style: TextStyle(
                                                            fontWeight: FontWeight.bold,
                                                            fontSize: 12.5,
                                                            color: item.isOutOfStock
                                                                ? const Color(0xFFB91C1C)
                                                                : (item.isLowStock
                                                                    ? const Color(0xFFB45309)
                                                                    : const Color(0xFF15803D)),
                                                          ),
                                                        ),
                                                      ),
                                                      Text(
                                                        '(Kho: ${item.stockOnHand} | Đặt: ${item.stockReserved})',
                                                        style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                Padding(
                                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                                                  child: Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                                    decoration: BoxDecoration(
                                                      color: soldCount > 0 ? const Color(0xFFF0FDF4) : const Color(0xFFF8FAFC),
                                                      borderRadius: BorderRadius.circular(6),
                                                      border: Border.all(
                                                        color: soldCount > 0 ? const Color(0xFFBBF7D0) : const Color(0xFFE2E8F0),
                                                      ),
                                                    ),
                                                    child: Text(
                                                      '$soldCount sp',
                                                      style: TextStyle(
                                                        fontWeight: FontWeight.bold,
                                                        fontSize: 12,
                                                        color: soldCount > 0 ? const Color(0xFF15803D) : const Color(0xFF64748B),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                                Padding(
                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                                                  child: InkWell(
                                                    borderRadius: BorderRadius.circular(6),
                                                    onTap: () => _toggleAvailability(item),
                                                    child: Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                      decoration: BoxDecoration(
                                                        color: item.isAvailable ? const Color(0xFFDCFCE7) : const Color(0xFFF1F5F9),
                                                        borderRadius: BorderRadius.circular(6),
                                                        border: Border.all(
                                                          color: item.isAvailable ? const Color(0xFFBBF7D0) : const Color(0xFFCBD5E1),
                                                        ),
                                                      ),
                                                      child: Row(
                                                        mainAxisSize: MainAxisSize.min,
                                                        children: [
                                                          Icon(
                                                            item.isAvailable
                                                                ? Icons.check_circle_outline_rounded
                                                                : Icons.visibility_off_outlined,
                                                            size: 13,
                                                            color: item.isAvailable
                                                                ? const Color(0xFF166534)
                                                                : const Color(0xFF64748B),
                                                          ),
                                                          const SizedBox(width: 4),
                                                          Text(
                                                            item.isAvailable ? 'Đang bán' : 'Tạm ẩn',
                                                            style: TextStyle(
                                                              fontSize: 11.5,
                                                              fontWeight: FontWeight.bold,
                                                              color: item.isAvailable
                                                                  ? const Color(0xFF166534)
                                                                  : const Color(0xFF64748B),
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                                Padding(
                                                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                                                  child: Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      IconButton(
                                                        tooltip: 'Xem chi tiết sản phẩm',
                                                        visualDensity: VisualDensity.compact,
                                                        icon: const Icon(Icons.visibility_outlined, size: 18, color: Color(0xFF0284C7)),
                                                        onPressed: () => showDialog(
                                                          context: context,
                                                          builder: (_) => SellerProductDetailDialog(
                                                            item: item,
                                                            soldCount: soldCount,
                                                          ),
                                                        ),
                                                      ),
                                                      IconButton(
                                                        tooltip: 'Sửa đầy đủ thông tin, giá, ảnh, biến thể',
                                                        visualDensity: VisualDensity.compact,
                                                        icon: const Icon(Icons.edit_outlined, size: 18, color: Color(0xFF2563EB)),
                                                        onPressed: () => showDialog(
                                                          context: context,
                                                          barrierDismissible: false,
                                                          builder: (_) => SellerProductFormDialog(item: item),
                                                        ),
                                                      ),
                                                      IconButton(
                                                        tooltip: 'Điều chỉnh kho nhanh (+/-)',
                                                        visualDensity: VisualDensity.compact,
                                                        icon: const Icon(Icons.add_shopping_cart_rounded, size: 18, color: Color(0xFF16A34A)),
                                                        onPressed: () => showSellerQuickStockDialog(context, ref, item),
                                                      ),
                                                      IconButton(
                                                        tooltip: 'Chuyển sang danh mục khác',
                                                        visualDensity: VisualDensity.compact,
                                                        icon: const Icon(Icons.drive_file_move_outlined, size: 18, color: Color(0xFFD97706)),
                                                        onPressed: () => _openMoveCategoryDialog(
                                                          productIds: [item.productId],
                                                          allCategories: allCategories,
                                                          singleProductName: item.productName,
                                                        ),
                                                      ),
                                                      IconButton(
                                                        tooltip: 'Xoá sản phẩm',
                                                        visualDensity: VisualDensity.compact,
                                                        icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Color(0xFFDC2626)),
                                                        onPressed: () => _confirmDeleteProduct(item),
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
                                    return scrollable
                                        ? SingleChildScrollView(
                                            scrollDirection: Axis.horizontal,
                                            child: table,
                                          )
                                        : table;
                                  },
                                ),

                              // Thanh phân trang
                              if (totalItems > 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFF8FAFC),
                                    border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
                                  ),
                                  child: Wrap(
                                    spacing: 12,
                                    runSpacing: 8,
                                    alignment: WrapAlignment.spaceBetween,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        'Hiển thị ${startIndex + 1} - $endIndex trên $totalItems sản phẩm ($_pageSize sp/trang)',
                                        style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                                      ),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            icon: const Icon(Icons.first_page, size: 20),
                                            onPressed: safePage > 1
                                                ? () => setState(() => _currentPage = 1)
                                                : null,
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.chevron_left, size: 20),
                                            onPressed: safePage > 1
                                                ? () => setState(() => _currentPage = safePage - 1)
                                                : null,
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius: BorderRadius.circular(6),
                                              border: Border.all(color: const Color(0xFFCBD5E1)),
                                            ),
                                            child: Text(
                                              '$safePage / $totalPages',
                                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
                                            ),
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.chevron_right, size: 20),
                                            onPressed: safePage < totalPages
                                                ? () => setState(() => _currentPage = safePage + 1)
                                                : null,
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.last_page, size: 20),
                                            onPressed: safePage < totalPages
                                                ? () => setState(() => _currentPage = totalPages)
                                                : null,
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
}

