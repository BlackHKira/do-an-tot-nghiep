// lib/features/seller/seller_revenue_screen.dart
// Màn hình Quản lý Doanh thu theo Đơn hàng (Seller & Admin Revenue Management).
// Đáp ứng đầy đủ 12 mục đặc tả UI (MH1: Danh sách doanh thu theo đơn hàng & MH2: Màn không có kết quả):
// 1. Thống kê doanh thu (Tổng doanh thu, Chưa thanh toán, Đã thanh toán) kèm icon (?) Tooltip giải thích
// 2. Tab Trạng thái thanh toán (Tất cả / Chưa thanh toán / Đã thanh toán) + Công thức doanh thu nội địa
// 3. Lọc thời gian (Mặc định 30 ngày gần nhất; lọc nhanh Hôm nay, Tuần này, Tháng này, Toàn thời gian, Tùy chọn ngày)
// 4. Search box nhập mã đơn hàng ("Nhập mã đơn hàng để tìm kiếm") + Nút "Áp dụng" & "Đặt lại"
// 5. Nút "Xuất Excel" tải xuống báo cáo Doanhthu_dd_mm_yyyy_dd_mm_yyyy.csv (UTF-8 BOM mở trực tiếp bằng Excel)
// 6-10. Bảng danh sách doanh thu theo đơn hàng (Avatar + Tên người mua + Mã đơn, Tag trạng thái, Phương thức TT, Số tiền doanh thu, Ngày TT / Ngày dự kiến TT = Ngày đặt + 30 ngày)
// 11. View icon (👁️) mở Modal Chi tiết doanh thu & đơn hàng
// 12. Phân trang 20 bản ghi / trang (< và >) + Màn hình trống "Không có kết quả" (MH2)

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/file_download.dart';
import '../../core/firebase_providers.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/order.dart';
import 'seller_providers.dart';

enum _RevenueTab {
  all('Tất cả'),
  unpaid('Chưa thanh toán'),
  paid('Đã thanh toán');

  const _RevenueTab(this.label);
  final String label;
}

enum _QuickTimePreset {
  today('Hôm nay'),
  thisWeek('Tuần này'),
  last30Days('Tháng này (30 ngày)'),
  allTime('Toàn thời gian'),
  custom('Tùy chọn ngày');

  const _QuickTimePreset(this.label);
  final String label;
}

class SellerRevenueScreen extends ConsumerStatefulWidget {
  const SellerRevenueScreen({super.key});

  @override
  ConsumerState<SellerRevenueScreen> createState() =>
      _SellerRevenueScreenState();
}

class _SellerRevenueScreenState extends ConsumerState<SellerRevenueScreen> {
  static const int _pageSize = 20;

  // Trạng thái đang chỉnh trên thanh bộ lọc (chờ bấm "Áp dụng")
  final TextEditingController _searchController = TextEditingController();
  _QuickTimePreset _pendingPreset = _QuickTimePreset.last30Days;
  DateTime? _pendingStartDate;
  DateTime? _pendingEndDate;

  // Trạng thái đã bấm "Áp dụng" (đang dùng để lọc dữ liệu)
  String _appliedQuery = '';
  _QuickTimePreset _appliedPreset = _QuickTimePreset.last30Days;
  DateTime? _appliedStartDate;
  DateTime? _appliedEndDate;

  // Tab trạng thái thanh toán & Phân trang
  _RevenueTab _activeTab = _RevenueTab.all;
  int _currentPage = 1;

  @override
  void initState() {
    super.initState();
    // Mặc định mới vào trang là 30 ngày gần nhất tính đến ngày hiện tại (Mục 3)
    final now = DateTime.now();
    final end = DateTime(now.year, now.month, now.day, 23, 59, 59);
    final start = DateTime(now.year, now.month, now.day)
        .subtract(const Duration(days: 30));
    _pendingStartDate = start;
    _pendingEndDate = end;
    _appliedStartDate = start;
    _appliedEndDate = end;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _selectTimePreset(_QuickTimePreset preset) {
    final now = DateTime.now();
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);
    setState(() {
      _pendingPreset = preset;
      switch (preset) {
        case _QuickTimePreset.today:
          _pendingStartDate = DateTime(now.year, now.month, now.day);
          _pendingEndDate = todayEnd;
          break;
        case _QuickTimePreset.thisWeek:
          _pendingStartDate = DateTime(now.year, now.month, now.day)
              .subtract(const Duration(days: 7));
          _pendingEndDate = todayEnd;
          break;
        case _QuickTimePreset.last30Days:
          _pendingStartDate = DateTime(now.year, now.month, now.day)
              .subtract(const Duration(days: 30));
          _pendingEndDate = todayEnd;
          break;
        case _QuickTimePreset.allTime:
          _pendingStartDate = null;
          _pendingEndDate = null;
          break;
        case _QuickTimePreset.custom:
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
      helpText: 'Chọn khoảng thời gian thống kê doanh thu',
      cancelText: 'Hủy',
      confirmText: 'Chọn',
    );

    if (picked != null) {
      setState(() {
        _pendingPreset = _QuickTimePreset.custom;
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

  /// Bước 5 trong Luồng sự kiện UC: Người dùng chọn các điều kiện lọc và nhấn nút "Áp dụng"
  void _applyFilters() {
    setState(() {
      _appliedQuery = _searchController.text.trim();
      _appliedPreset = _pendingPreset;
      _appliedStartDate = _pendingStartDate;
      _appliedEndDate = _pendingEndDate;
      _currentPage = 1;
    });
  }

  void _resetFilters() {
    final now = DateTime.now();
    final end = DateTime(now.year, now.month, now.day, 23, 59, 59);
    final start = DateTime(now.year, now.month, now.day)
        .subtract(const Duration(days: 30));
    setState(() {
      _searchController.clear();
      _pendingPreset = _QuickTimePreset.last30Days;
      _pendingStartDate = start;
      _pendingEndDate = end;
      _appliedQuery = '';
      _appliedPreset = _QuickTimePreset.last30Days;
      _appliedStartDate = start;
      _appliedEndDate = end;
      _activeTab = _RevenueTab.all;
      _currentPage = 1;
    });
  }

  /// Đơn hàng có được tính vào danh sách doanh thu không (Loại trừ đơn Đã hủy hoặc Hoàn tiền)
  static bool _isValidRevenueOrder(Order order) {
    if (order.status == OrderStatus.canceled) return false;
    if (order.paymentStatus == PaymentStatus.refunded) return false;
    return true;
  }

  /// Kiểm tra đơn hàng thuộc nhóm "Đã thanh toán" (Đã nhận hàng / Đã giao / Đã thu tiền)
  static bool _isPaidOrder(Order order) {
    return order.status == OrderStatus.delivered ||
        order.status == OrderStatus.completed ||
        order.paymentStatus == PaymentStatus.paid;
  }

  /// Công thức doanh thu đơn hàng nội địa (Mục 2 & Mục 9):
  /// Doanh thu thực nhận của Shop = Tổng giá trị đơn hàng (total) - Phí vận chuyển nội địa (deliveryFee)
  static num _orderNetRevenue(Order order) {
    final net = order.total - order.deliveryFee;
    return net >= 0 ? net : order.subtotal;
  }

  /// Ngày thanh toán (Tab Đã thanh toán) hoặc Ngày dự kiến thanh toán = Ngày đặt + 30 ngày (Tab Chưa thanh toán) (Mục 10)
  static DateTime? _paymentOrExpectedDate(Order order) {
    final created = order.createdAt;
    if (created == null) return null;
    if (_isPaidOrder(order)) {
      return created;
    }
    return created.add(const Duration(days: 30));
  }

  /// Mục 5: Xuất báo cáo doanh thu ra file Excel (.csv UTF-8 BOM)
  Future<void> _exportExcel(List<Order> orders) async {
    if (orders.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Không có dữ liệu đơn hàng để xuất báo cáo.'),
          backgroundColor: Color(0xFFD97706),
        ),
      );
      return;
    }

    final dateFmt = DateFormat('dd/MM/yyyy');
    final fileDateFmt = DateFormat('dd_MM_yyyy');
    final now = DateTime.now();
    final startStr = _appliedStartDate != null
        ? fileDateFmt.format(_appliedStartDate!)
        : fileDateFmt.format(now.subtract(const Duration(days: 30)));
    final endStr = _appliedEndDate != null
        ? fileDateFmt.format(_appliedEndDate!)
        : fileDateFmt.format(now);
    final fileName = 'Doanhthu_${startStr}_$endStr.csv';

    final buffer = StringBuffer();
    // Header 5 cột chuẩn theo Mục 5 đặc tả (+ Khách hàng để dễ đối soát)
    buffer.writeln(
      'Đơn hàng,Khách hàng,Trạng thái,Phương thức thanh toán,Số tiền thanh toán,Ngày thanh toán',
    );

    for (final order in orders) {
      final isPaid = _isPaidOrder(order);
      final statusLabel = isPaid ? 'Đã thanh toán' : 'Chưa thanh toán';
      final methodLabel =
          order.paymentMethod.label.replaceAll(',', ' ');
      final netRevenue = _orderNetRevenue(order).round();
      final payDate = _paymentOrExpectedDate(order);
      final payDateStr = payDate != null ? dateFmt.format(payDate) : '--';
      final buyerName = order.shipping.receiverName.replaceAll(',', ' ');

      buffer.writeln(
        '${order.shortCode},"$buyerName",$statusLabel,"$methodLabel",$netRevenue,$payDateStr',
      );
    }

    final csvContent = buffer.toString();
    final downloaded = triggerBrowserDownload(
      fileName: fileName,
      content: csvContent,
    );

    if (!downloaded) {
      await Clipboard.setData(ClipboardData(text: csvContent));
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF059669),
        content: Text(
          downloaded
              ? 'Đã tải xuống báo cáo Excel: $fileName (${orders.length} đơn hàng)'
              : 'Đã sao chép dữ liệu báo cáo $fileName (${orders.length} đơn hàng) vào bộ nhớ tạm!',
        ),
      ),
    );
  }

  /// Bước 7 & 8 trong Use Case (Mục 11): Nhấn View icon (👁️) -> Hiển thị màn chi tiết doanh thu & đơn hàng
  void _showOrderRevenueDetailDialog(Order order) {
    showDialog<void>(
      context: context,
      builder: (ctx) => _OrderRevenueDetailDialog(order: order),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allOrdersAsync = ref.watch(sellerOrdersStreamProvider);
    final isMobile = MediaQuery.sizeOf(context).width < 680;
    final pad = isMobile ? 14.0 : 24.0;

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
                'Đang tải dữ liệu doanh thu đơn hàng...',
                style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
              ),
            ],
          ),
        ),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Lỗi tải dữ liệu doanh thu: $err',
              style: const TextStyle(color: AppColors.err),
            ),
          ),
        ),
        data: (allOrders) {
          // 1. Lọc các đơn hợp lệ (không tính đơn đã hủy / hoàn tiền) + theo điều kiện đã bấm "Áp dụng"
          final q = _appliedQuery.toLowerCase();
          final normQ = normalizeSearch(_appliedQuery);

          final baseFiltered = allOrders.where((order) {
            if (!_isValidRevenueOrder(order)) return false;

            // Lọc theo thời gian đã áp dụng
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

            // Lọc theo mã đơn hàng / tên khách hàng
            if (q.isNotEmpty) {
              final matchCode = order.shortCode.toLowerCase().contains(q) ||
                  order.id.toLowerCase().contains(q);
              final matchBuyer =
                  order.shipping.receiverName.toLowerCase().contains(q) ||
                      (normQ.isNotEmpty &&
                          normalizeSearch(order.shipping.receiverName)
                              .contains(normQ));
              if (!matchCode && !matchBuyer) return false;
            }

            return true;
          }).toList();

          // 2. Tính 3 chỉ số Thống kê doanh thu (Mục 1):
          // Tổng doanh thu = Chưa thanh toán + Đã thanh toán
          num unpaidRevenue = 0;
          num paidRevenue = 0;
          int unpaidCount = 0;
          int paidCount = 0;

          for (final order in baseFiltered) {
            final net = _orderNetRevenue(order);
            if (_isPaidOrder(order)) {
              paidRevenue += net;
              paidCount++;
            } else {
              unpaidRevenue += net;
              unpaidCount++;
            }
          }
          final totalRevenue = unpaidRevenue + paidRevenue;

          // 3. Lọc theo Tab Trạng thái thanh toán (Mục 2)
          final tabFiltered = baseFiltered.where((order) {
            switch (_activeTab) {
              case _RevenueTab.all:
                return true;
              case _RevenueTab.unpaid:
                return !_isPaidOrder(order);
              case _RevenueTab.paid:
                return _isPaidOrder(order);
            }
          }).toList();

          // 4. Phân trang 20 bản ghi / trang (Mục 12)
          final totalItems = tabFiltered.length;
          final totalPages =
              totalItems == 0 ? 1 : ((totalItems - 1) ~/ _pageSize) + 1;
          final safePage = _currentPage.clamp(1, totalPages);
          final startIndex = (safePage - 1) * _pageSize;
          final endIndex = (startIndex + _pageSize) > totalItems
              ? totalItems
              : (startIndex + _pageSize);
          final pagedOrders = totalItems == 0
              ? const <Order>[]
              : tabFiltered.sublist(startIndex, endIndex);

          return ListView(
            padding: EdgeInsets.all(pad),
            children: [
              // Header + Nút Xuất Excel (Mục 5)
              _buildHeader(context, isMobile, tabFiltered),
              const SizedBox(height: 18),

              // Mục 1: 3 Thẻ Thống kê doanh thu kèm icon (?) Tooltip
              _buildRevenueSummaryCards(
                totalRevenue: totalRevenue,
                totalCount: baseFiltered.length,
                unpaidRevenue: unpaidRevenue,
                unpaidCount: unpaidCount,
                paidRevenue: paidRevenue,
                paidCount: paidCount,
              ),
              const SizedBox(height: 18),

              // Mục 3 & 4: Bộ lọc thời gian + Search box mã đơn + Nút "Áp dụng"
              _buildFilterPanel(context, isMobile),
              const SizedBox(height: 18),

              // Mục 2: Tab Trạng thái thanh toán + Công thức doanh thu nội địa
              _buildPaymentTabsBar(
                allCount: baseFiltered.length,
                unpaidCount: unpaidCount,
                paidCount: paidCount,
              ),
              const SizedBox(height: 14),

              // MH1 (Bảng danh sách doanh thu) hoặc MH2 (Màn "Không có kết quả")
              if (pagedOrders.isEmpty)
                _buildEmptyState()
              else ...[
                _buildRevenueTable(context, pagedOrders),
                const SizedBox(height: 14),
                _buildPaginationBar(
                  currentPage: safePage,
                  totalPages: totalPages,
                  totalItems: totalItems,
                  startIndex: startIndex,
                  endIndex: endIndex,
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    bool isMobile,
    List<Order> currentOrders,
  ) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Quản lý Doanh thu',
              style: TextStyle(
                fontSize: isMobile ? 20 : 24,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF0F172A),
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Thống kê doanh thu theo đơn hàng, lọc theo thời gian & trạng thái thanh toán và xuất báo cáo Excel.',
              style: TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
            ),
          ],
        ),
        ElevatedButton.icon(
          onPressed: () => _exportExcel(currentOrders),
          icon: const Icon(Icons.download_rounded, size: 18),
          label: const Text(
            'Xuất Excel (.csv)',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF059669),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            elevation: 0,
          ),
        ),
      ],
    );
  }

  /// Mục 1: 3 thẻ Thống kê doanh thu kèm icon (?) hiển thị Tooltip chuẩn đặc tả
  Widget _buildRevenueSummaryCards({
    required num totalRevenue,
    required int totalCount,
    required num unpaidRevenue,
    required int unpaidCount,
    required num paidRevenue,
    required int paidCount,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final isStack = w < 720;
        final cardWidth = isStack ? w : (w - 24) / 3;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _RevenueMetricCard(
              width: cardWidth,
              title: 'Tổng doanh thu',
              tooltipMessage:
                  'Tổng doanh thu bán hàng bao gồm cả doanh thu chưa thanh toán và đã thanh toán\n(Tổng doanh thu = Chưa thanh toán + Đã thanh toán)',
              amount: totalRevenue,
              subtext: '$totalCount đơn hàng hợp lệ trong kỳ',
              icon: Icons.account_balance_wallet_rounded,
              accentColor: const Color(0xFF2563EB),
              bgColor: const Color(0xFFEFF6FF),
            ),
            _RevenueMetricCard(
              width: cardWidth,
              title: 'Doanh thu chưa thanh toán',
              tooltipMessage:
                  'Doanh thu của tất cả các đơn hàng đang xử lý (Chờ xác nhận, Đã xác nhận, Đang đóng gói, Đang giao), trừ những đơn đã hủy, hoàn hàng và đã nhận hàng.',
              amount: unpaidRevenue,
              subtext: '$unpaidCount đơn đang xử lý / chờ thu tiền',
              icon: Icons.pending_actions_rounded,
              accentColor: const Color(0xFFD97706),
              bgColor: const Color(0xFFFFFBEB),
            ),
            _RevenueMetricCard(
              width: cardWidth,
              title: 'Doanh thu đã thanh toán',
              tooltipMessage:
                  'Doanh thu của tất cả các đơn hàng ở trạng thái Đã nhận hàng (Đã giao / Hoàn tất) hoặc đã thanh toán thành công.',
              amount: paidRevenue,
              subtext: '$paidCount đơn đã hoàn tất thanh toán',
              icon: Icons.verified_rounded,
              accentColor: const Color(0xFF059669),
              bgColor: const Color(0xFFECFDF5),
            ),
          ],
        );
      },
    );
  }

  /// Mục 3 & 4: Bộ lọc Thời gian (Timepicker) + Search box + Nút "Áp dụng"
  Widget _buildFilterPanel(BuildContext context, bool isMobile) {
    final dateFmt = DateFormat('dd/MM/yyyy');
    final dateRangeLabel =
        (_pendingStartDate != null && _pendingEndDate != null)
            ? '${dateFmt.format(_pendingStartDate!)} - ${dateFmt.format(_pendingEndDate!)}'
            : 'Toàn thời gian';

    return Container(
      padding: EdgeInsets.all(isMobile ? 14 : 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Dòng 1: Chọn nhanh thời gian + Timepicker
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
                _QuickTimePreset.today,
                _QuickTimePreset.thisWeek,
                _QuickTimePreset.last30Days,
                _QuickTimePreset.allTime,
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
                  foregroundColor: _pendingPreset == _QuickTimePreset.custom
                      ? AppColors.brand600
                      : const Color(0xFF334155),
                  side: BorderSide(
                    color: _pendingPreset == _QuickTimePreset.custom
                        ? AppColors.brand600
                        : const Color(0xFFCBD5E1),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Dòng 2: Search box nhập mã đơn hàng + Nút "Áp dụng" & "Đặt lại"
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
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onSubmitted: (_) => _applyFilters(),
      decoration: InputDecoration(
        hintText: 'Nhập mã đơn hàng để tìm kiếm (hoặc tên người mua)...',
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
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.brand600, width: 1.5),
        ),
      ),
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
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  /// Mục 2: Tab Trạng thái thanh toán của đơn + Công thức tính doanh thu nội địa
  Widget _buildPaymentTabsBar({
    required int allCount,
    required int unpaidCount,
    required int paidCount,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildTabPill(
                tab: _RevenueTab.all,
                count: allCount,
                activeColor: const Color(0xFF0F172A),
              ),
              _buildTabPill(
                tab: _RevenueTab.unpaid,
                count: unpaidCount,
                activeColor: const Color(0xFFD97706),
              ),
              _buildTabPill(
                tab: _RevenueTab.paid,
                count: paidCount,
                activeColor: const Color(0xFF059669),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.calculate_outlined,
                  size: 16,
                  color: Color(0xFF475569),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Công thức doanh thu đơn hàng = Tổng giá trị đơn hàng − Phí vận chuyển nội địa (Chưa thanh toán: Ngày dự kiến TT = Ngày đặt + 30 ngày)',
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFF475569),
                      fontWeight: FontWeight.w500,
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

  Widget _buildTabPill({
    required _RevenueTab tab,
    required int count,
    required Color activeColor,
  }) {
    final isSelected = _activeTab == tab;
    return InkWell(
      onTap: () {
        setState(() {
          _activeTab = tab;
          _currentPage = 1;
        });
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? activeColor.withValues(alpha: 0.12)
              : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? activeColor : const Color(0xFFCBD5E1),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              tab.label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                color: isSelected ? activeColor : const Color(0xFF475569),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected ? activeColor : const Color(0xFF94A3B8),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// MH2: Màn hình không có kết quả (Bước 6 Use Case)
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
              Icons.search_off_rounded,
              size: 42,
              color: Color(0xFF64748B),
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
            'Không tìm thấy đơn hàng nào thỏa mãn điều kiện lọc doanh thu hiện tại.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }

  /// MH1: Bảng danh sách doanh thu theo đơn hàng (Mục 6 -> 11)
  Widget _buildRevenueTable(BuildContext context, List<Order> orders) {
    final dateFmt = DateFormat('dd/MM/yyyy');

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: LayoutBuilder(
          builder: (context, constraints) {
            const minTableWidth = 960.0;
            final isScrollable = constraints.maxWidth < minTableWidth;

            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: isScrollable ? minTableWidth : constraints.maxWidth,
                child: Table(
                  columnWidths: const {
                    0: FlexColumnWidth(2.6), // Thông tin đơn hàng (Avatar + Tên + Mã đơn)
                    1: FlexColumnWidth(1.6), // Trạng thái thanh toán (Tag)
                    2: FlexColumnWidth(2.2), // Phương thức thanh toán
                    3: FlexColumnWidth(1.7), // Số tiền thanh toán (Doanh thu)
                    4: FlexColumnWidth(1.7), // Ngày TT / Ngày dự kiến TT
                    5: FixedColumnWidth(84), // Thao tác (View icon 👁️)
                  },
                  defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                  children: [
                    // Header Row
                    TableRow(
                      decoration: const BoxDecoration(
                        color: Color(0xFFF8FAFC),
                        border: Border(
                          bottom: BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                      ),
                      children: [
                        _tableHeaderCell('Thông tin đơn hàng'),
                        _tableHeaderCell('Trạng thái TT'),
                        _tableHeaderCell('Phương thức thanh toán'),
                        _tableHeaderCell('Số tiền thanh toán'),
                        _tableHeaderCell(
                          _activeTab == _RevenueTab.paid
                              ? 'Ngày thanh toán'
                              : _activeTab == _RevenueTab.unpaid
                                  ? 'Ngày dự kiến TT'
                                  : 'Ngày TT / Dự kiến',
                        ),
                        _tableHeaderCell('Chi tiết', alignCenter: true),
                      ],
                    ),

                    // Data Rows
                    for (final order in orders)
                      _buildOrderRevenueRow(order, dateFmt),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _tableHeaderCell(String label, {bool alignCenter = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Text(
        label,
        textAlign: alignCenter ? TextAlign.center : TextAlign.left,
        style: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: Color(0xFF475569),
        ),
      ),
    );
  }

  TableRow _buildOrderRevenueRow(Order order, DateFormat dateFmt) {
    final isPaid = _isPaidOrder(order);
    final netRevenue = _orderNetRevenue(order);
    final payDate = _paymentOrExpectedDate(order);
    final buyerName = order.shipping.receiverName.trim().isNotEmpty
        ? order.shipping.receiverName.trim()
        : 'Khách mua hàng';
    final initial = buyerName[0].toUpperCase();

    return TableRow(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
      ),
      children: [
        // Cột 6: Thông tin đơn hàng (Ảnh đại diện + Tên người mua + Mã đơn hàng)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: const Color(0xFFE0E7FF),
                child: Text(
                  initial,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Color(0xFF3730A3),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      buyerName,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            '#${order.shortCode}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF334155),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            order.status.label,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF64748B),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Cột 7: Trạng thái thanh toán (Tag: Chưa thanh toán / Đã thanh toán)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: isPaid
                    ? const Color(0xFFECFDF5)
                    : const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isPaid
                      ? const Color(0xFFA7F3D0)
                      : const Color(0xFFFDE68A),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isPaid
                        ? Icons.check_circle_rounded
                        : Icons.schedule_rounded,
                    size: 13,
                    color: isPaid
                        ? const Color(0xFF059669)
                        : const Color(0xFFD97706),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    isPaid ? 'Đã thanh toán' : 'Chưa thanh toán',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isPaid
                          ? const Color(0xFF047857)
                          : const Color(0xFFB45309),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // Cột 8: Phương thức thanh toán
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Text(
            order.paymentMethod.label,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF334155),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),

        // Cột 9: Số tiền thanh toán (Doanh thu sau khi trừ phí ship)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                formatPrice(netRevenue),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              if (order.deliveryFee > 0)
                Text(
                  'Tổng đơn: ${formatPrice(order.total)} (Ship: ${formatPrice(order.deliveryFee)})',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF64748B),
                  ),
                ),
            ],
          ),
        ),

        // Cột 10: Ngày thanh toán / Ngày dự kiến thanh toán (dd/MM/yyyy)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                payDate != null ? dateFmt.format(payDate) : '--/--/----',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1E293B),
                ),
              ),
              Text(
                isPaid ? 'Đã tất toán về shop' : 'Dự kiến (+30 ngày)',
                style: TextStyle(
                  fontSize: 11,
                  color: isPaid
                      ? const Color(0xFF059669)
                      : const Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),

        // Cột 11: View icon (👁️) xem chi tiết đơn hàng
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Center(
            child: IconButton(
              onPressed: () => _showOrderRevenueDetailDialog(order),
              tooltip: 'Xem chi tiết doanh thu đơn hàng',
              icon: const Icon(
                Icons.visibility_outlined,
                color: AppColors.brand600,
                size: 20,
              ),
              style: IconButton.styleFrom(
                backgroundColor: const Color(0xFFEFF6FF),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Mục 12: Thanh phân trang (Mặc định 20 bản ghi / trang, nút < và >)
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
}

/// Thẻ chỉ số Doanh thu kèm icon (?) Tooltip khi hover hoặc chạm
class _RevenueMetricCard extends StatelessWidget {
  const _RevenueMetricCard({
    required this.width,
    required this.title,
    required this.tooltipMessage,
    required this.amount,
    required this.subtext,
    required this.icon,
    required this.accentColor,
    required this.bgColor,
  });

  final double width;
  final String title;
  final String tooltipMessage;
  final num amount;
  final String subtext;
  final IconData icon;
  final Color accentColor;
  final Color bgColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x05000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: accentColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF475569),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Tooltip(
                      message: tooltipMessage,
                      triggerMode: TooltipTriggerMode.tap,
                      preferBelow: false,
                      padding: const EdgeInsets.all(10),
                      margin: const EdgeInsets.symmetric(horizontal: 20),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      textStyle: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        height: 1.4,
                      ),
                      child: const Icon(
                        Icons.help_outline_rounded,
                        size: 16,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  formatPrice(amount),
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: accentColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtext,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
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

/// Modal xem Chi tiết doanh thu & sản phẩm của từng đơn hàng (Bước 7 & 8 Use Case - Mục 11)
class _OrderRevenueDetailDialog extends ConsumerWidget {
  const _OrderRevenueDetailDialog({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(firestoreProvider);
    final isPaid = _SellerRevenueScreenState._isPaidOrder(order);
    final netRevenue = _SellerRevenueScreenState._orderNetRevenue(order);
    final payDate = _SellerRevenueScreenState._paymentOrExpectedDate(order);
    final dateFmt = DateFormat('dd/MM/yyyy HH:mm');
    final dayFmt = DateFormat('dd/MM/yyyy');

    final addressParts = [
      order.shipping.addressLine.trim(),
      order.shipping.district.trim(),
      order.shipping.city.trim(),
    ].where((s) => s.isNotEmpty).join(', ');

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 680),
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
                          'Chi tiết doanh thu đơn #${order.shortCode}',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        if (order.createdAt != null)
                          Text(
                            'Ngày đặt: ${dateFmt.format(order.createdAt!)}',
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
              const Divider(height: 24),

              // Body
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Thông tin khách hàng & Trạng thái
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
                            _detailRow(
                              'Khách hàng:',
                              '${order.shipping.receiverName} (${order.shipping.phone})',
                            ),
                            const SizedBox(height: 6),
                            _detailRow('Địa chỉ nhận:', addressParts),
                            const SizedBox(height: 6),
                            _detailRow(
                              'Trạng thái đơn:',
                              order.status.label,
                            ),
                            const SizedBox(height: 6),
                            _detailRow(
                              'Phương thức TT:',
                              order.paymentMethod.label,
                            ),
                            const SizedBox(height: 6),
                            _detailRow(
                              'Trạng thái doanh thu:',
                              isPaid ? 'Đã thanh toán' : 'Chưa thanh toán',
                              valueColor: isPaid
                                  ? const Color(0xFF059669)
                                  : const Color(0xFFD97706),
                            ),
                            const SizedBox(height: 6),
                            _detailRow(
                              isPaid
                                  ? 'Ngày thanh toán:'
                                  : 'Ngày dự kiến TT:',
                              payDate != null
                                  ? dayFmt.format(payDate)
                                  : '--/--/----',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Danh sách sản phẩm trong đơn
                      const Text(
                        'Sản phẩm trong đơn hàng',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 8),
                      FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        future: db
                            .collection('orders')
                            .doc(order.id)
                            .collection('items')
                            .get(),
                        builder: (context, snap) {
                          if (snap.connectionState == ConnectionState.waiting) {
                            return const Padding(
                              padding: EdgeInsets.all(12),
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
                              .map((d) => OrderItem.fromFirestore(d.id, d.data()))
                              .toList();
                          return Container(
                            decoration: BoxDecoration(
                              border: Border.all(color: const Color(0xFFE2E8F0)),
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
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            items[i].productName,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xFF1E293B),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'x${items[i].quantity}',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            color: Color(0xFF64748B),
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Text(
                                          formatPrice(items[i].lineTotal),
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF0F172A),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 16),

                      // Bảng bóc tách doanh thu đơn hàng (Mục 2 & 9)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFA7F3D0)),
                        ),
                        child: Column(
                          children: [
                            _detailRow(
                              'Tổng giá trị đơn hàng (Khách trả):',
                              formatPrice(order.total),
                            ),
                            const SizedBox(height: 6),
                            _detailRow(
                              'Trừ phí vận chuyển nội địa:',
                              '- ${formatPrice(order.deliveryFee)}',
                            ),
                            const Divider(height: 18),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Doanh thu đơn hàng thực nhận:',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF065F46),
                                  ),
                                ),
                                Text(
                                  formatPrice(netRevenue),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF047857),
                                  ),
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
              const SizedBox(height: 16),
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

  Widget _detailRow(String label, String value, {Color? valueColor}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 175,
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
              fontWeight: FontWeight.w700,
              color: valueColor ?? const Color(0xFF0F172A),
            ),
          ),
        ),
      ],
    );
  }
}
