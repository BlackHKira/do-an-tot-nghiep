// lib/features/seller/seller_orders_screen.dart
// Màn hình Quản lý Đơn hàng cho Người bán (Seller) & Quản trị viên (Admin).
// Tích hợp đầy đủ theo đặc tả Use Case & UI Spec:
// 1. Lọc thời gian (Time picker: 30 ngày, Hôm nay, Tuần này, Tùy chọn ngày) + Nút "Áp dụng" & "Đặt lại"
// 2. Tab trạng thái đơn hàng (Tất cả, Chờ duyệt, Đã duyệt, Đang đóng gói, Đang giao, Thành công, Đã huỷ)
// 3. Thumbnail ảnh sản phẩm trong danh sách đơn hàng
// 4. View icon (👁️) mở Modal xem toàn bộ Chi tiết đơn hàng & Lịch sử tiến trình
// 5. Phân trang mặc định 20 bản ghi / trang (< và >) + Màn hình khi rỗng "Không có kết quả" (MH2)

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/customer_tier.dart';
import '../../core/firebase_providers.dart';
import '../../core/format.dart';
import '../../core/image_cache_helper.dart';
import '../../core/theme.dart';
import '../../models/order.dart';
import 'seller_providers.dart';

enum _OrderTimePreset {
  allTime('Toàn thời gian'),
  today('Hôm nay'),
  thisWeek('Tuần này'),
  last30Days('30 ngày gần nhất'),
  custom('Tùy chọn ngày');

  const _OrderTimePreset(this.label);
  final String label;
}

class SellerOrdersScreen extends ConsumerStatefulWidget {
  const SellerOrdersScreen({super.key});

  @override
  ConsumerState<SellerOrdersScreen> createState() => _SellerOrdersScreenState();
}

class _SellerOrdersScreenState extends ConsumerState<SellerOrdersScreen> {
  static const int _pageSize = 20;

  final TextEditingController _searchController = TextEditingController();

  // Trạng thái đang chọn trên thanh bộ lọc (chờ bấm nút "Áp dụng")
  _OrderTimePreset _pendingPreset = _OrderTimePreset.allTime;
  DateTime? _pendingStartDate;
  DateTime? _pendingEndDate;
  OrderStatus? _pendingStatus;

  // Trạng thái đã bấm "Áp dụng" (dùng để lọc danh sách)
  String _appliedQuery = '';
  DateTime? _appliedStartDate;
  DateTime? _appliedEndDate;
  OrderStatus? _appliedStatus;

  int _currentPage = 1;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _selectTimePreset(_OrderTimePreset preset) {
    final now = DateTime.now();
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);
    setState(() {
      _pendingPreset = preset;
      switch (preset) {
        case _OrderTimePreset.allTime:
          _pendingStartDate = null;
          _pendingEndDate = null;
          break;
        case _OrderTimePreset.today:
          _pendingStartDate = DateTime(now.year, now.month, now.day);
          _pendingEndDate = todayEnd;
          break;
        case _OrderTimePreset.thisWeek:
          _pendingStartDate = DateTime(now.year, now.month, now.day)
              .subtract(const Duration(days: 7));
          _pendingEndDate = todayEnd;
          break;
        case _OrderTimePreset.last30Days:
          _pendingStartDate = DateTime(now.year, now.month, now.day)
              .subtract(const Duration(days: 30));
          _pendingEndDate = todayEnd;
          break;
        case _OrderTimePreset.custom:
          break;
      }
    });
  }

  Future<void> _pickCustomDateRange() async {
    final now = DateTime.now();
    final initialStart =
        _pendingStartDate ?? now.subtract(const Duration(days: 30));
    final initialEnd = _pendingEndDate ?? now;

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2023, 1, 1),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: DateTimeRange(
        start: initialStart.isAfter(initialEnd) ? initialEnd : initialStart,
        end: initialEnd,
      ),
      helpText: 'Chọn khoảng thời gian lọc đơn hàng',
      cancelText: 'Hủy',
      confirmText: 'Chọn',
    );

    if (picked != null) {
      setState(() {
        _pendingPreset = _OrderTimePreset.custom;
        _pendingStartDate = DateTime(
          picked.start.year,
          picked.start.month,
          picked.start.day,
        );
        _pendingEndDate = DateTime(
          picked.end.year,
          picked.end.month,
          picked.end.day,
          23,
          59,
          59,
        );
      });
    }
  }

  /// Nhấn nút "Áp dụng" để thực thi bộ lọc (Bước 5 trong Use Case)
  void _applyFilters() {
    setState(() {
      _appliedQuery = _searchController.text.trim();
      _appliedStatus = _pendingStatus;
      _appliedStartDate = _pendingStartDate;
      _appliedEndDate = _pendingEndDate;
      _currentPage = 1;
    });
  }

  /// Nút "Đặt lại" để quay về trạng thái mặc định ban đầu
  void _resetFilters() {
    setState(() {
      _searchController.clear();
      _pendingPreset = _OrderTimePreset.allTime;
      _pendingStartDate = null;
      _pendingEndDate = null;
      _pendingStatus = null;
      _appliedQuery = '';
      _appliedStartDate = null;
      _appliedEndDate = null;
      _appliedStatus = null;
      _currentPage = 1;
    });
  }

  /// Bấm View icon (👁️) mở Modal xem Chi tiết đơn hàng (Bước 7 & 8 Use Case)
  void _showOrderDetailDialog(
    BuildContext context,
    Order order,
    Map<String, String?> productImages,
    NumberFormat currencyFormat,
  ) {
    showDialog<void>(
      context: context,
      builder: (ctx) => _SellerOrderDetailDialog(
        order: order,
        productImages: productImages,
        currencyFormat: currencyFormat,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allOrdersAsync = ref.watch(sellerOrdersStreamProvider);
    final allProductsAsync = ref.watch(sellerProductsStreamProvider);

    final currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');
    final isMobile = MediaQuery.sizeOf(context).width < 600;
    final horizontalPad = isMobile ? 14.0 : 24.0;

    // Tạo bản đồ tra cứu thumbnail ảnh sản phẩm từ cache stream
    final productImages = <String, String?>{};
    if (allProductsAsync.hasValue) {
      for (final p in allProductsAsync.value!) {
        productImages[p.productId] = p.imageData;
      }
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: allOrdersAsync.when(
        loading: () => const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 12),
              Text(
                'Đang tải danh sách đơn hàng...',
                style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
              ),
            ],
          ),
        ),
        error: (err, _) => Center(
          child: Text(
            'Lỗi tải danh sách đơn: $err',
            style: const TextStyle(color: AppColors.err),
          ),
        ),
        data: (allOrders) {
          // 0. Tính Hạng thành viên (Loyalty Tier) cho từng khách hàng từ danh sách đơn
          final ordersByUser = <String, List<Order>>{};
          for (final o in allOrders) {
            ordersByUser.putIfAbsent(o.userId, () => <Order>[]).add(o);
          }
          final userTierMap = ordersByUser.map(
            (uid, list) => MapEntry(
              uid,
              CustomerLoyaltyProgress.fromOrders(list).currentTier,
            ),
          );

          // 1. Lọc đơn hàng theo các điều kiện đã bấm "Áp dụng"
          final q = _appliedQuery.toLowerCase();
          final normQ = normalizeSearch(_appliedQuery);

          final filteredOrders = allOrders.where((order) {
            // Lọc theo Tab trạng thái
            if (_appliedStatus != null && order.status != _appliedStatus) {
              return false;
            }

            // Lọc theo khoảng ngày
            if (_appliedStartDate != null || _appliedEndDate != null) {
              final created = order.createdAt;
              if (created == null) return false;
              if (_appliedStartDate != null &&
                  created.isBefore(_appliedStartDate!)) {
                return false;
              }
              if (_appliedEndDate != null &&
                  created.isAfter(_appliedEndDate!)) {
                return false;
              }
            }

            // Lọc theo từ khóa tìm kiếm (mã đơn, tên người nhận, SĐT)
            if (q.isNotEmpty) {
              final matchCode = order.shortCode.toLowerCase().contains(q) ||
                  order.id.toLowerCase().contains(q);
              final matchRecipient =
                  order.shipping.receiverName.toLowerCase().contains(q) ||
                      (normQ.isNotEmpty &&
                          normalizeSearch(order.shipping.receiverName)
                              .contains(normQ));
              final matchPhone =
                  order.shipping.phone.toLowerCase().contains(q);
              if (!matchCode && !matchRecipient && !matchPhone) {
                return false;
              }
            }

            return true;
          }).toList();

          // 2. Phân trang mặc định 20 bản ghi / trang
          final totalItems = filteredOrders.length;
          final totalPages =
              totalItems == 0 ? 1 : ((totalItems - 1) ~/ _pageSize) + 1;
          final safePage = _currentPage.clamp(1, totalPages);
          final startIndex = (safePage - 1) * _pageSize;
          final endIndex = (startIndex + _pageSize) > totalItems
              ? totalItems
              : (startIndex + _pageSize);
          final pagedOrders = totalItems == 0
              ? const <Order>[]
              : filteredOrders.sublist(startIndex, endIndex);

          return CustomScrollView(
            slivers: [
              // Top Header & Thống kê 4 thẻ
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPad,
                    isMobile ? 16 : 24,
                    horizontalPad,
                    16,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Quản lý Đơn hàng',
                        style: TextStyle(
                          fontSize: isMobile ? 20 : 24,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Duyệt đơn, trừ tồn kho tự động, xác nhận thanh toán và theo dõi vận chuyển.',
                        style:
                            TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
                      ),
                      const SizedBox(height: 16),

                      // Quick Stats Row
                      _buildStatsRow(allOrders),
                      const SizedBox(height: 16),

                      // Bảng Bộ lọc (Search box + Lọc thời gian + Tab trạng thái + Nút "Áp dụng")
                      _buildFilterCard(context, isMobile, allOrders),
                    ],
                  ),
                ),
              ),

              // Danh sách đơn hàng (MH1) hoặc Màn hình trống "Không có kết quả" (MH2)
              if (pagedOrders.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPad,
                      12,
                      horizontalPad,
                      40,
                    ),
                    child: _buildEmptyState(),
                  ),
                )
              else ...[
                SliverPadding(
                  padding:
                      EdgeInsets.fromLTRB(horizontalPad, 0, horizontalPad, 16),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final order = pagedOrders[index];
                        final tier =
                            userTierMap[order.userId] ?? CustomerTier.newbie;
                        return _SellerOrderCard(
                          order: order,
                          customerTier: tier,
                          currencyFormat: currencyFormat,
                          productImages: productImages,
                          onViewDetail: () => _showOrderDetailDialog(
                            context,
                            order,
                            productImages,
                            currencyFormat,
                          ),
                        );
                      },
                      childCount: pagedOrders.length,
                    ),
                  ),
                ),

                // Thanh phân trang 20 bản ghi / trang
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPad,
                      0,
                      horizontalPad,
                      32,
                    ),
                    child: _buildPaginationBar(
                      currentPage: safePage,
                      totalPages: totalPages,
                      totalItems: totalItems,
                      startIndex: startIndex,
                      endIndex: endIndex,
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  /// Khung bộ lọc gồm: Thời gian + Searchbox + Tab trạng thái + Nút "Áp dụng"
  Widget _buildFilterCard(
    BuildContext context,
    bool isMobile,
    List<Order> allOrders,
  ) {
    final dateFmt = DateFormat('dd/MM/yyyy');
    final dateRangeLabel = (_pendingStartDate != null && _pendingEndDate != null)
        ? '${dateFmt.format(_pendingStartDate!)} - ${dateFmt.format(_pendingEndDate!)}'
        : 'Toàn thời gian';

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Dòng 1: Lọc thời gian (Timepicker)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.calendar_month_rounded,
                      size: 18,
                      color: Color(0xFF475569),
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Thời gian:',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ],
                ),
                for (final preset in [
                  _OrderTimePreset.allTime,
                  _OrderTimePreset.today,
                  _OrderTimePreset.thisWeek,
                  _OrderTimePreset.last30Days,
                ])
                  ChoiceChip(
                    label: Text(preset.label),
                    selected: _pendingPreset == preset,
                    onSelected: (_) => _selectTimePreset(preset),
                    selectedColor: AppColors.brand600.withValues(alpha: 0.14),
                    labelStyle: TextStyle(
                      fontSize: 12.5,
                      fontWeight: _pendingPreset == preset
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: _pendingPreset == preset
                          ? AppColors.brand600
                          : const Color(0xFF475569),
                    ),
                  ),
                OutlinedButton.icon(
                  onPressed: _pickCustomDateRange,
                  icon: const Icon(Icons.date_range_rounded, size: 16),
                  label: Text(
                    dateRangeLabel,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _pendingPreset == _OrderTimePreset.custom
                        ? AppColors.brand600
                        : const Color(0xFF334155),
                    side: BorderSide(
                      color: _pendingPreset == _OrderTimePreset.custom
                          ? AppColors.brand600
                          : const Color(0xFFCBD5E1),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Dòng 2: Tab trạng thái đơn hàng
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _filterChip(
                    label: 'Tất cả (${allOrders.length})',
                    isSelected: _pendingStatus == null,
                    onTap: () => setState(() => _pendingStatus = null),
                  ),
                  const SizedBox(width: 8),
                  _filterChip(
                    label: 'Chờ duyệt',
                    badgeColor: const Color(0xFFF59E0B),
                    isSelected: _pendingStatus == OrderStatus.pending,
                    onTap: () =>
                        setState(() => _pendingStatus = OrderStatus.pending),
                  ),
                  const SizedBox(width: 8),
                  _filterChip(
                    label: 'Đã duyệt',
                    badgeColor: const Color(0xFF3B82F6),
                    isSelected: _pendingStatus == OrderStatus.confirmed,
                    onTap: () =>
                        setState(() => _pendingStatus = OrderStatus.confirmed),
                  ),
                  const SizedBox(width: 8),
                  _filterChip(
                    label: 'Đang đóng gói',
                    badgeColor: const Color(0xFF8B5CF6),
                    isSelected: _pendingStatus == OrderStatus.packing,
                    onTap: () =>
                        setState(() => _pendingStatus = OrderStatus.packing),
                  ),
                  const SizedBox(width: 8),
                  _filterChip(
                    label: 'Đang giao',
                    badgeColor: const Color(0xFF06B6D4),
                    isSelected: _pendingStatus == OrderStatus.shipped,
                    onTap: () =>
                        setState(() => _pendingStatus = OrderStatus.shipped),
                  ),
                  const SizedBox(width: 8),
                  _filterChip(
                    label: 'Giao thành công',
                    badgeColor: const Color(0xFF10B981),
                    isSelected: _pendingStatus == OrderStatus.delivered,
                    onTap: () =>
                        setState(() => _pendingStatus = OrderStatus.delivered),
                  ),
                  const SizedBox(width: 8),
                  _filterChip(
                    label: 'Đã huỷ',
                    badgeColor: const Color(0xFFEF4444),
                    isSelected: _pendingStatus == OrderStatus.canceled,
                    onTap: () =>
                        setState(() => _pendingStatus = OrderStatus.canceled),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Dòng 3: Searchbox nhập từ khóa + Nút "Áp dụng" & "Đặt lại"
            if (isMobile)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildSearchField(),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: _buildApplyButton()),
                      const SizedBox(width: 8),
                      _buildResetButton(),
                    ],
                  ),
                ],
              )
            else
              Row(
                children: [
                  Expanded(child: _buildSearchField()),
                  const SizedBox(width: 12),
                  _buildApplyButton(),
                  const SizedBox(width: 8),
                  _buildResetButton(),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onSubmitted: (_) => _applyFilters(),
      decoration: InputDecoration(
        hintText: 'Tìm theo mã đơn (#DHH...), tên khách hàng, số điện thoại...',
        hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13.5),
        prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF64748B)),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear_rounded, size: 18),
                onPressed: () {
                  _searchController.clear();
                  setState(() {});
                },
              )
            : null,
        isDense: true,
        filled: true,
        fillColor: const Color(0xFFF1F5F9),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A)),
      onChanged: (_) => setState(() {}),
    );
  }

  Widget _buildApplyButton() {
    return ElevatedButton.icon(
      onPressed: _applyFilters,
      icon: const Icon(Icons.filter_alt_rounded, size: 18),
      label: const Text(
        'Áp dụng',
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.brand600,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        elevation: 0,
      ),
    );
  }

  Widget _buildResetButton() {
    return OutlinedButton.icon(
      onPressed: _resetFilters,
      icon: const Icon(Icons.refresh_rounded, size: 18),
      label: const Text('Đặt lại'),
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF475569),
        side: const BorderSide(color: Color(0xFFCBD5E1)),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  /// MH2: Màn hình khi không có đơn hàng phù hợp ("Không có kết quả")
  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: Color(0xFFF1F5F9),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.inbox_rounded,
              size: 46,
              color: Color(0xFF94A3B8),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Không có kết quả',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Không tìm thấy đơn hàng nào thỏa mãn điều kiện lọc.',
            style: TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }

  /// Thanh phân trang mặc định 20 bản ghi / trang
  Widget _buildPaginationBar({
    required int currentPage,
    required int totalPages,
    required int totalItems,
    required int startIndex,
    required int endIndex,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            'Hiển thị ${startIndex + 1}–$endIndex trên tổng số $totalItems đơn hàng (20 bản ghi/trang)',
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF64748B),
              fontWeight: FontWeight.w500,
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton(
                onPressed: currentPage > 1
                    ? () => setState(() => _currentPage = currentPage - 1)
                    : null,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(40, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                child: const Text(
                  '<',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text(
                  'Trang $currentPage / $totalPages',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
              OutlinedButton(
                onPressed: currentPage < totalPages
                    ? () => setState(() => _currentPage = currentPage + 1)
                    : null,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(40, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                child: const Text(
                  '>',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow(List<Order> orders) {
    final pendingCount =
        orders.where((o) => o.status == OrderStatus.pending).length;
    final confirmedCount =
        orders.where((o) => o.status == OrderStatus.confirmed).length;
    final shippingCount = orders
        .where((o) =>
            o.status == OrderStatus.shipped || o.status == OrderStatus.packing)
        .length;
    final completedCount =
        orders.where((o) => o.status == OrderStatus.delivered).length;

    final card1 = _statItem(
      'Chờ duyệt',
      pendingCount.toString(),
      const Color(0xFFFEF3C7),
      const Color(0xFFD97706),
      Icons.hourglass_top_rounded,
    );
    final card2 = _statItem(
      'Đã duyệt',
      confirmedCount.toString(),
      const Color(0xFFDBEAFE),
      const Color(0xFF2563EB),
      Icons.check_circle_outline_rounded,
    );
    final card3 = _statItem(
      'Đang giao',
      shippingCount.toString(),
      const Color(0xFFE0E7FF),
      const Color(0xFF4F46E5),
      Icons.local_shipping_outlined,
    );
    final card4 = _statItem(
      'Thành công',
      completedCount.toString(),
      const Color(0xFFD1FAE5),
      const Color(0xFF059669),
      Icons.task_alt_rounded,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 640) {
          return Column(
            children: [
              Row(
                children: [
                  Expanded(child: card1),
                  const SizedBox(width: 10),
                  Expanded(child: card2),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: card3),
                  const SizedBox(width: 10),
                  Expanded(child: card4),
                ],
              ),
            ],
          );
        }

        return Row(
          children: [
            Expanded(child: card1),
            const SizedBox(width: 12),
            Expanded(child: card2),
            const SizedBox(width: 12),
            Expanded(child: card3),
            const SizedBox(width: 12),
            Expanded(child: card4),
          ],
        );
      },
    );
  }

  Widget _statItem(
    String title,
    String count,
    Color bg,
    Color text,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: text, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  count,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: text,
                  ),
                ),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: text.withValues(alpha: 0.88),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    Color? badgeColor,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color:
              isSelected ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (badgeColor != null) ...[
              Container(
                width: 8,
                height: 8,
                decoration:
                    BoxDecoration(color: badgeColor, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? Colors.white : const Color(0xFF475569),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Thẻ hiển thị Đơn hàng (Card) kèm View icon (👁️) và Thumbnails
class _SellerOrderCard extends ConsumerStatefulWidget {
  const _SellerOrderCard({
    required this.order,
    required this.customerTier,
    required this.currencyFormat,
    required this.productImages,
    required this.onViewDetail,
  });

  final Order order;
  final CustomerTier customerTier;
  final NumberFormat currencyFormat;
  final Map<String, String?> productImages;
  final VoidCallback onViewDetail;

  @override
  ConsumerState<_SellerOrderCard> createState() => _SellerOrderCardState();
}

class _SellerOrderCardState extends ConsumerState<_SellerOrderCard> {
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final staffUid = ref.watch(firebaseAuthProvider).currentUser?.uid ?? '';
    final sellerRepo = ref.watch(sellerRepositoryProvider);

    final statusColor = _statusColor(order.status);
    final isVietQrUnpaid = order.paymentMethod == PaymentMethod.bankTransfer &&
        order.paymentStatus != PaymentStatus.paid;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Order Code & Status Header + View icon (👁️)
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Đơn: ${order.shortCode}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ),
                    Text(
                      order.createdAt != null
                          ? DateFormat('dd/MM/yyyy HH:mm:ss')
                              .format(order.createdAt!)
                          : '---',
                      style: const TextStyle(
                          color: Color(0xFF64748B), fontSize: 12.5),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                            color: statusColor.withValues(alpha: 0.3)),
                      ),
                      child: Text(
                        order.status.label,
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // View icon (👁️) mở Modal Chi tiết đơn hàng (Mục 5.10)
                    IconButton(
                      icon: const Icon(
                        Icons.visibility_outlined,
                        size: 20,
                        color: AppColors.brand600,
                      ),
                      tooltip: 'Xem chi tiết đơn hàng',
                      style: IconButton.styleFrom(
                        backgroundColor: const Color(0xFFEFF6FF),
                        padding: const EdgeInsets.all(6),
                        minimumSize: const Size(34, 34),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: widget.onViewDetail,
                    ),
                  ],
                ),
              ],
            ),
            const Divider(height: 22, color: Color(0xFFF1F5F9)),

            // Recipient & Shipping Information + Payment Info
            LayoutBuilder(
              builder: (context, constraints) {
                final isCompactCard = constraints.maxWidth < 500;

                final recipientSection = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.person_outline,
                            size: 16,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 2,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                order.shipping.receiverName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              Text(
                                '(${order.shipping.phone})',
                                style: const TextStyle(
                                    color: Color(0xFF64748B), fontSize: 13),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: widget.customerTier.bgColor,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: widget.customerTier.borderColor,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      widget.customerTier.badgeIcon,
                                      size: 12,
                                      color: widget.customerTier.color,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      (widget.customerTier ==
                                                  CustomerTier.vip ||
                                              widget.customerTier ==
                                                  CustomerTier.gold)
                                          ? '${widget.customerTier.label} • Ưu tiên'
                                          : widget.customerTier.label,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: widget.customerTier.color,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.location_on_outlined,
                            size: 16,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            [
                              order.shipping.addressLine.trim(),
                              order.shipping.district.trim(),
                              order.shipping.city.trim(),
                            ].where((s) => s.isNotEmpty).join(', '),
                            style: const TextStyle(
                                fontSize: 13, color: Color(0xFF475569)),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    if (order.shipping.note.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 2),
                            child: Icon(
                              Icons.note_alt_outlined,
                              size: 16,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Ghi chú: ${order.shipping.note}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontStyle: FontStyle.italic,
                                color: Color(0xFF475569),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (order.invoiceInfo?.required == true) ...[
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          const Icon(
                            Icons.receipt_long_outlined,
                            size: 15,
                            color: AppColors.brand600,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Xuất VAT: ${order.invoiceInfo!.companyName} (MST: ${order.invoiceInfo!.taxCode})',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.brand600,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                );

                final paymentBadge = Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: order.paymentStatus == PaymentStatus.paid
                        ? const Color(0xFFD1FAE5)
                        : const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    order.paymentStatus == PaymentStatus.paid
                        ? 'Đã thanh toán'
                        : 'Chưa thanh toán',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: order.paymentStatus == PaymentStatus.paid
                          ? const Color(0xFF059669)
                          : const Color(0xFFD97706),
                    ),
                  ),
                );

                final paymentMethodText = Text(
                  order.paymentMethod == PaymentMethod.bankTransfer
                      ? 'Chuyển khoản VietQR'
                      : 'Thanh toán COD',
                  style:
                      const TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                );

                final totalText = Text(
                  widget.currencyFormat.format(order.total),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.brand600,
                  ),
                );

                if (isCompactCard) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      recipientSection,
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  paymentMethodText,
                                  paymentBadge,
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            totalText,
                          ],
                        ),
                      ),
                    ],
                  );
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: recipientSection,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          totalText,
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            alignment: WrapAlignment.end,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              paymentMethodText,
                              paymentBadge,
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 16),

            // Order Items Subcollection Preview kèm Thumbnail ảnh sản phẩm
            _OrderItemsPreview(
              orderId: order.id,
              currencyFormat: widget.currencyFormat,
              productImages: widget.productImages,
            ),

            const SizedBox(height: 16),

            // Action Buttons
            if (_isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(8.0),
                  child: CircularProgressIndicator(),
                ),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.end,
                children: [
                  // Nút xác nhận nhận tiền VietQR nếu khách đã chuyển tiền
                  if (isVietQrUnpaid && order.status != OrderStatus.canceled)
                    ElevatedButton.icon(
                      icon: const Icon(Icons.price_check_rounded, size: 16),
                      label: const Text('Xác nhận đã nhận tiền'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF059669),
                        foregroundColor: Colors.white,
                        textStyle: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.bold),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () =>
                          _confirmPayment(context, sellerRepo, staffUid),
                    ),

                  // Nút Duyệt đơn (chuyển sang confirmed + tự trừ kho)
                  if (order.status == OrderStatus.pending)
                    ElevatedButton.icon(
                      icon: const Icon(Icons.check_rounded, size: 16),
                      label: const Text('Duyệt đơn & Trừ kho'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.brand600,
                        foregroundColor: Colors.white,
                        textStyle: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.bold),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () =>
                          _confirmOrder(context, sellerRepo, staffUid),
                    ),

                  // Nút Chuyển sang Đang đóng gói
                  if (order.status == OrderStatus.confirmed)
                    ElevatedButton.icon(
                      icon: const Icon(Icons.inventory_2_outlined, size: 16),
                      label: const Text('Đóng gói xong'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF8B5CF6),
                        foregroundColor: Colors.white,
                        textStyle: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.bold),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () => _updateStatus(
                        context,
                        sellerRepo,
                        staffUid,
                        OrderStatus.packing,
                        'Đã chuyển sang trạng thái Đang đóng gói',
                      ),
                    ),

                  // Nút Chuyển sang Đang giao
                  if (order.status == OrderStatus.packing)
                    ElevatedButton.icon(
                      icon: const Icon(Icons.local_shipping_outlined, size: 16),
                      label: const Text('Giao cho đơn vị vận chuyển'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0284C7),
                        foregroundColor: Colors.white,
                        textStyle: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.bold),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () => _updateStatus(
                        context,
                        sellerRepo,
                        staffUid,
                        OrderStatus.shipped,
                        'Đã bàn giao cho đơn vị vận chuyển',
                      ),
                    ),

                  // Nút Xác nhận giao thành công
                  if (order.status == OrderStatus.shipped)
                    ElevatedButton.icon(
                      icon: const Icon(Icons.done_all_rounded, size: 16),
                      label: const Text('Giao hàng thành công'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF10B981),
                        foregroundColor: Colors.white,
                        textStyle: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.bold),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () => _updateStatus(
                        context,
                        sellerRepo,
                        staffUid,
                        OrderStatus.delivered,
                        'Đơn hàng giao thành công',
                      ),
                    ),

                  // Nút Huỷ đơn hàng
                  if (order.status != OrderStatus.delivered &&
                      order.status != OrderStatus.completed &&
                      order.status != OrderStatus.canceled)
                    OutlinedButton.icon(
                      icon: const Icon(Icons.cancel_outlined, size: 16),
                      label: const Text('Huỷ đơn'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFEF4444),
                        side: const BorderSide(color: Color(0xFFFCA5A5)),
                        textStyle: const TextStyle(fontSize: 13),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () =>
                          _showCancelDialog(context, sellerRepo, staffUid),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Color _statusColor(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return const Color(0xFFD97706);
      case OrderStatus.confirmed:
        return const Color(0xFF2563EB);
      case OrderStatus.packing:
        return const Color(0xFF8B5CF6);
      case OrderStatus.shipped:
        return const Color(0xFF0284C7);
      case OrderStatus.delivered:
      case OrderStatus.completed:
        return const Color(0xFF059669);
      case OrderStatus.canceled:
        return const Color(0xFFDC2626);
    }
  }

  Future<void> _confirmOrder(
    BuildContext context,
    dynamic sellerRepo,
    String staffUid,
  ) async {
    setState(() => _isLoading = true);
    try {
      await sellerRepo.confirmOrder(order: widget.order, staffUid: staffUid);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đã duyệt đơn hàng và trừ kho thành công!'),
            backgroundColor: Color(0xFF059669),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi khi duyệt đơn: $e'),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _confirmPayment(
    BuildContext context,
    dynamic sellerRepo,
    String staffUid,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xác nhận tiền chuyển khoản'),
        content: Text(
          'Bạn đã kiểm tra tài khoản và xác nhận nhận đủ ${widget.currencyFormat.format(widget.order.total)} cho đơn ${widget.order.shortCode}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Huỷ'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF059669),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isLoading = true);
    try {
      await sellerRepo.confirmBankTransferPayment(
          order: widget.order, staffUid: staffUid);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đã ghi nhận thanh toán thành công!'),
            backgroundColor: Color(0xFF059669),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi xác nhận thanh toán: $e'),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _updateStatus(
    BuildContext context,
    dynamic sellerRepo,
    String staffUid,
    OrderStatus nextStatus,
    String successMsg,
  ) async {
    setState(() => _isLoading = true);
    try {
      await sellerRepo.updateOrderStatus(
        order: widget.order,
        nextStatus: nextStatus,
        staffUid: staffUid,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(successMsg),
              backgroundColor: const Color(0xFF059669)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Lỗi cập nhật đơn: $e'),
              backgroundColor: const Color(0xFFEF4444)),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showCancelDialog(
    BuildContext context,
    dynamic sellerRepo,
    String staffUid,
  ) async {
    final reasonController = TextEditingController();
    final shouldCancel = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Huỷ đơn hàng'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Xác nhận huỷ đơn ${widget.order.shortCode}? Nếu đơn đã duyệt, hàng sẽ được hoàn lại kho.',
              style: const TextStyle(fontSize: 13, color: Color(0xFF475569)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                labelText: 'Lý do huỷ đơn *',
                hintText: 'VD: Khách đổi ý, hết hàng đột xuất...',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Đóng'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              if (reasonController.text.trim().isEmpty) return;
              Navigator.pop(ctx, true);
            },
            child: const Text('Xác nhận huỷ'),
          ),
        ],
      ),
    );

    if (shouldCancel == true && reasonController.text.trim().isNotEmpty) {
      setState(() => _isLoading = true);
      try {
        await sellerRepo.cancelOrderByStaff(
          order: widget.order,
          reason: reasonController.text.trim(),
          staffUid: staffUid,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Đã huỷ đơn hàng thành công!'),
              backgroundColor: Color(0xFFEF4444),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Lỗi khi huỷ đơn: $e'),
              backgroundColor: const Color(0xFFEF4444),
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }
}

/// Danh sách sản phẩm trong đơn kèm Thumbnail ảnh sản phẩm (Mục 5.2 & 5.3)
class _OrderItemsPreview extends StatelessWidget {
  const _OrderItemsPreview({
    required this.orderId,
    required this.currencyFormat,
    required this.productImages,
  });

  final String orderId;
  final NumberFormat currencyFormat;
  final Map<String, String?> productImages;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .doc(orderId)
          .collection('items')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          );
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const SizedBox.shrink();
        }

        final items = snapshot.data!.docs
            .map((d) => OrderItem.fromFirestore(d.id, d.data()))
            .toList();

        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFF1F5F9)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Sản phẩm trong đơn:',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 8),
              ...items.map(
                (item) {
                  // Thumbnail ảnh sản phẩm
                  final rawImage = productImages[item.productId];
                  final imageBytes = Base64ImageCache.decode(rawImage);

                  Widget thumbnail;
                  if (imageBytes != null && imageBytes.isNotEmpty) {
                    thumbnail = ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Image.memory(
                        imageBytes,
                        width: 38,
                        height: 38,
                        fit: BoxFit.cover,
                        filterQuality: FilterQuality.medium,
                      ),
                    );
                  } else {
                    thumbnail = Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(
                        Icons.inventory_2_outlined,
                        size: 20,
                        color: Color(0xFF94A3B8),
                      ),
                    );
                  }

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        thumbnail,
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.productName,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1E293B),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Đơn giá: ${currencyFormat.format(item.unitPrice)}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          'x${item.quantity}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Text(
                          currencyFormat.format(item.unitPrice * item.quantity),
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF334155),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Modal xem Chi tiết Đơn hàng đầy đủ khi bấm View icon (👁️)
class _SellerOrderDetailDialog extends StatelessWidget {
  const _SellerOrderDetailDialog({
    required this.order,
    required this.productImages,
    required this.currencyFormat,
  });

  final Order order;
  final Map<String, String?> productImages;
  final NumberFormat currencyFormat;

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('dd/MM/yyyy HH:mm:ss');
    final addressParts = [
      order.shipping.addressLine.trim(),
      order.shipping.district.trim(),
      order.shipping.city.trim(),
    ].where((s) => s.isNotEmpty).join(', ');

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 720),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.receipt_long_rounded,
                      color: AppColors.brand600,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Chi tiết đơn hàng #${order.shortCode}',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        if (order.createdAt != null)
                          Text(
                            'Thời gian tạo: ${dateFmt.format(order.createdAt!)}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const Divider(height: 20),

              // Nội dung chi tiết cuộn
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Khách hàng & Giao hàng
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
                            _infoRow('Người nhận:', order.shipping.receiverName),
                            const SizedBox(height: 6),
                            _infoRow('Số điện thoại:', order.shipping.phone),
                            const SizedBox(height: 6),
                            _infoRow('Địa chỉ nhận hàng:', addressParts),
                            if (order.shipping.note.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              _infoRow(
                                'Ghi chú của khách:',
                                order.shipping.note,
                                isItalic: true,
                              ),
                            ],
                            if (order.invoiceInfo?.required == true) ...[
                              const SizedBox(height: 10),
                              const Divider(height: 16),
                              Row(
                                children: const [
                                  Icon(
                                    Icons.receipt_long_outlined,
                                    size: 16,
                                    color: AppColors.brand600,
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    'Thông tin hoá đơn GTGT (VAT):',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: AppColors.brand600,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              _infoRow('Tên công ty:', order.invoiceInfo!.companyName),
                              const SizedBox(height: 6),
                              _infoRow('Mã số thuế:', order.invoiceInfo!.taxCode, isBold: true),
                              const SizedBox(height: 6),
                              _infoRow('Địa chỉ công ty:', order.invoiceInfo!.companyAddress),
                              const SizedBox(height: 6),
                              _infoRow('Email nhận HĐ:', order.invoiceInfo!.email),
                              const SizedBox(height: 6),
                              _infoRow(
                                'Tình trạng VAT:',
                                order.invoiceInfo!.issued
                                    ? 'Đã xuất hoá đơn${order.invoiceInfo!.invoiceNumber.isNotEmpty ? ' (Số: ${order.invoiceInfo!.invoiceNumber})' : ''}'
                                    : 'Chờ kế toán / Admin xuất hoá đơn',
                                isBold: true,
                                valueColor: order.invoiceInfo!.issued
                                    ? const Color(0xFF15803D)
                                    : const Color(0xFFD97706),
                              ),
                            ],
                            const SizedBox(height: 6),
                            _infoRow(
                              'Trạng thái đơn:',
                              order.status.label,
                              isBold: true,
                            ),
                            const SizedBox(height: 6),
                            _infoRow(
                              'Phương thức thanh toán:',
                              order.paymentMethod.label,
                            ),
                            const SizedBox(height: 6),
                            _infoRow(
                              'Tình trạng thanh toán:',
                              order.paymentStatus.label,
                              valueColor:
                                  order.paymentStatus == PaymentStatus.paid
                                      ? const Color(0xFF059669)
                                      : const Color(0xFFD97706),
                              isBold: true,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // 2. Danh sách sản phẩm trong đơn kèm Thumbnail ảnh
                      const Text(
                        'Danh sách sản phẩm',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 8),
                      FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        future: FirebaseFirestore.instance
                            .collection('orders')
                            .doc(order.id)
                            .collection('items')
                            .get(),
                        builder: (context, snap) {
                          if (snap.connectionState == ConnectionState.waiting) {
                            return const Padding(
                              padding: EdgeInsets.all(16),
                              child: Center(
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              ),
                            );
                          }
                          final docs = snap.data?.docs ?? [];
                          if (docs.isEmpty) {
                            return Text(
                              '${order.firstItemName} (${order.itemCount} sản phẩm)',
                              style: const TextStyle(fontSize: 13),
                            );
                          }
                          final items = docs
                              .map((d) =>
                                  OrderItem.fromFirestore(d.id, d.data()))
                              .toList();

                          return Container(
                            decoration: BoxDecoration(
                              border: Border.all(
                                  color: const Color(0xFFE2E8F0)),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                              children: [
                                for (int i = 0; i < items.length; i++) ...[
                                  if (i > 0)
                                    const Divider(
                                      height: 1,
                                      color: Color(0xFFF1F5F9),
                                    ),
                                  () {
                                    final item = items[i];
                                    final rawImg =
                                        productImages[item.productId];
                                    final imgBytes =
                                        Base64ImageCache.decode(rawImg);

                                    Widget thumb;
                                    if (imgBytes != null &&
                                        imgBytes.isNotEmpty) {
                                      thumb = ClipRRect(
                                        borderRadius:
                                            BorderRadius.circular(6),
                                        child: Image.memory(
                                          imgBytes,
                                          width: 44,
                                          height: 44,
                                          fit: BoxFit.cover,
                                        ),
                                      );
                                    } else {
                                      thumb = Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF1F5F9),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: const Icon(
                                          Icons.inventory_2_outlined,
                                          size: 22,
                                          color: Color(0xFF94A3B8),
                                        ),
                                      );
                                    }

                                    return Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Row(
                                        children: [
                                          thumb,
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  item.productName,
                                                  style: const TextStyle(
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w600,
                                                    color: Color(0xFF0F172A),
                                                  ),
                                                ),
                                                const SizedBox(height: 3),
                                                Text(
                                                  'Đơn giá: ${currencyFormat.format(item.unitPrice)}',
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    color: Color(0xFF64748B),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Text(
                                            'x${item.quantity}',
                                            style: const TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF0F172A),
                                            ),
                                          ),
                                          const SizedBox(width: 16),
                                          Text(
                                            currencyFormat
                                                .format(item.lineTotal),
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF0F172A),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }(),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 16),

                      // 3. Tổng kết giá trị đơn hàng
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Column(
                          children: [
                            _summaryRow(
                              'Tạm tính (Tiền hàng):',
                              currencyFormat.format(order.subtotal),
                            ),
                            const SizedBox(height: 6),
                            _summaryRow(
                              'Phí vận chuyển nội địa:',
                              order.deliveryFee > 0
                                  ? '+ ${currencyFormat.format(order.deliveryFee)}'
                                  : 'Miễn phí',
                            ),
                            const Divider(height: 18),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Tổng tiền thanh toán:',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                                Text(
                                  currencyFormat.format(order.total),
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.brand600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // 4. Lịch sử tiến trình đơn hàng (Timeline)
                      const Text(
                        'Lịch sử cập nhật đơn hàng',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 8),
                      FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        future: FirebaseFirestore.instance
                            .collection('orders')
                            .doc(order.id)
                            .collection('history')
                            .orderBy('created_at', descending: true)
                            .get(),
                        builder: (context, snap) {
                          if (snap.connectionState == ConnectionState.waiting) {
                            return const Center(
                              child: Padding(
                                padding: EdgeInsets.all(8.0),
                                child: SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              ),
                            );
                          }
                          final docs = snap.data?.docs ?? [];
                          if (docs.isEmpty) {
                            return const Text(
                              'Chưa có lịch sử thay đổi trạng thái',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF94A3B8),
                                fontStyle: FontStyle.italic,
                              ),
                            );
                          }

                          return Column(
                            children: docs.map((d) {
                              final data = d.data();
                              final fromStatus =
                                  data['from_status'] as String? ?? '';
                              final toStatus =
                                  data['to_status'] as String? ?? '';
                              final createdAt =
                                  (data['created_at'] as Timestamp?)?.toDate();

                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      size: 14,
                                      color: Color(0xFF10B981),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Chuyển trạng thái: "$fromStatus" ➔ "$toStatus"',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w500,
                                          color: Color(0xFF334155),
                                        ),
                                      ),
                                    ),
                                    if (createdAt != null)
                                      Text(
                                        dateFmt.format(createdAt),
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: Color(0xFF94A3B8),
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            }).toList(),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Footer button
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F172A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text('Đóng'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(
    String label,
    String value, {
    bool isItalic = false,
    bool isBold = false,
    Color? valueColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 170,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              color: Color(0xFF64748B),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
              fontStyle: isItalic ? FontStyle.italic : FontStyle.normal,
              color: valueColor ?? const Color(0xFF0F172A),
            ),
          ),
        ),
      ],
    );
  }

  Widget _summaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
        ),
      ],
    );
  }
}
