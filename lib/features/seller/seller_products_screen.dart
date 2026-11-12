// lib/features/seller/seller_products_screen.dart
// Màn hình Quản lý Sản phẩm cho Người bán (Seller) & Quản trị viên (Admin).
// Đáp ứng đầy đủ 11 hạng mục đặc tả:
// 1. Bộ lọc đầy đủ (Tìm kiếm, Danh mục, Trạng thái bán) + Nút "Áp dụng" & "Đặt lại"
// 2. Cột "Đã bán (Doanh số)" cập nhật realtime từ các đơn hàng thành công
// 3. Hiển thị Khoảng giá (min - max) và số nhóm phân loại khi có biến thể
// 4. Nút Copy nhanh Mã SKU / ID sản phẩm kèm thông báo
// 5. Nút View icon (👁️) mở Modal xem chi tiết sản phẩm chỉ đọc (Read-only)
// 6. Checkbox chọn nhiều sản phẩm + Thanh thao tác hàng loạt (Mở bán, Tạm ẩn, Xóa hàng loạt)
// 7. Quyền Xóa sản phẩm cho cả Seller & Admin (có kiểm tra điều kiện tồn kho giữ chỗ)
// 8. Form Thêm / Sửa sản phẩm chia 3 Tab rõ ràng (Cơ bản, Thông số specs, Bán hàng & Biến thể)
// 9. Album hỗ trợ nhiều ảnh sản phẩm (Xem trước, chọn ảnh chính, thêm/xóa ảnh)
// 10. Cảnh báo xác nhận khi bấm "Hủy bỏ" nếu đã nhập / sửa dữ liệu
// 11. Xuất danh sách ra file Excel (.csv UTF-8 BOM) & Nhập sản phẩm hàng loạt từ file Excel kèm file mẫu

import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/csv_exporter.dart';
import '../../core/file_picker.dart';
import '../../core/firebase_providers.dart';
import '../../core/format.dart';
import '../../core/image_cache_helper.dart';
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

Uint8List? _safeBase64Decode(String? raw) => Base64ImageCache.decode(raw);

class _SellerProductsScreenState extends ConsumerState<SellerProductsScreen> {
  int _currentPage = 1;
  static const int _pageSize = 20;

  // Bộ lọc đang thao tác (chờ nhấn "Áp dụng")
  final TextEditingController _pendingSearchController = TextEditingController();
  String? _pendingCategory;
  SellerProductStatusFilter _pendingStatus = SellerProductStatusFilter.all;

  // Danh sách ID các sản phẩm đang được tích chọn (Bulk Actions)
  final Set<String> _selectedProductIds = {};
  bool _isPerformingBulkAction = false;

  @override
  void initState() {
    super.initState();
    _pendingSearchController.text = ref.read(sellerProductSearchQueryProvider);
    _pendingCategory = ref.read(sellerProductCategoryFilterProvider);
    _pendingStatus = ref.read(sellerProductStatusFilterProvider);
  }

  @override
  void dispose() {
    _pendingSearchController.dispose();
    super.dispose();
  }

  void _applyFilters() {
    setState(() {
      _currentPage = 1;
      _selectedProductIds.clear();
    });
    ref.read(sellerProductSearchQueryProvider.notifier).state =
        _pendingSearchController.text.trim();
    ref.read(sellerProductCategoryFilterProvider.notifier).state = _pendingCategory;
    ref.read(sellerProductStatusFilterProvider.notifier).state = _pendingStatus;
  }

  void _resetFilters() {
    setState(() {
      _pendingSearchController.clear();
      _pendingCategory = null;
      _pendingStatus = SellerProductStatusFilter.all;
      _currentPage = 1;
      _selectedProductIds.clear();
    });
    ref.read(sellerProductSearchQueryProvider.notifier).state = '';
    ref.read(sellerProductCategoryFilterProvider.notifier).state = null;
    ref.read(sellerProductStatusFilterProvider.notifier).state =
        SellerProductStatusFilter.all;
  }

  void _copyToClipboard(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Đã sao chép $label: $text'),
        duration: const Duration(seconds: 2),
        backgroundColor: const Color(0xFF1E293B),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(filteredSellerProductsProvider);
    final allProductsAsync = ref.watch(sellerProductsStreamProvider);
    final categoriesAsync = ref.watch(categoriesProvider);
    final salesMap = ref.watch(productSalesCountMapProvider);

    final currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');
    final isMobile = MediaQuery.sizeOf(context).width < 600;
    final horizontalPad = isMobile ? 14.0 : 24.0;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: CustomScrollView(
        slivers: [
          // Header & Action Bar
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
                            'Quản lý Sản phẩm',
                            style: TextStyle(
                              fontSize: isMobile ? 20 : 24,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Danh sách sản phẩm, tồn kho, doanh số bán, biến thể và nhập xuất Excel.',
                            style: TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF475569),
                              side: const BorderSide(color: Color(0xFFCBD5E1)),
                              padding: EdgeInsets.symmetric(horizontal: isMobile ? 10 : 14, vertical: isMobile ? 10 : 13),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            icon: const Icon(Icons.category_outlined, size: 18),
                            label: const Text('Danh mục', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            onPressed: () => _openCategoryManagerDialog(context),
                          ),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF0369A1),
                              side: const BorderSide(color: Color(0xFFBAE6FD)),
                              backgroundColor: const Color(0xFFF0F9FF),
                              padding: EdgeInsets.symmetric(horizontal: isMobile ? 10 : 14, vertical: isMobile ? 10 : 13),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            icon: const Icon(Icons.file_download_outlined, size: 18),
                            label: const Text('Xuất Excel', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            onPressed: () => _exportProductsToCsv(allProductsAsync.value ?? [], salesMap, categoriesAsync.value ?? []),
                          ),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF15803D),
                              side: const BorderSide(color: Color(0xFFBBF7D0)),
                              backgroundColor: const Color(0xFFF0FDF4),
                              padding: EdgeInsets.symmetric(horizontal: isMobile ? 10 : 14, vertical: isMobile ? 10 : 13),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            icon: const Icon(Icons.file_upload_outlined, size: 18),
                            label: const Text('Nhập Excel', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            onPressed: () => _openImportExcelDialog(context),
                          ),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.brand600,
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 16, vertical: isMobile ? 10 : 13),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              elevation: 2,
                            ),
                            icon: const Icon(Icons.add_circle_outline_rounded, size: 19),
                            label: const Text('Thêm sản phẩm', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                            onPressed: () => _openProductFormDialog(context, ref, null),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Thanh Bộ lọc Đầy đủ + Nút "Áp dụng" & "Đặt lại" (Mục 1)
                  Container(
                    padding: EdgeInsets.all(isMobile ? 12 : 16),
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
                        Wrap(
                          spacing: 12,
                          runSpacing: 10,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            // Ô tìm kiếm
                            SizedBox(
                              width: isMobile ? double.infinity : 280,
                              child: TextField(
                                controller: _pendingSearchController,
                                onSubmitted: (_) => _applyFilters(),
                                decoration: InputDecoration(
                                  hintText: 'Tên sản phẩm, mã SKU, ID...',
                                  hintStyle: const TextStyle(fontSize: 13.5, color: Color(0xFF94A3B8)),
                                  prefixIcon: const Icon(Icons.search, size: 20, color: Color(0xFF94A3B8)),
                                  suffixIcon: _pendingSearchController.text.isNotEmpty
                                      ? IconButton(
                                          icon: const Icon(Icons.clear, size: 16),
                                          onPressed: () {
                                            _pendingSearchController.clear();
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

                            // Dropdown Danh mục
                            SizedBox(
                              width: isMobile ? double.infinity : 220,
                              child: categoriesAsync.when(
                                data: (categories) => DropdownButtonFormField<String?>(
                                  value: _pendingCategory,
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
                                  hint: const Text('Tất cả danh mục', style: TextStyle(fontSize: 13.5)),
                                  items: [
                                    const DropdownMenuItem<String?>(
                                      value: null,
                                      child: Text('Tất cả danh mục', style: TextStyle(fontSize: 13.5)),
                                    ),
                                    ...categories.map((c) => DropdownMenuItem<String?>(
                                          value: c.id,
                                          child: Text('${c.icon ?? "📦"} ${c.name}', style: const TextStyle(fontSize: 13.5)),
                                        )),
                                  ],
                                  onChanged: (val) => setState(() => _pendingCategory = val),
                                ),
                                loading: () => const SizedBox.shrink(),
                                error: (_, __) => const SizedBox.shrink(),
                              ),
                            ),

                            // Dropdown Trạng thái
                            SizedBox(
                              width: isMobile ? double.infinity : 200,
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
                                    .map((s) => DropdownMenuItem(
                                          value: s,
                                          child: Text(s.label, style: const TextStyle(fontSize: 13.5)),
                                        ))
                                    .toList(),
                                onChanged: (val) {
                                  if (val != null) setState(() => _pendingStatus = val);
                                },
                              ),
                            ),

                            // Nút Áp dụng & Đặt lại
                            Wrap(
                              spacing: 8,
                              children: [
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.brand600,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  ),
                                  icon: const Icon(Icons.filter_alt_outlined, size: 17),
                                  label: const Text('Áp dụng', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                                  onPressed: _applyFilters,
                                ),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: const Color(0xFF64748B),
                                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  ),
                                  icon: const Icon(Icons.refresh, size: 17),
                                  label: const Text('Đặt lại', style: TextStyle(fontSize: 13.5)),
                                  onPressed: _resetFilters,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Thanh Thao tác hàng loạt (Bulk Actions - Mục 6)
                  if (_selectedProductIds.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFBFDBFE)),
                      ),
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.check_circle_rounded, color: Color(0xFF2563EB), size: 20),
                              const SizedBox(width: 8),
                              Text(
                                'Đã chọn ${_selectedProductIds.length} sản phẩm',
                                style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E40AF), fontSize: 13.5),
                              ),
                            ],
                          ),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF166534),
                                  backgroundColor: Colors.white,
                                  side: const BorderSide(color: Color(0xFF86EFAC)),
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                ),
                                icon: const Icon(Icons.visibility_outlined, size: 16),
                                label: const Text('Mở bán hàng loạt', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                                onPressed: _isPerformingBulkAction ? null : () => _performBulkAvailability(true),
                              ),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF475569),
                                  backgroundColor: Colors.white,
                                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                ),
                                icon: const Icon(Icons.visibility_off_outlined, size: 16),
                                label: const Text('Tạm ẩn hàng loạt', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                                onPressed: _isPerformingBulkAction ? null : () => _performBulkAvailability(false),
                              ),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFDC2626),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                ),
                                icon: const Icon(Icons.delete_sweep_outlined, size: 17),
                                label: const Text('Xoá hàng loạt', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                                onPressed: _isPerformingBulkAction ? null : () => _confirmBulkDelete(allProductsAsync.value ?? []),
                              ),
                              TextButton(
                                onPressed: () => setState(() => _selectedProductIds.clear()),
                                child: const Text('Bỏ chọn tất cả', style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B))),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Bảng Danh sách sản phẩm (Mục 1, 2, 3, 4, 5, 6, 7)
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
                          'Không có kết quả sản phẩm phù hợp',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF334155)),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Thử thay đổi từ khóa, danh mục hoặc trạng thái bộ lọc phía trên.',
                          style: TextStyle(fontSize: 13.5, color: Color(0xFF94A3B8)),
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: _resetFilters,
                          icon: const Icon(Icons.refresh, size: 16),
                          label: const Text('Đặt lại bộ lọc'),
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

              final isAllCurrentPageSelected = pagedProducts.isNotEmpty &&
                  pagedProducts.every((p) => _selectedProductIds.contains(p.productId));

              return SliverPadding(
                padding: EdgeInsets.fromLTRB(horizontalPad, 0, horizontalPad, 32),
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
                              const minTableWidth = 1180.0;
                              final isScrollable = constraints.maxWidth < minTableWidth;
                              final tableWidget = SizedBox(
                                width: isScrollable ? minTableWidth : constraints.maxWidth,
                                child: Table(
                                  defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                                  columnWidths: const {
                                    0: FixedColumnWidth(48), // Checkbox
                                    1: FlexColumnWidth(3.0), // Sản phẩm
                                    2: FlexColumnWidth(1.4), // SKU + Copy
                                    3: FlexColumnWidth(1.4), // Danh mục
                                    4: FlexColumnWidth(1.8), // Giá niêm yết (min-max)
                                    5: FlexColumnWidth(2.0), // Tồn kho khả dụng
                                    6: FixedColumnWidth(96), // Đã bán
                                    7: FixedColumnWidth(120), // Trạng thái
                                    8: FixedColumnWidth(168), // Thao tác (View, Edit, Stock, Delete)
                                  },
                                  border: const TableBorder(
                                    horizontalInside: BorderSide(color: Color(0xFFE2E8F0), width: 1),
                                    verticalInside: BorderSide(color: Color(0xFFF1F5F9), width: 1),
                                  ),
                                  children: [
                                    TableRow(
                                      decoration: const BoxDecoration(color: Color(0xFFF1F5F9)),
                                      children: [
                                        // Header Checkbox
                                        Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                                          child: Checkbox(
                                            value: isAllCurrentPageSelected,
                                            tristate: !isAllCurrentPageSelected &&
                                                pagedProducts.any((p) => _selectedProductIds.contains(p.productId)),
                                            onChanged: (checked) {
                                              setState(() {
                                                if (checked == true) {
                                                  for (final p in pagedProducts) {
                                                    _selectedProductIds.add(p.productId);
                                                  }
                                                } else {
                                                  for (final p in pagedProducts) {
                                                    _selectedProductIds.remove(p.productId);
                                                  }
                                                }
                                              });
                                            },
                                          ),
                                        ),
                                        const Padding(
                                          padding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                          child: Text('Sản phẩm', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155))),
                                        ),
                                        const Padding(
                                          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                                          child: Text('Mã SKU', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155))),
                                        ),
                                        const Padding(
                                          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                                          child: Text('Danh mục', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155))),
                                        ),
                                        const Padding(
                                          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                                          child: Text('Đơn giá niêm yết', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155))),
                                        ),
                                        const Padding(
                                          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                                          child: Text('Tồn kho khả dụng', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155))),
                                        ),
                                        const Padding(
                                          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                                          child: Text('Đã bán', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155))),
                                        ),
                                        const Padding(
                                          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                                          child: Text('Trạng thái', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155))),
                                        ),
                                        const Padding(
                                          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                                          child: Text('Thao tác', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155))),
                                        ),
                                      ],
                                    ),
                                    ...pagedProducts.map((item) {
                                      final isSelected = _selectedProductIds.contains(item.productId);
                                      final soldCount = salesMap[item.productId] ?? 0;
                                      final range = item.priceRange;
                                      final hasPriceRange = range.minPrice != range.maxPrice;
                                      final categoryName = _getCategoryName(item.categoryId, categoriesAsync.value);

                                      return TableRow(
                                        decoration: BoxDecoration(
                                          color: isSelected ? const Color(0xFFF0FDF4) : Colors.transparent,
                                        ),
                                        children: [
                                          // Row Checkbox
                                          Padding(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                                            child: Checkbox(
                                              value: isSelected,
                                              onChanged: (checked) {
                                                setState(() {
                                                  if (checked == true) {
                                                    _selectedProductIds.add(item.productId);
                                                  } else {
                                                    _selectedProductIds.remove(item.productId);
                                                  }
                                                });
                                              },
                                            ),
                                          ),

                                          // Sản phẩm (ảnh + tên + id)
                                          Padding(
                                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                            child: Row(
                                              children: [
                                                _buildThumbnail(item.imageData),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(
                                                        item.productName,
                                                        maxLines: 2,
                                                        overflow: TextOverflow.ellipsis,
                                                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5, color: Color(0xFF1E293B)),
                                                      ),
                                                      const SizedBox(height: 3),
                                                      Text(
                                                        'ID: ${item.productId}',
                                                        style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8), fontFamily: 'monospace'),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),

                                          // Mã SKU + Copy (Mục 4)
                                          Padding(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                                            child: Align(
                                              alignment: Alignment.centerLeft,
                                              child: InkWell(
                                                onTap: () => _copyToClipboard(item.sku.isNotEmpty ? item.sku : item.productId, 'mã SKU'),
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
                                                      Text(
                                                        item.sku.isNotEmpty ? item.sku : '---',
                                                        style: const TextStyle(
                                                          fontFamily: 'monospace',
                                                          fontSize: 12,
                                                          fontWeight: FontWeight.w600,
                                                          color: Color(0xFF334155),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 4),
                                                      const Icon(Icons.copy_rounded, size: 13, color: Color(0xFF94A3B8)),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),

                                          // Danh mục
                                          Padding(
                                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                            child: Text(
                                              categoryName,
                                              style: const TextStyle(fontSize: 13, color: Color(0xFF475569)),
                                            ),
                                          ),

                                          // Giá niêm yết (Khoảng giá min-max nếu có biến thể - Mục 3)
                                          Padding(
                                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                if (hasPriceRange) ...[
                                                  Text(
                                                    '${currencyFormat.format(range.minPrice)} - ${currencyFormat.format(range.maxPrice)}',
                                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F172A)),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                    decoration: BoxDecoration(
                                                      color: const Color(0xFFEFF6FF),
                                                      borderRadius: BorderRadius.circular(4),
                                                    ),
                                                    child: Text(
                                                      '${item.options.length} nhóm phân loại',
                                                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFF2563EB)),
                                                    ),
                                                  ),
                                                ] else ...[
                                                  Text(
                                                    currencyFormat.format(item.price),
                                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: Color(0xFF0F172A)),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),

                                          // Tồn khả dụng
                                          Padding(
                                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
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
                                                  style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                                                ),
                                              ],
                                            ),
                                          ),

                                          // Đã bán (Mục 2)
                                          Padding(
                                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                            child: Align(
                                              alignment: Alignment.centerLeft,
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
                                                    fontSize: 12.5,
                                                    color: soldCount > 0 ? const Color(0xFF15803D) : const Color(0xFF64748B),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),

                                          // Trạng thái bán (Tag click Bật/Tắt)
                                          Padding(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                                            child: Align(
                                              alignment: Alignment.centerLeft,
                                              child: Tooltip(
                                                message: item.isAvailable
                                                    ? 'Đang mở bán — Bấm để Tạm ẩn (Ngừng kinh doanh)'
                                                    : 'Đang tạm ẩn — Bấm để Mở bán lại',
                                                child: InkWell(
                                                  borderRadius: BorderRadius.circular(6),
                                                  onTap: () => _toggleAvailability(context, ref, item),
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
                                            ),
                                          ),

                                          // Thao tác: View 👁️, Edit ✏️, Stock +, Delete 🗑️ (Mục 5, 7)
                                          Padding(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                // View Icon (Mục 5)
                                                IconButton(
                                                  tooltip: 'Xem chi tiết sản phẩm',
                                                  constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                                                  padding: const EdgeInsets.all(5),
                                                  icon: const Icon(Icons.visibility_outlined, size: 19, color: Color(0xFF0284C7)),
                                                  onPressed: () => _openProductDetailDialog(context, item, soldCount),
                                                ),
                                                // Sửa sản phẩm
                                                IconButton(
                                                  tooltip: 'Sửa thông tin sản phẩm',
                                                  constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                                                  padding: const EdgeInsets.all(5),
                                                  icon: const Icon(Icons.edit_outlined, size: 19, color: Color(0xFF2563EB)),
                                                  onPressed: () => _openProductFormDialog(context, ref, item),
                                                ),
                                                // Điều chỉnh kho
                                                IconButton(
                                                  tooltip: 'Nhập/Điều chỉnh kho nhanh',
                                                  constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                                                  padding: const EdgeInsets.all(5),
                                                  icon: const Icon(Icons.add_shopping_cart, size: 19, color: Color(0xFF16A34A)),
                                                  onPressed: () => _openQuickStockDialog(context, ref, item),
                                                ),
                                                // Xoá sản phẩm (Mở cho cả Seller & Admin - Mục 7)
                                                IconButton(
                                                  tooltip: 'Xoá vĩnh viễn sản phẩm',
                                                  constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                                                  padding: const EdgeInsets.all(5),
                                                  icon: const Icon(Icons.delete_outline_rounded, size: 19, color: Color(0xFFDC2626)),
                                                  onPressed: () => _confirmDeleteProductDialog(context, ref, item),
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

  String _getCategoryName(String catId, List<Category>? categories) {
    if (categories == null || categories.isEmpty) return catId;
    final match = categories.firstWhere((c) => c.id == catId, orElse: () => Category(id: catId, name: catId, sortOrder: 0));
    return match.name;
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
                icon: const Icon(Icons.first_page, size: 20),
                tooltip: 'Trang đầu',
                onPressed: currentPage > 1 ? () => onPageChanged(1) : null,
              ),
              IconButton(
                icon: const Icon(Icons.chevron_left, size: 20),
                tooltip: 'Trang trước',
                onPressed: currentPage > 1 ? () => onPageChanged(currentPage - 1) : null,
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: Text(
                  '$currentPage / $totalPages',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1E293B)),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right, size: 20),
                tooltip: 'Trang sau',
                onPressed: currentPage < totalPages ? () => onPageChanged(currentPage + 1) : null,
              ),
              IconButton(
                icon: const Icon(Icons.last_page, size: 20),
                tooltip: 'Trang cuối',
                onPressed: currentPage < totalPages ? () => onPageChanged(totalPages) : null,
              ),
            ],
          );

          if (isCompact) {
            return Column(
              children: [
                infoText,
                const SizedBox(height: 8),
                controls,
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

  Widget _buildThumbnail(String? raw) {
    const size = 44.0;
    final placeholder = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: const Icon(Icons.image_outlined, color: Color(0xFF94A3B8), size: 22),
    );

    if (raw == null || raw.trim().isEmpty) return placeholder;

    final trimmed = Base64ImageCache.normalizeImageInput(raw);
    if (trimmed.isEmpty) return placeholder;

    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: SizedBox(
          width: size,
          height: size,
          child: Image.network(
            trimmed,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => placeholder,
          ),
        ),
      );
    }
    if (trimmed.startsWith('assets/') || trimmed.startsWith('/assets/')) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: SizedBox(
          width: size,
          height: size,
          child: Image.network(
            trimmed.startsWith('/') ? trimmed.substring(1) : trimmed,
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

  // ═══════════════════════════════════════════════════════════════════════════
  // THAO TÁC HÀNG LOẠT (Bulk Actions)
  // ═══════════════════════════════════════════════════════════════════════════

  Future<void> _performBulkAvailability(bool isAvailable) async {
    final count = _selectedProductIds.length;
    final actionText = isAvailable ? 'Mở bán' : 'Tạm ẩn';
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$actionText hàng loạt'),
        content: Text('Bạn có chắc muốn $actionText $count sản phẩm đã chọn không?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Huỷ')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: isAvailable ? const Color(0xFF16A34A) : const Color(0xFF475569),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(actionText),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isPerformingBulkAction = true);
    try {
      final updated = await ref.read(sellerRepositoryProvider).batchToggleAvailability(
            productIds: _selectedProductIds.toList(),
            isAvailable: isAvailable,
          );
      ref.read(catalogRepositoryProvider).invalidateProductCache();
      ref.invalidate(sellerProductsStreamProvider);
      ref.invalidate(filteredSellerProductsProvider);

      setState(() => _selectedProductIds.clear());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Đã $actionText thành công $updated sản phẩm!'),
            backgroundColor: isAvailable ? const Color(0xFF16A34A) : const Color(0xFF334155),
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
      if (mounted) setState(() => _isPerformingBulkAction = false);
    }
  }

  Future<void> _confirmBulkDelete(List<SellerStockItem> allProducts) async {
    final selectedItems = allProducts.where((p) => _selectedProductIds.contains(p.productId)).toList();
    final reservedItems = selectedItems.where((p) => p.stockReserved > 0).toList();
    final canDeleteItems = selectedItems.where((p) => p.stockReserved == 0).toList();

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Color(0xFFDC2626), size: 26),
            SizedBox(width: 10),
            Text('Xác nhận xoá hàng loạt'),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bạn đã chọn ${selectedItems.length} sản phẩm để xoá vĩnh viễn khỏi hệ thống.',
                style: const TextStyle(fontSize: 14, color: Color(0xFF334155)),
              ),
              const SizedBox(height: 12),
              if (reservedItems.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: Text(
                    '⛔ Có ${reservedItems.length} sản phẩm đang có hàng giữ chỗ trong đơn chưa hoàn tất (ví dụ: "${reservedItems.first.productName}"). Hệ thống sẽ tự động bỏ qua những sản phẩm này để bảo vệ đối soát đơn hàng.',
                    style: const TextStyle(fontSize: 12.5, color: Color(0xFFB91C1C), height: 1.4),
                  ),
                ),
              const SizedBox(height: 8),
              Text(
                'Sẽ xoá vĩnh viễn ${canDeleteItems.length} sản phẩm đủ điều kiện. Bạn có muốn tiếp tục?',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: Color(0xFF0F172A)),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Huỷ')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFDC2626), foregroundColor: Colors.white),
            onPressed: canDeleteItems.isEmpty ? null : () => Navigator.pop(ctx, true),
            child: Text('Xoá ${canDeleteItems.length} sản phẩm'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isPerformingBulkAction = true);
    try {
      final authUser = ref.read(firebaseAuthProvider).currentUser;
      final result = await ref.read(sellerRepositoryProvider).batchDeleteProducts(
            items: canDeleteItems,
            staffUid: authUser?.uid ?? 'seller',
            staffEmail: authUser?.email,
          );

      ref.read(catalogRepositoryProvider).invalidateProductCache();
      ref.invalidate(allCatalogProductsProvider);
      ref.invalidate(sellerProductsStreamProvider);
      ref.invalidate(filteredSellerProductsProvider);

      setState(() => _selectedProductIds.clear());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Đã xoá thành công ${result.deletedCount} sản phẩm'
              '${result.skippedNames.isNotEmpty ? ' (Bỏ qua ${result.skippedNames.length} sp có giữ chỗ)' : ''}',
            ),
            backgroundColor: const Color(0xFFDC2626),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi xoá hàng loạt: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isPerformingBulkAction = false);
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // XUẤT EXCEL & NHẬP EXCEL (Mục 11)
  // ═══════════════════════════════════════════════════════════════════════════

  Future<void> _exportProductsToCsv(
    List<SellerStockItem> allProducts,
    Map<String, int> salesMap,
    List<Category> categories,
  ) async {
    if (allProducts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không có dữ liệu sản phẩm để xuất')),
      );
      return;
    }

    final headers = [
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
      'Số nhóm phân loại',
    ];

    final rows = allProducts.map((p) {
      final catName = _getCategoryName(p.categoryId, categories);
      final sold = salesMap[p.productId] ?? 0;
      return [
        p.productId,
        p.sku,
        p.productName,
        catName,
        p.price.toString(),
        p.stockOnHand.toString(),
        p.stockReserved.toString(),
        p.stockAvailable.toString(),
        sold.toString(),
        p.isAvailable ? 'Đang bán' : 'Tạm ẩn',
        p.options.length.toString(),
      ];
    }).toList();

    final dateStr = DateFormat('dd_MM_yyyy').format(DateTime.now());
    final filename = 'Danhsach_Sanpham_$dateStr.csv';

    final success = await CsvExporter.exportCsv(
      filename: filename,
      headers: headers,
      rows: rows,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? 'Đã tải xuống file $filename' : 'Đã sao chép dữ liệu CSV vào bộ nhớ tạm'),
          backgroundColor: const Color(0xFF16A34A),
        ),
      );
    }
  }

  void _openImportExcelDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const _ImportProductsDialog(),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // ĐIỀU CHỈNH KHO & ĐỔI TRẠNG THÁI & XOÁ SẢN PHẨM (Mục 7)
  // ═══════════════════════════════════════════════════════════════════════════

  void _openQuickStockDialog(BuildContext context, WidgetRef ref, SellerStockItem item) {
    showSellerQuickStockDialog(context, ref, item);
  }

  Future<void> _toggleAvailability(
    BuildContext context,
    WidgetRef ref,
    SellerStockItem item,
  ) async {
    final nextState = !item.isAvailable;
    try {
      await ref.read(sellerRepositoryProvider).toggleProductAvailability(
            productId: item.productId,
            isAvailable: nextState,
          );
      ref.read(catalogRepositoryProvider).invalidateProductCache();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nextState
                ? 'Đã mở bán lại sản phẩm "${item.productName}"'
                : 'Đã tạm ẩn (ngừng bán) sản phẩm "${item.productName}"',
          ),
          backgroundColor: nextState ? const Color(0xFF16A34A) : const Color(0xFF475569),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi đổi trạng thái: $e'), backgroundColor: Colors.red),
      );
    }
  }

  void _confirmDeleteProductDialog(
    BuildContext context,
    WidgetRef ref,
    SellerStockItem item,
  ) {
    bool isDeleting = false;
    final hasReserved = item.stockReserved > 0;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            title: const Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: Color(0xFFDC2626), size: 26),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Xoá vĩnh viễn sản phẩm',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                  ),
                ),
              ],
            ),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bạn có chắc chắn muốn xoá vĩnh viễn sản phẩm "${item.productName}" (SKU: ${item.sku.isNotEmpty ? item.sku : item.productId}) khỏi hệ thống?',
                    style: const TextStyle(fontSize: 14, color: Color(0xFF334155), height: 1.4),
                  ),
                  const SizedBox(height: 12),
                  if (hasReserved)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEE2E2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: Text(
                        '⛔ Sản phẩm này đang có ${item.stockReserved} mặt hàng giữ chỗ trong đơn hàng chưa hoàn tất. Không thể xoá vĩnh viễn lúc này — vui lòng dùng tính năng "Tạm ẩn".',
                        style: const TextStyle(fontSize: 13, color: Color(0xFFB91C1C), fontWeight: FontWeight.w600),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFFDE68A)),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '💡 Lưu ý:',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF92400E)),
                          ),
                          SizedBox(height: 4),
                          Text(
                            '• Nếu sản phẩm chỉ ngừng kinh doanh tạm thời, bạn nên chọn "Tạm ẩn" để giữ lịch sử đối soát.\n'
                            '• Xoá vĩnh viễn sẽ xoá toàn bộ thông số, tồn kho và ghi nhận nhật ký audit_logs.',
                            style: TextStyle(fontSize: 12.5, color: Color(0xFF92400E), height: 1.4),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: isDeleting ? null : () => Navigator.pop(ctx),
                child: const Text('Huỷ'),
              ),
              if (item.isAvailable)
                OutlinedButton.icon(
                  onPressed: isDeleting
                      ? null
                      : () async {
                          Navigator.pop(ctx);
                          await _toggleAvailability(context, ref, item);
                        },
                  icon: const Icon(Icons.visibility_off_outlined, size: 17),
                  label: const Text('Chỉ Tạm ẩn SP'),
                ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFDC2626),
                  foregroundColor: Colors.white,
                ),
                onPressed: (isDeleting || hasReserved)
                    ? null
                    : () async {
                        setDialogState(() => isDeleting = true);
                        final authUser = ref.read(firebaseAuthProvider).currentUser;
                        try {
                          await ref.read(sellerRepositoryProvider).deleteProduct(
                                item: item,
                                adminUid: authUser?.uid ?? 'seller',
                                adminEmail: authUser?.email,
                              );
                          ref.read(catalogRepositoryProvider).invalidateProductCache();
                          ref.invalidate(allCatalogProductsProvider);
                          ref.invalidate(sellerProductsStreamProvider);
                          ref.invalidate(filteredSellerProductsProvider);

                          if (ctx.mounted) Navigator.pop(ctx);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Đã xoá vĩnh viễn sản phẩm "${item.productName}" thành công.'),
                              backgroundColor: const Color(0xFFDC2626),
                            ),
                          );
                        } catch (e) {
                          setDialogState(() => isDeleting = false);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Lỗi xoá sản phẩm: $e'), backgroundColor: Colors.red),
                          );
                        }
                      },
                icon: isDeleting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.delete_forever_rounded, size: 18),
                label: Text(isDeleting ? 'Đang xoá...' : 'Xoá vĩnh viễn'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _openProductDetailDialog(BuildContext context, SellerStockItem item, int soldCount) {
    showDialog(
      context: context,
      builder: (ctx) => SellerProductDetailDialog(item: item, soldCount: soldCount),
    );
  }

  void _openProductFormDialog(BuildContext context, WidgetRef ref, SellerStockItem? item) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => SellerProductFormDialog(item: item),
    );
  }

  void _openCategoryManagerDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => const _CategoryManagerDialog(),
    );
  }
}

/// Modal điều chỉnh tồn kho nhanh — dùng chung giữa Quản lý Sản phẩm và Quản lý Danh mục.
void showSellerQuickStockDialog(
  BuildContext context,
  WidgetRef ref,
  SellerStockItem item,
) {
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
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Đóng')),
            ElevatedButton(
              onPressed: () async {
                final qty = int.tryParse(qtyController.text.trim()) ?? 0;
                if (qty <= 0) return;
                final delta = isAdding ? qty : -qty;
                final staffUid =
                    ref.read(authStateProvider).value?.uid ?? 'seller';

                try {
                  await ref.read(sellerRepositoryProvider).adjustStock(
                        productId: item.productId,
                        deltaQuantity: delta,
                        reason: reasonController.text.trim(),
                        staffUid: staffUid,
                      );
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Đã cập nhật tồn kho thành công!'),
                        backgroundColor: Color(0xFF16A34A),
                      ),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red),
                    );
                  }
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

// ═══════════════════════════════════════════════════════════════════════════
// MODAL CHI TIẾT SẢN PHẨM CHỈ ĐỌC (Mục 5 - View Icon 👁️)
// ═══════════════════════════════════════════════════════════════════════════

class SellerProductDetailDialog extends ConsumerStatefulWidget {
  const SellerProductDetailDialog({
    super.key,
    required this.item,
    required this.soldCount,
  });

  final SellerStockItem item;
  final int soldCount;

  @override
  ConsumerState<SellerProductDetailDialog> createState() =>
      _SellerProductDetailDialogState();
}

class _SellerProductDetailDialogState
    extends ConsumerState<SellerProductDetailDialog> {
  int _selectedImageIndex = 0;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final specsAsync = ref.watch(productSpecsProvider(item.productId));
    final categoriesAsync = ref.watch(categoriesProvider);
    final currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');

    final categoryName = categoriesAsync.maybeWhen(
      data: (cats) => cats.firstWhere((c) => c.id == item.categoryId, orElse: () => Category(id: item.categoryId, name: item.categoryId, sortOrder: 0)).name,
      orElse: () => item.categoryId,
    );

    final allImages = item.images.isNotEmpty
        ? item.images
        : (item.imageData != null ? [item.imageData!] : <String>[]);

    final range = item.priceRange;
    final hasRange = range.minPrice != range.maxPrice;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820, maxHeight: 840),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: const Color(0xFFBFDBFE)),
                              ),
                              child: Text(
                                categoryName,
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1D4ED8)),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: item.isAvailable ? const Color(0xFFDCFCE7) : const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: item.isAvailable ? const Color(0xFFBBF7D0) : const Color(0xFFCBD5E1)),
                              ),
                              child: Text(
                                item.isAvailable ? 'Đang mở bán' : 'Tạm ẩn',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: item.isAvailable ? const Color(0xFF15803D) : const Color(0xFF64748B),
                                ),
                              ),
                            ),
                            Text(
                              'SKU: ${item.sku.isNotEmpty ? item.sku : item.productId}',
                              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontFamily: 'monospace'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          item.productName,
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Divider(height: 24),

              // Content Body
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Thư viện hình ảnh
                      if (allImages.isNotEmpty) ...[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Ảnh lớn đang chọn
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                width: 220,
                                height: 220,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  border: Border.all(color: const Color(0xFFE2E8F0)),
                                ),
                                child: _buildLargeImage(allImages[_selectedImageIndex.clamp(0, allImages.length - 1)]),
                              ),
                            ),
                            const SizedBox(width: 16),
                            // Danh sách thumbnails
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Album hình ảnh (${allImages.length} ảnh)',
                                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: Color(0xFF334155)),
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: List.generate(allImages.length, (idx) {
                                      final isSelected = idx == _selectedImageIndex;
                                      return InkWell(
                                        onTap: () => setState(() => _selectedImageIndex = idx),
                                        borderRadius: BorderRadius.circular(6),
                                        child: Container(
                                          width: 60,
                                          height: 60,
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(6),
                                            border: Border.all(
                                              color: isSelected ? AppColors.brand600 : const Color(0xFFCBD5E1),
                                              width: isSelected ? 2 : 1,
                                            ),
                                          ),
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(5),
                                            child: _buildLargeImage(allImages[idx]),
                                          ),
                                        ),
                                      );
                                    }),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                      ],

                      // 2. Thống kê 4 Card số liệu
                      Row(
                        children: [
                          _statTile(
                            title: 'Giá niêm yết',
                            value: hasRange
                                ? '${currencyFormat.format(range.minPrice)} - ${currencyFormat.format(range.maxPrice)}'
                                : currencyFormat.format(item.price),
                            color: const Color(0xFF0F172A),
                            subtext: hasRange ? '${item.options.length} nhóm phân loại' : 'Giá chuẩn',
                          ),
                          const SizedBox(width: 12),
                          _statTile(
                            title: 'Tồn khả dụng',
                            value: '${item.stockAvailable}',
                            color: item.isOutOfStock ? const Color(0xFFDC2626) : const Color(0xFF16A34A),
                            subtext: 'Kho: ${item.stockOnHand} | Đặt: ${item.stockReserved}',
                          ),
                          const SizedBox(width: 12),
                          _statTile(
                            title: 'Doanh số đã bán',
                            value: '${widget.soldCount} sp',
                            color: const Color(0xFF2563EB),
                            subtext: 'Hoàn tất giao',
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // 3. Thông số kỹ thuật (Specs)
                      const Text(
                        'Thông số kỹ thuật',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                      ),
                      const SizedBox(height: 8),
                      specsAsync.when(
                        data: (specs) {
                          if (specs.isEmpty) {
                            return const Text('Chưa có thông số kỹ thuật nào được nhập.', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13));
                          }
                          return Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Table(
                              columnWidths: const {
                                0: FixedColumnWidth(160),
                                1: FlexColumnWidth(),
                              },
                              border: const TableBorder(
                                horizontalInside: BorderSide(color: Color(0xFFE2E8F0)),
                              ),
                              children: specs.map((s) {
                                return TableRow(
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                      child: Text(
                                        specKeyLabels[s.key] ?? s.key,
                                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Color(0xFF475569)),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                      child: Text(
                                        s.value,
                                        style: const TextStyle(fontSize: 13, color: Color(0xFF0F172A)),
                                      ),
                                    ),
                                  ],
                                );
                              }).toList(),
                            ),
                          );
                        },
                        loading: () => const LinearProgressIndicator(),
                        error: (e, _) => Text('Lỗi: $e'),
                      ),
                      const SizedBox(height: 18),

                      // 4. Các nhóm tuỳ chọn & biến thể
                      if (item.options.isNotEmpty) ...[
                        Text(
                          'Nhóm phân loại & Biến thể (${item.options.length} nhóm)',
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                        ),
                        const SizedBox(height: 8),
                        ...item.options.map((opt) {
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  opt.name,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: Color(0xFF1E293B)),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: opt.choices.map((c) {
                                    final diffText = c.priceDiff == 0
                                        ? 'Giá gốc'
                                        : (c.priceDiff > 0 ? '+${currencyFormat.format(c.priceDiff)}' : currencyFormat.format(c.priceDiff));
                                    return Chip(
                                      backgroundColor: Colors.white,
                                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                                      label: Text('${c.label} ($diffText)', style: const TextStyle(fontSize: 12)),
                                    );
                                  }).toList(),
                                ),
                              ],
                            ),
                          );
                        }),
                        const SizedBox(height: 18),
                      ],

                      // 5. Mô tả chi tiết
                      const Text(
                        'Mô tả chi tiết',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Text(
                          item.description?.isNotEmpty == true
                              ? item.description!
                              : 'Chưa có mô tả chi tiết cho sản phẩm này.',
                          style: const TextStyle(fontSize: 13.5, color: Color(0xFF334155), height: 1.5),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Đóng'),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.brand600,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 17),
                    label: const Text('Chỉnh sửa sản phẩm này'),
                    onPressed: () {
                      Navigator.pop(context);
                      showDialog(
                        context: context,
                        barrierDismissible: false,
                        builder: (ctx) => SellerProductFormDialog(item: item),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statTile({
    required String title,
    required String value,
    required Color color,
    required String subtext,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: color),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(subtext, style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
          ],
        ),
      ),
    );
  }

  Widget _buildLargeImage(String raw) {
    final trimmed = Base64ImageCache.normalizeImageInput(raw);
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return Image.network(trimmed, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.broken_image));
    }
    if (trimmed.startsWith('assets/') || trimmed.startsWith('/assets/')) {
      return Image.network(
        trimmed.startsWith('/') ? trimmed.substring(1) : trimmed,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Icon(Icons.broken_image),
      );
    }
    final bytes = _safeBase64Decode(trimmed);
    if (bytes != null && bytes.isNotEmpty) {
      return Image.memory(bytes, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.broken_image));
    }
    return const Icon(Icons.broken_image);
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// FORM THÊM / SỬA SẢN PHẨM CHIA 3 TAB + ALBUM ẢNH + CẢNH BÁO HỦY (Mục 8, 9, 10)
// ═══════════════════════════════════════════════════════════════════════════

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

class SellerProductFormDialog extends ConsumerStatefulWidget {
  const SellerProductFormDialog({
    super.key,
    this.item,
    this.initialCategoryId,
  });

  final SellerStockItem? item;
  final String? initialCategoryId;

  @override
  ConsumerState<SellerProductFormDialog> createState() =>
      _SellerProductFormDialogState();
}

class _SellerProductFormDialogState
    extends ConsumerState<SellerProductFormDialog>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  late final TabController _tabController;

  late final TextEditingController _nameController;
  late final TextEditingController _skuController;
  late final TextEditingController _priceController;
  late final TextEditingController _stockController;
  late final TextEditingController _descController;
  final TextEditingController _newImageInputController = TextEditingController();

  String? _selectedCategory;
  late bool _isAvailable;
  bool _isSaving = false;
  bool _isLoadingDetails = false;
  bool _isDirty = false;

  // Album ảnh sản phẩm (Mục 9)
  final List<String> _albumImages = [];

  // Key-value cho thông số kỹ thuật (Specs)
  final Map<String, TextEditingController> _specControllers = {};
  final Set<String> _initialSpecKeys = {};
  final Set<String> _removedSpecKeys = {};

  // Nhóm biến thể tuỳ chọn (Options)
  final List<_OptionGroupData> _optionGroups = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);

    final p = widget.item;
    _nameController = TextEditingController(text: p?.productName ?? '');
    _skuController = TextEditingController(text: p?.sku ?? '');
    _priceController = TextEditingController(
      text: p != null ? formatThousands(p.price) : '',
    );
    _stockController = TextEditingController(text: p != null ? p.stockOnHand.toString() : '10');
    _descController = TextEditingController();
    _selectedCategory = p?.categoryId ?? widget.initialCategoryId;
    _isAvailable = p?.isAvailable ?? true;

    if (p != null) {
      if (p.images.isNotEmpty) {
        _albumImages.addAll(p.images);
      } else if (p.imageData != null && p.imageData!.isNotEmpty) {
        _albumImages.add(p.imageData!);
      }
    }

    // Các thông số tiêu chuẩn
    const standardKeys = ['chip', 'ram', 'rom', 'screen', 'battery', 'os', 'weight'];
    for (final k in standardKeys) {
      _specControllers[k] = TextEditingController(text: '');
    }

    // Lắng nghe thay đổi để đánh dấu form đã bị sửa (Dirty-tracking - Mục 10)
    void markDirty() {
      if (!_isDirty) setState(() => _isDirty = true);
    }

    _nameController.addListener(markDirty);
    _skuController.addListener(markDirty);
    _priceController.addListener(markDirty);
    _stockController.addListener(markDirty);
    _descController.addListener(markDirty);

    if (p != null) {
      _loadProductDetails(p.productId);
    }
  }

  Future<void> _loadProductDetails(String productId) async {
    setState(() => _isLoadingDetails = true);
    try {
      final prod = await ref.read(productProvider(productId).future);
      if (prod != null && mounted) {
        if (prod.description != null && _descController.text.isEmpty) {
          _descController.text = prod.description!;
        }
        if (_albumImages.isEmpty) {
          if (prod.images.isNotEmpty) {
            _albumImages.addAll(prod.images);
          } else if (prod.imageData != null) {
            _albumImages.add(prod.imageData!);
          }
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
      debugPrint('Lỗi tải thông tin chi tiết: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoadingDetails = false);
      }
    }
  }

  void _generateSkuAutomatically() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập Tên sản phẩm trước khi tạo SKU tự động!')),
      );
      return;
    }

    // Tạo tiền tố từ các chữ cái đầu
    final words = name.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9\s]'), '').split(RegExp(r'\s+'));
    String prefix = words.take(3).map((w) => w.isNotEmpty ? w[0] : '').join();
    if (prefix.length < 2) prefix = (name.length >= 3 ? name.substring(0, 3) : name).toUpperCase();

    final rand = Random().nextInt(900) + 100;
    final generated = '$prefix-$rand';
    setState(() {
      _skuController.text = generated;
      _isDirty = true;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Đã tự động tạo mã SKU: $generated'), duration: const Duration(seconds: 2)),
    );
  }

  Future<void> _addImageToAlbum() async {
    final rawText = _newImageInputController.text;
    final text = Base64ImageCache.normalizeImageInput(rawText);
    if (text.isEmpty) return;

    final isUrl = text.startsWith('http://') ||
        text.startsWith('https://') ||
        text.startsWith('assets/') ||
        text.startsWith('/assets/');

    if (!isUrl) {
      final diagError = Base64ImageCache.diagnoseBase64Error(text);
      final decoded = diagError == null ? Base64ImageCache.decode(text) : null;
      if (diagError != null || decoded == null || decoded.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              diagError ??
                  '⚠️ Chuỗi ảnh không hợp lệ! Vui lòng dán đúng URL (https://...) hoặc bấm nút "Tải ảnh từ máy".',
            ),
            backgroundColor: const Color(0xFFDC2626),
            duration: const Duration(seconds: 5),
          ),
        );
        return;
      }

      // Kiểm tra thực tế qua engine giải mã ảnh của trình duyệt / Skia
      try {
        final codec = await ui.instantiateImageCodec(decoded);
        final frame = await codec.getNextFrame();
        frame.image.dispose();
        codec.dispose();
      } catch (_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              '⚠️ Trình duyệt không giải mã được dữ liệu Base64 này (ảnh bị lỗi hoặc bị cắt cụt). Hãy dùng nút "Tải ảnh từ máy" để đảm bảo 100% hiển thị.',
            ),
            backgroundColor: Color(0xFFDC2626),
            duration: Duration(seconds: 5),
          ),
        );
        return;
      }
    }

    if (!mounted) return;
    if (_albumImages.contains(text)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ảnh này đã có trong album!')),
      );
      return;
    }
    setState(() {
      _albumImages.add(text);
      _newImageInputController.clear();
      _isDirty = true;
    });
  }

  Future<void> _pickImageFromComputer() async {
    final dataUrl = await pickImageFileAsDataUrl();
    if (dataUrl == null || dataUrl.isEmpty || !mounted) return;
    if (_albumImages.contains(dataUrl)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ảnh này đã có trong album!')),
      );
      return;
    }
    setState(() {
      _albumImages.add(dataUrl);
      _isDirty = true;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Đã tải ảnh từ máy tính vào album sản phẩm!'),
        backgroundColor: Color(0xFF16A34A),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _handleCancel() {
    if (!_isDirty) {
      Navigator.pop(context);
      return;
    }

    // Popup cảnh báo xác nhận khi huỷ nếu đã sửa (Mục 10)
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xác nhận huỷ bỏ'),
        content: const Text('Các thông tin bạn vừa nhập hoặc thay đổi sẽ không được lưu. Bạn có chắc chắn muốn thoát?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tiếp tục chỉnh sửa'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFDC2626), foregroundColor: Colors.white),
            onPressed: () {
              Navigator.pop(ctx); // Đóng alert
              Navigator.pop(context); // Đóng form dialog
            },
            child: const Text('Đồng ý thoát'),
          ),
        ],
      ),
    );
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
                labelText: 'Tên thông số (vd: GPU, Cổng kết nối, Chất liệu)',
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
                  _isDirty = true;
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
    _tabController.dispose();
    _nameController.dispose();
    _skuController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _descController.dispose();
    _newImageInputController.dispose();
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

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800, maxHeight: 820),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isNew ? 'Thêm Sản Phẩm Mới' : 'Chỉnh Sửa Sản Phẩm',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: _handleCancel,
                    ),
                  ],
                ),
                if (_isLoadingDetails)
                  const LinearProgressIndicator()
                else
                  const SizedBox(height: 8),

                // Thanh 3 Tab (Mục 8)
                TabBar(
                  controller: _tabController,
                  labelColor: AppColors.brand600,
                  unselectedLabelColor: const Color(0xFF64748B),
                  indicatorColor: AppColors.brand600,
                  indicatorWeight: 3,
                  tabs: const [
                    Tab(icon: Icon(Icons.info_outline, size: 18), text: '1. Thông tin cơ bản'),
                    Tab(icon: Icon(Icons.tune, size: 18), text: '2. Thông số kỹ thuật'),
                    Tab(icon: Icon(Icons.sell_outlined, size: 18), text: '3. Giá & Biến thể'),
                  ],
                ),
                const SizedBox(height: 16),

                // Nội dung các Tab
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      // TAB 1: THÔNG TIN CƠ BẢN
                      SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextFormField(
                              controller: _nameController,
                              decoration: const InputDecoration(
                                labelText: 'Tên sản phẩm *',
                                hintText: 'VD: Laptop Dell XPS 14 9440',
                                border: OutlineInputBorder(),
                              ),
                              validator: (v) => v == null || v.trim().isEmpty ? 'Vui lòng nhập tên sản phẩm' : null,
                            ),
                            const SizedBox(height: 16),

                            // Danh mục & Trạng thái kinh doanh
                            Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: categoriesAsync.when(
                                    data: (categories) => DropdownButtonFormField<String>(
                                      value: _selectedCategory != null && categories.any((c) => c.id == _selectedCategory)
                                          ? _selectedCategory
                                          : null,
                                      decoration: const InputDecoration(
                                        labelText: 'Danh mục sản phẩm *',
                                        border: OutlineInputBorder(),
                                      ),
                                      items: categories
                                          .map((c) => DropdownMenuItem(value: c.id, child: Text('${c.icon ?? "📦"} ${c.name}')))
                                          .toList(),
                                      onChanged: (val) {
                                        setState(() {
                                          _selectedCategory = val;
                                          _isDirty = true;
                                        });
                                      },
                                      validator: (v) => v == null ? 'Chọn danh mục' : null,
                                    ),
                                    loading: () => const LinearProgressIndicator(),
                                    error: (_, __) => const Text('Lỗi tải danh mục'),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  flex: 2,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      border: Border.all(color: const Color(0xFFCBD5E1)),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: SwitchListTile(
                                      dense: true,
                                      title: Text(
                                        _isAvailable ? 'Đang mở bán' : 'Tạm ẩn SP',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                          color: _isAvailable ? const Color(0xFF166534) : const Color(0xFF64748B),
                                        ),
                                      ),
                                      value: _isAvailable,
                                      onChanged: (val) {
                                        setState(() {
                                          _isAvailable = val;
                                          _isDirty = true;
                                        });
                                      },
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),

                            // Album hình ảnh (Mục 9)
                            const Text(
                              'Album hình ảnh sản phẩm (Hỗ trợ 1-9 ảnh)',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1E293B)),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _newImageInputController,
                                    onSubmitted: (_) => _addImageToAlbum(),
                                    decoration: const InputDecoration(
                                      labelText: 'Dán đường dẫn ảnh URL (https://...) hoặc chuỗi Base64',
                                      border: OutlineInputBorder(),
                                      isDense: true,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.brand600,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                  ),
                                  onPressed: _addImageToAlbum,
                                  icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
                                  label: const Text('Thêm ảnh'),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: const Color(0xFF0F172A),
                                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                  ),
                                  onPressed: _pickImageFromComputer,
                                  icon: const Icon(Icons.upload_file_rounded, size: 18, color: AppColors.brand600),
                                  label: const Text('Tải ảnh từ máy', style: TextStyle(fontWeight: FontWeight.w600)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            if (_albumImages.isEmpty)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: const Color(0xFFE2E8F0)),
                                ),
                                child: const Center(
                                  child: Text('Chưa có ảnh nào trong album. Hãy dán URL/Base64 để thêm.', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13)),
                                ),
                              )
                            else
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: List.generate(_albumImages.length, (idx) {
                                  final isMain = idx == 0;
                                  return Tooltip(
                                    message: isMain
                                        ? 'Đây đang là Ảnh bìa chính của sản phẩm'
                                        : 'Bấm vào ảnh để đặt làm Ảnh bìa chính',
                                    child: Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        InkWell(
                                          onTap: isMain
                                              ? null
                                              : () {
                                                  setState(() {
                                                    final picked = _albumImages.removeAt(idx);
                                                    _albumImages.insert(0, picked);
                                                    _isDirty = true;
                                                  });
                                                  ScaffoldMessenger.of(context).showSnackBar(
                                                    const SnackBar(
                                                      content: Text('Đã đặt làm Ảnh bìa chính!'),
                                                      duration: Duration(seconds: 1),
                                                    ),
                                                  );
                                                },
                                          borderRadius: BorderRadius.circular(8),
                                          child: Container(
                                            width: 80,
                                            height: 80,
                                            decoration: BoxDecoration(
                                              borderRadius: BorderRadius.circular(8),
                                              border: Border.all(
                                                color: isMain ? AppColors.brand600 : const Color(0xFFCBD5E1),
                                                width: isMain ? 2 : 1,
                                              ),
                                            ),
                                            child: ClipRRect(
                                              borderRadius: BorderRadius.circular(7),
                                              child: _buildSmallImage(_albumImages[idx]),
                                            ),
                                          ),
                                        ),
                                        if (isMain)
                                          Positioned(
                                            bottom: 0,
                                            left: 0,
                                            right: 0,
                                            child: Container(
                                              color: AppColors.brand600,
                                              padding: const EdgeInsets.symmetric(vertical: 2),
                                              child: const Text(
                                                'Ảnh bìa',
                                                textAlign: TextAlign.center,
                                                style: TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.bold),
                                              ),
                                            ),
                                          ),
                                        // Nút xoá ảnh
                                        Positioned(
                                          top: -6,
                                          right: -6,
                                          child: InkWell(
                                            onTap: () {
                                              setState(() {
                                                _albumImages.removeAt(idx);
                                                _isDirty = true;
                                              });
                                            },
                                            child: Container(
                                              decoration: const BoxDecoration(
                                                color: Colors.red,
                                                shape: BoxShape.circle,
                                              ),
                                              padding: const EdgeInsets.all(3),
                                              child: const Icon(Icons.close, size: 12, color: Colors.white),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                              ),
                            const SizedBox(height: 18),

                            // Mô tả chi tiết
                            TextFormField(
                              controller: _descController,
                              decoration: const InputDecoration(
                                labelText: 'Mô tả chi tiết sản phẩm (Hỗ trợ Markdown)',
                                border: OutlineInputBorder(),
                              ),
                              maxLines: 4,
                            ),
                          ],
                        ),
                      ),

                      // TAB 2: THÔNG SỐ KỸ THUẬT (SPECS)
                      SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Cặp thông số kỹ thuật (Specs)',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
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
                                        onChanged: (_) => _isDirty = true,
                                        decoration: InputDecoration(
                                          isDense: true,
                                          hintText: 'Nhập ${specKeyLabels[entry.key] ?? entry.key}...',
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
                                          _isDirty = true;
                                        });
                                      },
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),

                      // TAB 3: GIÁ BÁN & BIẾN THỂ
                      SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Mã SKU + Nút tự sinh SKU tự động (Mục 8)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: _skuController,
                                    decoration: InputDecoration(
                                      labelText: 'Mã SKU *',
                                      hintText: 'VD: ROG-P7-512',
                                      border: const OutlineInputBorder(),
                                      suffixIcon: IconButton(
                                        tooltip: 'Tự động tạo mã SKU',
                                        icon: const Icon(Icons.auto_awesome, color: Color(0xFF2563EB)),
                                        onPressed: _generateSkuAutomatically,
                                      ),
                                    ),
                                    validator: (v) => v == null || v.trim().isEmpty ? 'Vui lòng nhập hoặc tự tạo mã SKU' : null,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  ),
                                  onPressed: _generateSkuAutomatically,
                                  icon: const Icon(Icons.auto_awesome, size: 17, color: Color(0xFF2563EB)),
                                  label: const Text('Tạo SKU', style: TextStyle(fontWeight: FontWeight.bold)),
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
                                      labelText: 'Giá niêm yết (VNĐ) *',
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
                                  ),
                              ],
                            ),
                            const SizedBox(height: 20),

                            // Nhóm tuỳ chọn & biến thể (Options)
                            _buildOptionsSection(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const Divider(height: 24),
                // Footer
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: (_isSaving || _isLoadingDetails) ? null : _handleCancel,
                      child: const Text('Hủy bỏ', style: TextStyle(color: Color(0xFF64748B))),
                    ),
                    Wrap(
                      spacing: 10,
                      children: [
                        if (_tabController.index > 0)
                          OutlinedButton.icon(
                            onPressed: () => setState(() => _tabController.animateTo(_tabController.index - 1)),
                            icon: const Icon(Icons.arrow_back, size: 16),
                            label: const Text('Quay lại'),
                          ),
                        if (_tabController.index < 2)
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F172A), foregroundColor: Colors.white),
                            onPressed: () => setState(() => _tabController.animateTo(_tabController.index + 1)),
                            icon: const Icon(Icons.arrow_forward, size: 16),
                            label: const Text('Tiếp theo'),
                          ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.brand600,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                          ),
                          onPressed: (_isSaving || _isLoadingDetails) ? null : _save,
                          child: _isSaving
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : Text(isNew ? 'Thêm mới' : 'Lưu thay đổi'),
                        ),
                      ],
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

  Widget _buildSmallImage(String raw) {
    final trimmed = Base64ImageCache.normalizeImageInput(raw);
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return Image.network(
        trimmed,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Tooltip(
          message: 'Không tải được ảnh từ URL này (có thể link không phải file ảnh trực tiếp hoặc bị chặn CORS). Hãy dùng nút "Tải ảnh từ máy" để chuyển sang Base64 ổn định 100%.',
          child: Icon(Icons.broken_image, size: 22, color: Color(0xFFDC2626)),
        ),
      );
    }
    if (trimmed.startsWith('assets/') || trimmed.startsWith('/assets/')) {
      return Image.network(
        trimmed.startsWith('/') ? trimmed.substring(1) : trimmed,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Icon(Icons.broken_image, size: 20),
      );
    }
    final bytes = _safeBase64Decode(trimmed);
    if (bytes != null && bytes.isNotEmpty) {
      return Image.memory(
        bytes,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Tooltip(
          message: 'Dữ liệu Base64 bị cắt cụt hoặc không đúng định dạng ảnh (PNG/JPG/WebP).',
          child: Icon(Icons.broken_image, size: 22, color: Color(0xFFDC2626)),
        ),
      );
    }
    return const Icon(Icons.broken_image, size: 20);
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
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            OutlinedButton.icon(
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Thêm nhóm tuỳ chọn'),
              onPressed: () {
                setState(() {
                  _optionGroups.add(_OptionGroupData(name: '', choices: [_OptionChoiceData(label: '', priceDiff: 0)]));
                  _isDirty = true;
                });
              },
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Mẫu thêm nhanh
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionChip(
              avatar: const Icon(Icons.smartphone, size: 15, color: Color(0xFF2563EB)),
              label: const Text('Mẫu ĐT (Phiên bản + Màu)'),
              onPressed: () {
                setState(() {
                  _optionGroups.addAll([
                    _OptionGroupData(name: 'Phiên bản', choices: [
                      _OptionChoiceData(label: '128GB', priceDiff: 0),
                      _OptionChoiceData(label: '256GB', priceDiff: 2000000),
                      _OptionChoiceData(label: '512GB', priceDiff: 5000000),
                    ]),
                    _OptionGroupData(name: 'Màu sắc', choices: [
                      _OptionChoiceData(label: 'Trắng', priceDiff: 0),
                      _OptionChoiceData(label: 'Đen', priceDiff: 0),
                      _OptionChoiceData(label: 'Tím', priceDiff: 0),
                    ]),
                  ]);
                  _isDirty = true;
                });
              },
            ),
            ActionChip(
              avatar: const Icon(Icons.laptop_chromebook, size: 15, color: Color(0xFF16A34A)),
              label: const Text('Mẫu Laptop (Cấu hình)'),
              onPressed: () {
                setState(() {
                  _optionGroups.addAll([
                    _OptionGroupData(name: 'RAM', choices: [
                      _OptionChoiceData(label: '16GB', priceDiff: 0),
                      _OptionChoiceData(label: '32GB', priceDiff: 1500000),
                    ]),
                    _OptionGroupData(name: 'Ổ cứng SSD', choices: [
                      _OptionChoiceData(label: '512GB SSD', priceDiff: 0),
                      _OptionChoiceData(label: '1TB SSD', priceDiff: 1200000),
                    ]),
                  ]);
                  _isDirty = true;
                });
              },
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (_optionGroups.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: const Text('Chưa có nhóm tuỳ chọn nào. Bấm nút Thêm hoặc chọn mẫu phía trên.', style: TextStyle(fontSize: 13, color: Color(0xFF64748B))),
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
                    labelText: 'Tên nhóm tuỳ chọn (vd: Màu sắc, RAM, Dung lượng...)',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => _isDirty = true,
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                onPressed: () {
                  setState(() {
                    group.dispose();
                    _optionGroups.removeAt(groupIndex);
                    _isDirty = true;
                  });
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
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
                            labelText: 'Tên lựa chọn (vd: 128GB)',
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (_) => _isDirty = true,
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
                                border: OutlineInputBorder(),
                              ),
                              onChanged: (_) {
                                _isDirty = true;
                                setState(() {});
                              },
                            ),
                            if (basePrice > 0)
                              Text(
                                '= ${formatPrice(previewPrice)}',
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF16A34A)),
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
                          onChanged: (_) => _isDirty = true,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline, color: Colors.red, size: 20),
                        onPressed: () {
                          setState(() {
                            choice.dispose();
                            group.choices.removeAt(cIdx);
                            _isDirty = true;
                          });
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
          TextButton.icon(
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Thêm giá trị lựa chọn'),
            onPressed: () {
              setState(() {
                group.choices.add(_OptionChoiceData(label: '', priceDiff: 0));
                _isDirty = true;
              });
            },
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      _tabController.animateTo(0);
      return;
    }

    for (final g in _optionGroups) {
      if (g.nameController.text.trim().isEmpty &&
          g.choices.any((c) => c.labelController.text.trim().isNotEmpty)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Vui lòng nhập tên cho nhóm tuỳ chọn!'), backgroundColor: Colors.orange),
        );
        _tabController.animateTo(2);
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
            imageData: _albumImages.isNotEmpty ? _albumImages.first : null,
            images: _albumImages,
            options: options,
            specs: specs,
            removedSpecKeys: removedSpecs,
            initialStock: int.tryParse(_stockController.text.trim()) ?? 0,
            staffUid: staffUid,
          );

      ref.read(catalogRepositoryProvider).invalidateProductCache();
      ref.invalidate(allCatalogProductsProvider);
      ref.invalidate(productProvider(savedId));
      ref.invalidate(productSpecsProvider(savedId));
      ref.invalidate(sellerProductsStreamProvider);
      ref.invalidate(filteredSellerProductsProvider);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.item == null ? 'Đã thêm mới sản phẩm thành công!' : 'Đã cập nhật sản phẩm thành công!'),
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

// ═══════════════════════════════════════════════════════════════════════════
// DIALOG NHẬP SẢN PHẨM TỪ FILE EXCEL / CSV (Mục 11)
// ═══════════════════════════════════════════════════════════════════════════

class _ImportProductsDialog extends ConsumerStatefulWidget {
  const _ImportProductsDialog();

  @override
  ConsumerState<_ImportProductsDialog> createState() => _ImportProductsDialogState();
}

class _ImportProductsDialogState extends ConsumerState<_ImportProductsDialog> {
  final TextEditingController _csvContentController = TextEditingController();
  bool _isImporting = false;
  List<({
    String name,
    String sku,
    String categoryId,
    num price,
    int stock,
    String? description,
    String? imageData,
  })> _parsedItems = [];
  List<String> _parseErrors = [];

  @override
  void dispose() {
    _csvContentController.dispose();
    super.dispose();
  }

  void _downloadTemplateFile() {
    CsvExporter.exportCsv(
      filename: 'Mau_Nhap_San_Pham.csv',
      headers: ['Tên sản phẩm', 'Mã SKU', 'Mã danh mục', 'Giá bán', 'Tồn kho', 'Mô tả', 'Ảnh URL hoặc Base64'],
      rows: [
        ['Laptop Dell XPS 14 9440', 'XPS14-U7', 'laptop', '52990000', '10', 'Màn hình 3.2K OLED 120Hz Core Ultra 7', ''],
        ['Điện thoại ASUS ROG Phone 7', 'ROG-P7-256', 'phone', '18990000', '15', 'Snapdragon 8 Gen 2 Pin 6000mAh', ''],
      ],
    );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đã tải xuống file mẫu Mau_Nhap_San_Pham.csv'), backgroundColor: Color(0xFF16A34A)),
    );
  }

  Future<void> _pickFileFromComputer() async {
    try {
      final text = await pickCsvOrTextFile();
      if (text != null && text.trim().isNotEmpty) {
        _csvContentController.text = text;
        _parseCsvContent(text);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi đọc file: $e'), backgroundColor: Colors.red),
      );
    }
  }

  void _parseCsvContent(String content) {
    final lines = content.split(RegExp(r'\r?\n')).where((l) => l.trim().isNotEmpty).toList();
    if (lines.length <= 1) {
      setState(() {
        _parsedItems = [];
        _parseErrors = ['File rỗng hoặc chỉ có dòng tiêu đề.'];
      });
      return;
    }

    final items = <({
      String name,
      String sku,
      String categoryId,
      num price,
      int stock,
      String? description,
      String? imageData,
    })>[];
    final errors = <String>[];

    // Bỏ qua dòng header đầu tiên
    for (int i = 1; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.isEmpty) continue;

      // Tách cột theo dấu phẩy hoặc chấm phẩy
      final cols = _splitCsvLine(line);
      if (cols.length < 5) {
        errors.add('Dòng ${i + 1}: Thiếu cột (Cần tối thiểu: Tên, SKU, Danh mục, Giá, Tồn kho)');
        continue;
      }

      final name = cols[0].trim();
      final sku = cols[1].trim();
      final cat = cols[2].trim();
      final priceNum = num.tryParse(cols[3].trim().replaceAll('.', '').replaceAll(',', ''));
      final stockNum = int.tryParse(cols[4].trim());
      final desc = cols.length > 5 ? cols[5].trim() : null;
      final img = cols.length > 6 ? cols[6].trim() : null;

      if (name.isEmpty) {
        errors.add('Dòng ${i + 1}: Tên sản phẩm không được để trống');
        continue;
      }
      if (sku.isEmpty) {
        errors.add('Dòng ${i + 1}: Mã SKU không được để trống');
        continue;
      }
      if (cat.isEmpty) {
        errors.add('Dòng ${i + 1}: Mã danh mục không được để trống');
        continue;
      }
      if (priceNum == null || priceNum < 0) {
        errors.add('Dòng ${i + 1}: Giá bán không hợp lệ ("${cols[3]}")');
        continue;
      }
      if (stockNum == null || stockNum < 0) {
        errors.add('Dòng ${i + 1}: Tồn kho không hợp lệ ("${cols[4]}")');
        continue;
      }

      items.add((
        name: name,
        sku: sku,
        categoryId: cat,
        price: priceNum,
        stock: stockNum,
        description: desc,
        imageData: img,
      ));
    }

    setState(() {
      _parsedItems = items;
      _parseErrors = errors;
    });
  }

  List<String> _splitCsvLine(String line) {
    final result = <String>[];
    var current = StringBuffer();
    bool inQuotes = false;

    for (int i = 0; i < line.length; i++) {
      final ch = line[i];
      if (ch == '"') {
        inQuotes = !inQuotes;
      } else if ((ch == ',' || ch == ';') && !inQuotes) {
        result.add(current.toString().trim());
        current.clear();
      } else {
        current.write(ch);
      }
    }
    result.add(current.toString().trim());
    return result;
  }

  Future<void> _executeImport() async {
    if (_parsedItems.isEmpty) return;
    setState(() => _isImporting = true);

    try {
      final authUser = ref.read(firebaseAuthProvider).currentUser;
      final staffUid = authUser?.uid ?? 'seller';

      final count = await ref.read(sellerRepositoryProvider).batchImportProducts(
            items: _parsedItems,
            staffUid: staffUid,
          );

      ref.read(catalogRepositoryProvider).invalidateProductCache();
      ref.invalidate(allCatalogProductsProvider);
      ref.invalidate(sellerProductsStreamProvider);
      ref.invalidate(filteredSellerProductsProvider);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Đã nhập thành công $count sản phẩm từ file Excel!'),
            backgroundColor: const Color(0xFF16A34A),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi nhập sản phẩm: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isImporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 720),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Nhập Sản Phẩm Hàng Loạt từ Excel (CSV)',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                ],
              ),
              const SizedBox(height: 12),

              // Hướng dẫn & Tải file mẫu
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: Color(0xFF2563EB), size: 22),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Định dạng các cột: Tên SP, SKU, Mã danh mục (phone, laptop...), Giá bán, Tồn kho, Mô tả, Ảnh.',
                        style: TextStyle(fontSize: 12.5, color: Color(0xFF1E40AF)),
                      ),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF2563EB),
                        side: const BorderSide(color: Color(0xFF93C5FD)),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      ),
                      onPressed: _downloadTemplateFile,
                      icon: const Icon(Icons.file_download_outlined, size: 16),
                      label: const Text('Tải file mẫu .csv', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Chọn file hoặc dán dữ liệu
              Row(
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F172A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                    onPressed: _pickFileFromComputer,
                    icon: const Icon(Icons.folder_open, size: 18),
                    label: const Text('Chọn file CSV từ máy'),
                  ),
                  const SizedBox(width: 12),
                  const Text('hoặc dán trực tiếp nội dung CSV vào ô bên dưới:'),
                ],
              ),
              const SizedBox(height: 8),

              TextField(
                controller: _csvContentController,
                maxLines: 4,
                decoration: const InputDecoration(
                  hintText: 'Dán các dòng CSV vào đây hoặc bấm nút Chọn file phía trên...',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: _parseCsvContent,
              ),
              const SizedBox(height: 12),

              // Kết quả kiểm tra
              if (_parsedItems.isNotEmpty || _parseErrors.isNotEmpty) ...[
                Wrap(
                  spacing: 12,
                  children: [
                    if (_parsedItems.isNotEmpty)
                      Chip(
                        backgroundColor: const Color(0xFFDCFCE7),
                        side: const BorderSide(color: Color(0xFF86EFAC)),
                        avatar: const Icon(Icons.check_circle, size: 16, color: Color(0xFF16A34A)),
                        label: Text('Hợp lệ: ${_parsedItems.length} sản phẩm', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF166534))),
                      ),
                    if (_parseErrors.isNotEmpty)
                      Chip(
                        backgroundColor: const Color(0xFFFEE2E2),
                        side: const BorderSide(color: Color(0xFFFECACA)),
                        avatar: const Icon(Icons.error, size: 16, color: Colors.red),
                        label: Text('Lỗi: ${_parseErrors.length} dòng', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF991B1B))),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
              ],

              // Danh sách xem trước
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: _parsedItems.isEmpty
                      ? const Center(
                          child: Text('Chưa có sản phẩm hợp lệ nào được phân tích.', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13)),
                        )
                      : ListView.separated(
                          itemCount: _parsedItems.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (ctx, i) {
                            final item = _parsedItems[i];
                            return ListTile(
                              dense: true,
                              title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                              subtitle: Text('SKU: ${item.sku} • Danh mục: ${item.categoryId} • Tồn: ${item.stock}'),
                              trailing: Text(
                                '${formatThousands(item.price)}₫',
                                style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                              ),
                            );
                          },
                        ),
                ),
              ),

              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(onPressed: () => Navigator.pop(context), child: const Text('Huỷ')),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF16A34A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    ),
                    onPressed: (_isImporting || _parsedItems.isEmpty) ? null : _executeImport,
                    icon: _isImporting
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.file_upload, size: 18),
                    label: Text(_isImporting ? 'Đang nhập...' : 'Xác nhận nhập ${_parsedItems.length} sản phẩm'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// QUẢN LÝ DANH MỤC SẢN PHẨM (Category Manager Dialog)
// ═══════════════════════════════════════════════════════════════════════════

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
      final sortOrder = int.tryParse(_sortCtrl.text.trim()) ?? 0;
      await ref.read(sellerRepositoryProvider).saveCategory(
            categoryId: _editingCategoryId,
            name: name,
            sortOrder: sortOrder,
            icon: _iconCtrl.text.trim(),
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
      await ref.read(sellerRepositoryProvider).deleteCategory(cat.id);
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
