// lib/features/seller/seller_revenue_screen.dart
// Màn hình Quản lý Doanh thu theo Đơn hàng cho Người bán & Admin.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/csv_exporter.dart';
import '../../core/firebase_providers.dart';
import '../../core/revenue_calculator.dart';
import '../../core/theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/order.dart';
import 'dialogs/order_revenue_detail_dialog.dart';
import 'seller_providers.dart';
import 'widgets/seller_shared.dart';

enum _RevenueTab {
  all('Tất cả'),
  unpaid('Chưa thanh toán'),
  paid('Đã thanh toán');

  const _RevenueTab(this.label);
  final String label;
}

class SellerRevenueScreen extends ConsumerStatefulWidget {
  const SellerRevenueScreen({super.key});

  @override
  ConsumerState<SellerRevenueScreen> createState() => _SellerRevenueScreenState();
}

class _SellerRevenueScreenState extends ConsumerState<SellerRevenueScreen> {
  final _currencyFmt = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');
  final _searchCtrl = TextEditingController();

  _RevenueTab _activeTab = _RevenueTab.all;
  SellerTimePreset _pendingPreset = SellerTimePreset.last30Days;
  SellerTimePreset _appliedPreset = SellerTimePreset.last30Days;
  DateTime? _pendingStart;
  DateTime? _pendingEnd;
  DateTime? _appliedStart;
  DateTime? _appliedEnd;
  String _appliedQuery = '';
  int _currentPage = 1;

  static const int _pageSize = 20;
  static const _timePresets = [
    (preset: SellerTimePreset.allTime, label: 'Tất cả'),
    (preset: SellerTimePreset.today, label: 'Hôm nay'),
    (preset: SellerTimePreset.thisWeek, label: '7 ngày qua'),
    (preset: SellerTimePreset.last30Days, label: '30 ngày qua'),
  ];

  @override
  void initState() {
    super.initState();
    final range = resolvePresetDateRange(SellerTimePreset.last30Days);
    _pendingStart = range.start;
    _pendingEnd = range.end;
    _appliedStart = range.start;
    _appliedEnd = range.end;
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _selectPreset(SellerTimePreset preset) {
    final range = resolvePresetDateRange(preset);
    setState(() {
      _pendingPreset = preset;
      _pendingStart = range.start;
      _pendingEnd = range.end;
    });
  }

  Future<void> _pickCustomRange() async {
    final picked = await pickSellerDateRange(
      context,
      initialStart: _pendingStart,
      initialEnd: _pendingEnd,
      helpText: 'Chọn khoảng thời gian thống kê doanh thu',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _pendingPreset = SellerTimePreset.custom;
      _pendingStart = picked.start;
      _pendingEnd = picked.end;
    });
  }

  void _applyFilters() {
    setState(() {
      _appliedPreset = _pendingPreset;
      _appliedStart = _pendingStart;
      _appliedEnd = _pendingEnd;
      _appliedQuery = _searchCtrl.text.trim();
      _currentPage = 1;
    });
  }

  void _resetFilters() {
    _searchCtrl.clear();
    final range = resolvePresetDateRange(SellerTimePreset.last30Days);
    setState(() {
      _pendingPreset = SellerTimePreset.last30Days;
      _appliedPreset = SellerTimePreset.last30Days;
      _pendingStart = range.start;
      _pendingEnd = range.end;
      _appliedStart = range.start;
      _appliedEnd = range.end;
      _appliedQuery = '';
      _currentPage = 1;
    });
  }

  Future<void> _exportCsv(List<Order> orders) async {
    if (orders.isEmpty) {
      AppFeedback.showSnackBar(
        context,
        'Không có dữ liệu đơn hàng để xuất báo cáo.',
        backgroundColor: const Color(0xFFF59E0B),
      );
      return;
    }

    final dateFmt = DateFormat('dd/MM/yyyy');
    final fileDateFmt = DateFormat('dd_MM_yyyy');
    final startStr = _appliedStart != null
        ? fileDateFmt.format(_appliedStart!)
        : 'All';
    final endStr = _appliedEnd != null
        ? fileDateFmt.format(_appliedEnd!)
        : fileDateFmt.format(DateTime.now());
    final fileName = 'Doanhthu_${startStr}_$endStr.csv';

    final downloaded = await CsvExporter.exportCsv(
      filename: fileName,
      headers: const [
        'Đơn hàng',
        'Khách hàng',
        'Trạng thái',
        'Phương thức thanh toán',
        'Số tiền thanh toán',
        'Ngày thanh toán',
      ],
      rows: orders.map((order) {
        final isPaid = RevenueCalculator.isPaidOrder(order);
        final payDate = RevenueCalculator.paymentOrExpectedDate(order);
        return [
          order.shortCode,
          order.shipping.receiverName,
          isPaid ? 'Đã thanh toán' : 'Chưa thanh toán',
          order.paymentMethod.label,
          RevenueCalculator.orderNetRevenue(order).toStringAsFixed(0),
          payDate != null ? dateFmt.format(payDate) : '—',
        ];
      }).toList(),
    );

    if (!mounted) return;
    AppFeedback.showSnackBar(
      context,
      downloaded
          ? 'Đã tải xuống báo cáo Excel: $fileName (${orders.length} đơn hàng)'
          : 'Đã sao chép dữ liệu báo cáo $fileName (${orders.length} đơn hàng) vào bộ nhớ tạm!',
    );
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(sellerOrdersStreamProvider);
    final db = ref.watch(firestoreProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: ordersAsync.when(
        loading: () => const AppLoadingState(
          message: 'Đang tải dữ liệu doanh thu đơn hàng...',
        ),
        error: (err, _) => AppErrorState(message: 'Lỗi tải doanh thu: $err'),
        data: (allOrders) {
          final validInPeriod = allOrders.where((o) {
            if (!RevenueCalculator.isValidRevenueOrder(o)) return false;
            if (_appliedStart != null && _appliedEnd != null) {
              final dt = o.createdAt;
              if (dt == null || dt.isBefore(_appliedStart!) || dt.isAfter(_appliedEnd!)) {
                return false;
              }
            }
            return matchesSellerQuery(_appliedQuery, [
              o.shortCode,
              o.id,
              o.shipping.receiverName,
              o.shipping.phone,
            ]);
          }).toList();

          final summary = RevenueCalculator.summarize(validInPeriod);
          final tabFiltered = switch (_activeTab) {
            _RevenueTab.all => validInPeriod,
            _RevenueTab.unpaid =>
              validInPeriod.where((o) => !RevenueCalculator.isPaidOrder(o)).toList(),
            _RevenueTab.paid =>
              validInPeriod.where(RevenueCalculator.isPaidOrder).toList(),
          };

          final slice = AppPaginationBar.slice(
            tabFiltered,
            page: _currentPage,
            pageSize: _pageSize,
          );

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
                    constraints: const BoxConstraints(maxWidth: 1200),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeader(isMobile, tabFiltered),
                        const SizedBox(height: 18),
                        _buildMetricsRow(isMobile, summary),
                        const SizedBox(height: 18),
                        _buildFilterCard(isMobile),
                        const SizedBox(height: 16),
                        _buildTabBar(summary),
                        const SizedBox(height: 14),
                        if (slice.items.isEmpty)
                          AppEmptyState(
                            icon: Icons.analytics_outlined,
                            title: 'Không có kết quả',
                            subtitle:
                                'Không tìm thấy đơn hàng nào thỏa mãn điều kiện lọc doanh thu hiện tại.',
                            action: OutlinedButton.icon(
                              onPressed: _resetFilters,
                              icon: const Icon(Icons.refresh_rounded, size: 17),
                              label: const Text('Đặt lại bộ lọc'),
                            ),
                          )
                        else
                          _buildRevenueSection(
                            isMobile: isMobile,
                            orders: slice.items,
                            totalItems: tabFiltered.length,
                            safePage: slice.currentPage,
                            totalPages: slice.totalPages,
                            startIdx: slice.startIndex,
                            endIdx: slice.endIndex,
                            db: db,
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

  Widget _buildHeader(bool isMobile, List<Order> exportOrders) {
    return SizedBox(
      width: double.infinity,
      child: Wrap(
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
            onPressed: () => _exportCsv(exportOrders),
            icon: const Icon(Icons.download_rounded, size: 18),
            label: const Text(
              'Xuất Excel (.csv)',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF059669),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsRow(bool isMobile, RevenueSummary summary) {
    final cards = [
      AppMetricCard(
        title: 'Tổng doanh thu',
        tooltip:
            'Tổng doanh thu bán hàng bao gồm cả doanh thu chưa thanh toán và đã thanh toán\n(Tổng doanh thu = Chưa thanh toán + Đã thanh toán)',
        value: _currencyFmt.format(summary.totalRevenue),
        subtitle: '${summary.totalValidOrders} đơn hàng hợp lệ trong kỳ',
        color: AppColors.brand600,
        iconBgColor: const Color(0xFFEFF6FF),
        icon: Icons.account_balance_wallet_rounded,
        iconOnRight: true,
      ),
      AppMetricCard(
        title: 'Doanh thu chưa thanh toán',
        tooltip:
            'Doanh thu của tất cả các đơn hàng đang xử lý (Chờ xác nhận, Đã xác nhận, Đang đóng gói, Đang giao), trừ những đơn đã hủy, hoàn hàng và đã nhận hàng.',
        value: _currencyFmt.format(summary.unpaidRevenue),
        subtitle: '${summary.unpaidCount} đơn chưa thanh toán',
        color: const Color(0xFFD97706),
        iconBgColor: const Color(0xFFFEF3C7),
        icon: Icons.schedule_rounded,
        iconOnRight: true,
      ),
      AppMetricCard(
        title: 'Doanh thu đã thanh toán',
        tooltip:
            'Doanh thu của tất cả các đơn hàng ở trạng thái Đã nhận hàng (Đã giao / Hoàn tất) hoặc đã thanh toán thành công.',
        value: _currencyFmt.format(summary.paidRevenue),
        subtitle: '${summary.paidCount} đơn đã thanh toán',
        color: const Color(0xFF059669),
        iconBgColor: const Color(0xFFD1FAE5),
        icon: Icons.verified_rounded,
        iconOnRight: true,
      ),
    ];

    final children = [
      for (int i = 0; i < cards.length; i++) ...[
        if (i > 0) SizedBox(width: isMobile ? 0 : 14, height: isMobile ? 12 : 0),
        if (isMobile) cards[i] else Expanded(child: cards[i]),
      ],
    ];

    return isMobile
        ? Column(children: children)
        : Row(crossAxisAlignment: CrossAxisAlignment.start, children: children);
  }

  Widget _buildFilterCard(bool isMobile) {
    return Container(
      padding: EdgeInsets.all(isMobile ? 12 : 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SellerTimePresetRow(
            presets: _timePresets,
            selectedPreset: _pendingPreset,
            startDate: _pendingStart,
            endDate: _pendingEnd,
            onSelectPreset: _selectPreset,
            onPickCustomRange: _pickCustomRange,
          ),
          if (_appliedPreset == SellerTimePreset.allTime) ...[
            const SizedBox(height: 6),
            const Text(
              'Đang hiển thị toàn bộ thời gian',
              style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
          ],
          const SizedBox(height: 14),
          SellerSearchFilterRow(
            controller: _searchCtrl,
            hintText: 'Nhập mã đơn hàng để tìm kiếm (hoặc tên người mua)...',
            isMobile: isMobile,
            onApply: _applyFilters,
            onReset: _resetFilters,
            onChanged: () => setState(() {}),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar(RevenueSummary summary) {
    final counts = {
      _RevenueTab.all: summary.totalValidOrders,
      _RevenueTab.unpaid: summary.unpaidCount,
      _RevenueTab.paid: summary.paidCount,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final tab in _RevenueTab.values)
              AppFilterChip(
                label: tab.label,
                count: counts[tab] ?? 0,
                isSelected: _activeTab == tab,
                onTap: () => setState(() {
                  _activeTab = tab;
                  _currentPage = 1;
                }),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFBFDBFE)),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_outline_rounded, size: 17, color: AppColors.brand600),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Công thức doanh thu đơn hàng = Tổng giá trị đơn hàng − Phí vận chuyển nội địa (Chưa thanh toán: Ngày dự kiến TT = Ngày đặt + 30 ngày)',
                  style: TextStyle(fontSize: 12.5, color: Color(0xFF1E3A8A)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String get _dateColumnTitle => _activeTab == _RevenueTab.paid
      ? 'Ngày thanh toán'
      : _activeTab == _RevenueTab.unpaid
          ? 'Ngày dự kiến TT'
          : 'Ngày TT / Dự kiến';

  Widget _buildRevenueSection({
    required bool isMobile,
    required List<Order> orders,
    required int totalItems,
    required int safePage,
    required int totalPages,
    required int startIdx,
    required int endIdx,
    required dynamic db,
  }) {
    final dateFmt = DateFormat('dd/MM/yyyy');
    final paginationBar = Container(
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAFC),
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: AppPaginationBar(
        currentPage: safePage,
        totalPages: totalPages,
        totalItems: totalItems,
        startIndex: startIdx,
        endIndex: endIdx,
        itemLabel: 'đơn hàng',
        onPageChanged: (p) => setState(() => _currentPage = p),
      ),
    );

    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final order in orders) ...[
            _buildMobileRevenueCard(order, dateFmt, db),
            const SizedBox(height: 10),
          ],
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            clipBehavior: Clip.antiAlias,
            child: paginationBar,
          ),
        ],
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          SellerResponsiveTable(
            minWidth: 880,
            columnWidths: const {
              0: FlexColumnWidth(2.6),
              1: FlexColumnWidth(1.5),
              2: FlexColumnWidth(2.0),
              3: FlexColumnWidth(1.6),
              4: FlexColumnWidth(1.5),
              5: FixedColumnWidth(76),
            },
            rows: [
              TableRow(
                decoration: const BoxDecoration(
                  color: Color(0xFFF8FAFC),
                  border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
                ),
                children: [
                  sellerTableHeaderCell('Thông tin đơn hàng'),
                  sellerTableHeaderCell('Trạng thái TT'),
                  sellerTableHeaderCell('Phương thức thanh toán'),
                  sellerTableHeaderCell('Số tiền thanh toán'),
                  sellerTableHeaderCell(_dateColumnTitle),
                  sellerTableHeaderCell('Chi tiết', alignCenter: true),
                ],
              ),
              for (final order in orders) _buildOrderRow(order, dateFmt, db),
            ],
          ),
          paginationBar,
        ],
      ),
    );
  }

  void _openRevenueDetail(Order order, dynamic db) {
    showDialog<void>(
      context: context,
      builder: (_) => OrderRevenueDetailDialog(
        order: order,
        currencyFormat: _currencyFmt,
        db: db,
      ),
    );
  }

  Widget _buildMobileRevenueCard(Order order, DateFormat dateFmt, dynamic db) {
    final isPaid = RevenueCalculator.isPaidOrder(order);
    final netRevenue = RevenueCalculator.orderNetRevenue(order);
    final payDate = RevenueCalculator.paymentOrExpectedDate(order);
    final initial = order.shipping.receiverName.trim().isNotEmpty
        ? order.shipping.receiverName.trim()[0].toUpperCase()
        : '?';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: const Color(0xFFEFF6FF),
                child: Text(
                  initial,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: AppColors.brand600,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.shipping.receiverName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    Text(
                      '#${order.shortCode} • ${order.status.label}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SellerStatusPill(
                label: isPaid ? 'Đã thanh toán' : 'Chưa thanh toán',
                bgColor:
                    isPaid ? const Color(0xFFD1FAE5) : const Color(0xFFFEF3C7),
                fgColor:
                    isPaid ? const Color(0xFF059669) : const Color(0xFFD97706),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Wrap(
              spacing: 14,
              runSpacing: 4,
              children: [
                Text(
                  'PT: ${order.paymentMethod.label}',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF334155)),
                ),
                Text(
                  '$_dateColumnTitle: ${payDate != null ? dateFmt.format(payDate) : '—'}',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Số tiền thanh toán',
                      style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                    ),
                    Text(
                      _currencyFmt.format(netRevenue),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _openRevenueDetail(order, db),
                icon: const Icon(
                  Icons.visibility_outlined,
                  size: 17,
                  color: AppColors.brand600,
                ),
                label: const Text(
                  'Xem chi tiết',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.brand600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  TableRow _buildOrderRow(Order order, DateFormat dateFmt, dynamic db) {
    final isPaid = RevenueCalculator.isPaidOrder(order);
    final netRevenue = RevenueCalculator.orderNetRevenue(order);
    final payDate = RevenueCalculator.paymentOrExpectedDate(order);
    final initial = order.shipping.receiverName.trim().isNotEmpty
        ? order.shipping.receiverName.trim()[0].toUpperCase()
        : '?';

    return TableRow(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: const Color(0xFFEFF6FF),
                child: Text(
                  initial,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: AppColors.brand600,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.shipping.receiverName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    Text(
                      '#${order.shortCode} • ${order.status.label}',
                      style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Align(
            alignment: Alignment.centerLeft,
            child: SellerStatusPill(
              label: isPaid ? 'Đã thanh toán' : 'Chưa thanh toán',
              bgColor: isPaid ? const Color(0xFFD1FAE5) : const Color(0xFFFEF3C7),
              fgColor: isPaid ? const Color(0xFF059669) : const Color(0xFFD97706),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Text(
            order.paymentMethod.label,
            style: const TextStyle(fontSize: 12.5, color: Color(0xFF334155)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Text(
            _currencyFmt.format(netRevenue),
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13.5,
              color: Color(0xFF0F172A),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Text(
            payDate != null ? dateFmt.format(payDate) : '—',
            style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
          ),
        ),
        Center(
          child: IconButton(
            tooltip: 'Xem chi tiết doanh thu đơn hàng',
            onPressed: () => _openRevenueDetail(order, db),
            icon: const Icon(
              Icons.visibility_outlined,
              size: 19,
              color: AppColors.brand600,
            ),
          ),
        ),
      ],
    );
  }
}
