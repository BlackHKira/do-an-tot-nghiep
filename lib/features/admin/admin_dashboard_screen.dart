// lib/features/admin/admin_dashboard_screen.dart
// Màn hình Bảng điều khiển & Thống kê kinh doanh (dùng chung cho Admin & Seller Hub - UC-19).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/csv_exporter.dart';
import '../../core/format.dart';
import '../../core/revenue_calculator.dart';
import '../../core/theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/order.dart';
import '../../repositories/seller_repository.dart';
import '../seller/seller_providers.dart';
import 'widgets/admin_ui_helpers.dart';

part 'admin_dashboard_sections.dart';
part 'admin_dashboard_screen_charts.dart';

enum _DashboardRange {
  today('Hôm nay'),
  last7Days('7 ngày qua'),
  last30Days('30 ngày qua'),
  allTime('Toàn thời gian');

  const _DashboardRange(this.label);
  final String label;
}

const _statusMeta = <OrderStatus, ({Color dot, Color bg, Color fg})>{
  OrderStatus.pending: (
    dot: AppColors.flameBright,
    bg: AppColors.flameSoft,
    fg: AppColors.flame,
  ),
  OrderStatus.confirmed: (
    dot: AppColors.brand600,
    bg: AppColors.surfaceLow,
    fg: AppColors.navyPrimary,
  ),
  OrderStatus.packing: (
    dot: AppColors.tertiaryContainer,
    bg: AppColors.surfaceContainer,
    fg: AppColors.tertiary,
  ),
  OrderStatus.shipped: (
    dot: Color(0xFF0284C7),
    bg: Color(0xFFE0F2FE),
    fg: Color(0xFF0369A1),
  ),
  OrderStatus.delivered: (
    dot: AppColors.emerald,
    bg: AppColors.emeraldBg,
    fg: AppColors.emerald,
  ),
  OrderStatus.completed: (
    dot: AppColors.okDark,
    bg: AppColors.emeraldBg,
    fg: AppColors.okDark,
  ),
  OrderStatus.canceled: (
    dot: AppColors.crimson,
    bg: AppColors.crimsonBg,
    fg: AppColors.crimson,
  ),
};

DateTime _startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

BoxDecoration _stitchCardDecoration({double radius = 16}) => BoxDecoration(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: AppColors.line),
      boxShadow: AppTokens.cardShadows,
    );

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  _DashboardRange _range = _DashboardRange.last30Days;

  DateTime? get _rangeStart {
    final today = _startOfDay(DateTime.now());
    return switch (_range) {
      _DashboardRange.today => today,
      _DashboardRange.last7Days => today.subtract(const Duration(days: 6)),
      _DashboardRange.last30Days => today.subtract(const Duration(days: 29)),
      _DashboardRange.allTime => null,
    };
  }

  Future<void> _exportReportCsv(List<Order> filteredOrders) async {
    if (filteredOrders.isEmpty) {
      AppFeedback.showSnackBar(
        context,
        'Chưa có đơn hàng trong khoảng "${_range.label}" để xuất báo cáo.',
        backgroundColor: AppColors.amberWarn,
      );
      return;
    }

    final fileName =
        'Bao_cao_van_hanh_${DateTime.now().millisecondsSinceEpoch}.csv';
    final downloaded = await CsvExporter.exportCsv(
      filename: fileName,
      headers: const [
        'Mã đơn',
        'Khách hàng',
        'Trạng thái',
        'Kênh thanh toán',
        'Trạng thái TT',
        'Doanh thu thực nhận (VNĐ)',
        'Thời gian tạo',
      ],
      rows: filteredOrders.map((o) {
        return [
          o.shortCode,
          o.shipping.receiverName,
          o.status.label,
          o.paymentMethod.label,
          o.paymentStatus.label,
          RevenueCalculator.orderNetRevenue(o).round().toString(),
          o.createdAt != null ? formatDateTime(o.createdAt!) : '—',
        ];
      }).toList(),
    );

    if (!mounted) return;
    AppFeedback.showSnackBar(
      context,
      downloaded
          ? 'Đã xuất báo cáo "$fileName" (${filteredOrders.length} đơn hàng)!'
          : 'Đã sao chép dữ liệu báo cáo (${filteredOrders.length} đơn hàng) vào bộ nhớ tạm!',
    );
  }

  void _navigateOrdersWithFilter(OrderStatus? status) {
    ref.read(sellerOrderFilterStatusProvider.notifier).set(status);
    context.go('/seller/orders');
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(sellerOrdersStreamProvider);
    final productsAsync = ref.watch(sellerProductsStreamProvider);
    final isMobile = MediaQuery.sizeOf(context).width < 600;
    var isAdminRoute = false;
    try {
      isAdminRoute = GoRouterState.of(context).matchedLocation.startsWith('/admin');
    } catch (_) {}

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: ordersAsync.when(
        loading: () => const AppLoadingState(
          message: 'Đang tổng hợp dữ liệu điều hành realtime...',
        ),
        error: (err, _) => AppErrorState(
          message: 'Lỗi tải dữ liệu dashboard: $err',
          onRetry: () => ref.invalidate(sellerOrdersStreamProvider),
        ),
        data: (allOrders) {
          final allProducts = productsAsync.value ?? const <SellerStockItem>[];
          final start = _rangeStart;
          final filteredOrders = start == null
              ? allOrders
              : allOrders
                  .where((o) =>
                      o.createdAt != null && !o.createdAt!.isBefore(start))
                  .toList();

          return SingleChildScrollView(
            padding: EdgeInsets.all(isMobile ? 14 : 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1320),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeader(
                      isMobile: isMobile,
                      isAdminRoute: isAdminRoute,
                      filteredOrders: filteredOrders,
                    ),
                    const SizedBox(height: 20),
                    _buildMetricCards(
                      orders: filteredOrders,
                      allProducts: allProducts,
                    ),
                    const SizedBox(height: 20),
                    _twoColumns(
                      leftFlex: 7,
                      rightFlex: 5,
                      left: _ChannelRevenueChartCard(
                        orders: allOrders,
                        range: _range,
                      ),
                      right: _buildFulfillmentFlowCard(filteredOrders),
                    ),
                    const SizedBox(height: 20),
                    _twoColumns(
                      leftFlex: 7,
                      rightFlex: 5,
                      left: _buildBestSellersCard(filteredOrders, allProducts),
                      right: _buildUrgentAlertsCard(allProducts, allOrders),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _twoColumns({
    required Widget left,
    required Widget right,
    int leftFlex = 1,
    int rightFlex = 1,
  }) =>
      LayoutBuilder(
        builder: (_, constraints) {
          if (constraints.maxWidth < 900) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [left, const SizedBox(height: 20), right],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: leftFlex, child: left),
              const SizedBox(width: 20),
              Expanded(flex: rightFlex, child: right),
            ],
          );
        },
      );

  Widget _buildHeader({
    required bool isMobile,
    required bool isAdminRoute,
    required List<Order> filteredOrders,
  }) {
    return Wrap(
      spacing: 16,
      runSpacing: 14,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    isAdminRoute ? 'HỆ THỐNG QUẢN TRỊ' : 'KÊNH NGƯỜI BÁN',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.outline,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 14,
                    color: AppColors.outline,
                  ),
                  Text(
                    isAdminRoute
                        ? 'TỔNG QUAN ĐIỀU HÀNH ADMIN'
                        : 'TỔNG QUAN HUB & VẬN HÀNH (UC-19)',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navyPrimary,
                      letterSpacing: 0.6,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                isAdminRoute
                    ? 'Tổng Quan Điều Hành Hệ Thống & Vận Hành'
                    : 'Tổng Quan Điều Hành Bán Hàng & Vận Hành Hub',
                style: TextStyle(
                  fontSize: isMobile ? 21 : 26,
                  fontWeight: FontWeight.w800,
                  color: AppColors.onSurface,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLow,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.circle,
                          size: 8,
                          color: AppColors.flameBright,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Hub Active 24/7',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navyPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Text(
                    'Doanh thu, tốc độ xử lý đơn hàng, hiệu suất luân chuyển kho và cảnh báo realtime.',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment:
              isMobile ? CrossAxisAlignment.start : CrossAxisAlignment.end,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.line),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final r in _DashboardRange.values)
                      InkWell(
                        onTap: () => setState(() => _range = r),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: isMobile ? 10 : 13,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: _range == r
                                ? AppColors.navyPrimary
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            r.label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: _range == r
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: _range == r
                                  ? Colors.white
                                  : AppColors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () {
                    ref.invalidate(sellerOrdersStreamProvider);
                    ref.invalidate(sellerProductsStreamProvider);
                    AppFeedback.showSnackBar(
                      context,
                      'Đã đồng bộ dữ liệu Firestore Realtime!',
                      duration: const Duration(seconds: 2),
                    );
                  },
                  icon: const Icon(Icons.sync_rounded, size: 17),
                  label: const Text(
                    'Làm mới Realtime',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.onSurface,
                    side: const BorderSide(color: AppColors.line),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () => _exportReportCsv(filteredOrders),
                  icon: const Icon(Icons.download_rounded, size: 17),
                  label: const Text(
                    'Xuất Báo Cáo',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.navyPrimary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMetricCards({
    required List<Order> orders,
    required List<SellerStockItem> allProducts,
  }) {
    final summary = RevenueCalculator.summarize(orders);
    final totalOrders = orders.length;
    final pendingCount =
        orders.where((o) => o.status == OrderStatus.pending).length;
    final processingCount = orders
        .where((o) =>
            o.status == OrderStatus.confirmed ||
            o.status == OrderStatus.packing ||
            o.status == OrderStatus.shipped)
        .length;
    final deliveredCount = orders
        .where((o) =>
            o.status == OrderStatus.delivered ||
            o.status == OrderStatus.completed)
        .length;
    final canceledCount =
        orders.where((o) => o.status == OrderStatus.canceled).length;

    final actionNeeded = pendingCount + processingCount;
    final successRate =
        totalOrders == 0 ? 100 : (deliveredCount / totalOrders * 100).round();
    final cancelRate =
        totalOrders == 0 ? 0 : (canceledCount / totalOrders * 100).round();

    final lowStockCount = allProducts.where((p) => p.isLowStock).length;
    final outOfStockCount = allProducts.where((p) => p.isOutOfStock).length;
    final totalSkus = allProducts.length;
    final safeSkus =
        (totalSkus - lowStockCount - outOfStockCount).clamp(0, totalSkus);
    final safeStockPercent =
        totalSkus == 0 ? 100.0 : (safeSkus / totalSkus * 100);
    final hasStockIssue = (lowStockCount + outOfStockCount) > 0;
    final paidRatio = summary.totalRevenue <= 0
        ? 0.0
        : (summary.paidRevenue / summary.totalRevenue).clamp(0.0, 1.0);

    return LayoutBuilder(
      builder: (_, constraints) {
        final w = constraints.maxWidth;
        final columns = w < 560 ? 1 : (w < 1040 ? 2 : 4);
        const spacing = 14.0;
        final cardWidth =
            ((w - spacing * (columns - 1)) / columns).floorToDouble();

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            // Card 1: Doanh thu
            _StitchKpiCard(
              width: cardWidth,
              title: 'DOANH THU',
              value: formatPrice(summary.paidRevenue),
              valueColor: AppColors.navyPrimary,
              icon: Icons.payments_rounded,
              iconColor: AppColors.navyPrimary,
              iconBg: AppColors.surfaceLow,
              onTap: () => context.go('/seller/revenue'),
              footer: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          'Chờ thu: ${formatPrice(summary.unpaidRevenue)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        '${(paidRatio * 100).round()}%',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navyPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: paidRatio,
                      minHeight: 5,
                      backgroundColor: AppColors.surfaceLow,
                      valueColor: const AlwaysStoppedAnimation(
                        AppColors.navyPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${summary.paidCount} đơn đã thu · ${summary.unpaidCount} đơn chờ đối soát',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.emerald,
                    ),
                  ),
                ],
              ),
            ),

            // Card 2: Đơn hàng cần xử lý
            _StitchKpiCard(
              width: cardWidth,
              title: 'ĐƠN HÀNG CẦN XỬ LÝ',
              value: '$actionNeeded',
              valueSuffix: 'đơn tồn đọng',
              valueColor: AppColors.onSurface,
              icon: Icons.pending_actions_rounded,
              iconColor: AppColors.flame,
              iconBg: AppColors.flameSoft,
              onTap: () => _navigateOrdersWithFilter(OrderStatus.pending),
              footer: Row(
                children: [
                  Expanded(
                    child: _MiniDotCaption(
                      dotColor: AppColors.flameBright,
                      title: '$pendingCount đơn',
                      subtitle: 'Chờ duyệt mới',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MiniDotCaption(
                      dotColor: AppColors.navyPrimary,
                      title: '$processingCount đơn',
                      subtitle: 'Đang đóng & giao',
                    ),
                  ),
                ],
              ),
            ),

            // Card 3: Tỷ lệ giao / hoàn tất
            _StitchKpiCard(
              width: cardWidth,
              title: 'TỶ LỆ GIAO / HOÀN TẤT',
              value: '$successRate%',
              valueColor: AppColors.navyPrimary,
              icon: Icons.verified_rounded,
              iconColor: AppColors.navyPrimary,
              iconBg: AppColors.surfaceLow,
              onTap: () => _navigateOrdersWithFilter(null),
              footer: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hoàn thành: $deliveredCount / $totalOrders đơn (Huỷ $cancelRate%)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLow,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.bolt_rounded,
                          size: 13,
                          color: AppColors.navyPrimary,
                        ),
                        SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            'Vận hành chuẩn SLA Hub',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.navyPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Card 4: Tồn kho an toàn
            _StitchKpiCard(
              width: cardWidth,
              title: 'TỒN KHO AN TOÀN',
              value: '${safeStockPercent.toStringAsFixed(1)}%',
              valueColor: AppColors.onSurface,
              icon: Icons.inventory_2_rounded,
              iconColor: hasStockIssue ? AppColors.crimson : AppColors.emerald,
              iconBg:
                  hasStockIssue ? AppColors.crimsonBg : AppColors.emeraldBg,
              onTap: () => context.go('/seller/inventory'),
              footer: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hasStockIssue
                              ? '$lowStockCount SKU sắp cạn'
                              : 'Kho ổn định ($totalSkus SKU)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: hasStockIssue
                                ? AppColors.crimson
                                : AppColors.emerald,
                          ),
                        ),
                        Text(
                          '$outOfStockCount SKU chạm mốc 0',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLow,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'Bù kho →',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navyPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

}
