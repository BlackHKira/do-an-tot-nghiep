// lib/features/seller/seller_revenue_screen.dart
// Màn hình Quản lý Doanh thu & Đối soát theo Đơn hàng (Stitch Screen 13 UC-18).

import 'dart:math' as math;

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

part 'seller_revenue_screen_sections.dart';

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
  ConsumerState<SellerRevenueScreen> createState() =>
      _SellerRevenueScreenState();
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
        backgroundColor: AppColors.amberWarn,
      );
      return;
    }

    final dateFmt = DateFormat('dd/MM/yyyy');
    final fileDateFmt = DateFormat('dd_MM_yyyy');
    final startStr =
        _appliedStart != null ? fileDateFmt.format(_appliedStart!) : 'All';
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
      backgroundColor: AppColors.canvas,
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
              if (dt == null ||
                  dt.isBefore(_appliedStart!) ||
                  dt.isAfter(_appliedEnd!)) {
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
          num qrRevenue = 0;
          int qrCount = 0;
          num codRevenue = 0;
          int codCount = 0;
          num totalShippingFee = 0;
          for (final o in validInPeriod) {
            final net = RevenueCalculator.orderNetRevenue(o);
            totalShippingFee += o.deliveryFee;
            if (o.paymentMethod == PaymentMethod.bankTransfer) {
              qrRevenue += net;
              qrCount++;
            } else {
              codRevenue += net;
              codCount++;
            }
          }

          final tabFiltered = switch (_activeTab) {
            _RevenueTab.all => validInPeriod,
            _RevenueTab.unpaid => validInPeriod
                .where((o) => !RevenueCalculator.isPaidOrder(o))
                .toList(),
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
                    constraints: const BoxConstraints(maxWidth: 1280),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeader(isMobile, tabFiltered),
                        const SizedBox(height: 18),
                        _buildMetricsRow(
                          summary: summary,
                          qrRevenue: qrRevenue,
                          qrCount: qrCount,
                          codRevenue: codRevenue,
                          codCount: codCount,
                        ),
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
                        if (validInPeriod.isNotEmpty) ...[
                          const SizedBox(height: 20),
                          _buildChannelSplitAndSummary(
                            summary: summary,
                            qrRevenue: qrRevenue,
                            qrCount: qrCount,
                            codRevenue: codRevenue,
                            codCount: codCount,
                            totalShippingFee: totalShippingFee,
                          ),
                        ],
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
        spacing: 16,
        runSpacing: 12,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'KÊNH NGƯỜI BÁN  ›  DOANH THU & ĐỐI SOÁT (UC-18)',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navyPrimary,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Quản lý Doanh thu',
                  style: TextStyle(
                    fontSize: isMobile ? 21 : 25,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Thống kê doanh thu thực thu, đối soát công nợ VietQR / COD theo thời gian & xuất báo cáo Excel.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton.icon(
            onPressed: () => _exportCsv(exportOrders),
            icon: const Icon(Icons.download_rounded, size: 18),
            label: const Text(
              'Xuất Excel (.csv)',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.emerald,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsRow({
    required RevenueSummary summary,
    required num qrRevenue,
    required int qrCount,
    required num codRevenue,
    required int codCount,
  }) {
    final cards = [
      AppMetricCard(
        title: 'Tổng doanh thu thực thu',
        tooltip:
            'Doanh thu của tất cả các đơn hàng ở trạng thái Đã nhận hàng (Đã giao / Hoàn tất) hoặc đã thanh toán thành công.',
        value: _currencyFmt.format(summary.paidRevenue),
        subtitle:
            '${summary.paidCount} đơn đã thu · Tổng kỳ ${_currencyFmt.format(summary.totalRevenue)}',
        color: AppColors.emerald,
        iconBgColor: AppColors.emeraldBg,
        icon: Icons.verified_rounded,
        valueColor: AppColors.emerald,
        iconOnRight: true,
      ),
      AppMetricCard(
        title: 'Doanh thu chờ đối soát',
        tooltip:
            'Doanh thu của các đơn hàng đang xử lý (Chờ xác nhận, Đã xác nhận, Đang đóng gói, Đang giao), chưa hoàn tất thanh toán.',
        value: _currencyFmt.format(summary.unpaidRevenue),
        subtitle: '${summary.unpaidCount} đơn chờ đối soát thanh toán',
        color: AppColors.amberWarn,
        iconBgColor: AppColors.amberBg,
        icon: Icons.schedule_rounded,
        valueColor: AppColors.onSurface,
        iconOnRight: true,
      ),
      AppMetricCard(
        title: 'Kênh VietQR (Chuyển khoản)',
        value: _currencyFmt.format(qrRevenue),
        subtitle: '$qrCount đơn thanh toán qua VietQR EMVCo',
        color: AppColors.navyPrimary,
        iconBgColor: AppColors.surfaceLow,
        icon: Icons.qr_code_2_rounded,
        valueColor: AppColors.navyPrimary,
        iconOnRight: true,
      ),
      AppMetricCard(
        title: 'Kênh COD (Thu hộ)',
        value: _currencyFmt.format(codRevenue),
        subtitle: '$codCount đơn giao hàng thu tiền mặt (COD)',
        color: AppColors.flame,
        iconBgColor: AppColors.flameSoft,
        icon: Icons.local_shipping_rounded,
        valueColor: AppColors.flame,
        iconOnRight: true,
      ),
    ];

    return LayoutBuilder(
      builder: (_, constraints) {
        final w = constraints.maxWidth;
        final cols = w < 560 ? 1 : (w < 1040 ? 2 : 4);
        const spacing = 12.0;
        final cardWidth =
            ((w - spacing * (cols - 1)) / cols).floorToDouble();
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final c in cards)
              SizedBox(
                width: cardWidth,
                child: c,
              ),
          ],
        );
      },
    );
  }

  Widget _buildFilterCard(bool isMobile) {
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
              style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant),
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
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: AppColors.surfaceLow,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.line),
          ),
          child: const Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 17,
                color: AppColors.navyPrimary,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Công thức doanh thu đơn hàng = Tổng giá trị đơn hàng − Phí vận chuyển nội địa (Chưa thanh toán: Ngày dự kiến TT = Ngày đặt + 30 ngày)',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.onPrimaryFixed,
                    fontWeight: FontWeight.w500,
                  ),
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
        color: AppColors.surfaceLow,
        border: Border(top: BorderSide(color: AppColors.line)),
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
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.line),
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
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
        boxShadow: AppTokens.cardShadows,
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
              5: FixedColumnWidth(116),
            },
            rows: [
              TableRow(
                decoration: const BoxDecoration(
                  color: AppColors.surfaceLow,
                  border: Border(bottom: BorderSide(color: AppColors.line)),
                ),
                children: [
                  sellerTableHeaderCell('THÔNG TIN ĐƠN HÀNG'),
                  sellerTableHeaderCell('TRẠNG THÁI TT'),
                  sellerTableHeaderCell('PHƯƠNG THỨC'),
                  sellerTableHeaderCell('SỐ TIỀN THỰC THU'),
                  sellerTableHeaderCell(_dateColumnTitle.toUpperCase()),
                  sellerTableHeaderCell('CHI TIẾT', alignCenter: true),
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
}
