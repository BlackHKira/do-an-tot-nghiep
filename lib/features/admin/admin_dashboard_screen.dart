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

  Widget _buildFulfillmentFlowCard(List<Order> orders) {
    final counts = <OrderStatus, int>{for (final s in OrderStatus.values) s: 0};
    for (final o in orders) {
      counts[o.status] = (counts[o.status] ?? 0) + 1;
    }

    final pendingCount = counts[OrderStatus.pending] ?? 0;
    final confirmedCount = counts[OrderStatus.confirmed] ?? 0;
    final packingCount = counts[OrderStatus.packing] ?? 0;
    final shippedCount = counts[OrderStatus.shipped] ?? 0;
    final deliveredCount = counts[OrderStatus.delivered] ?? 0;
    final completedCount = counts[OrderStatus.completed] ?? 0;
    final canceledCount = counts[OrderStatus.canceled] ?? 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _stitchCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Quy Trình Xử Lý Đơn Hàng',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.onSurface,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Trạng thái luân chuyển thời gian thực theo 5 chặng',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.flameSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Fulfillment Flow',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.flame,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _FulfillmentStageTile(
            stepNumber: '1',
            title: 'Đơn Mới Tạo (Pending)',
            subtitle: 'Cần duyệt đối soát thanh toán & trừ kho',
            count: pendingCount,
            badgeColor:
                pendingCount > 0 ? AppColors.crimson : AppColors.onSurface,
            highlightStep: true,
            onTap: () => _navigateOrdersWithFilter(OrderStatus.pending),
          ),
          const SizedBox(height: 10),
          _FulfillmentStageTile(
            stepNumber: '2',
            title: 'Đã Xác Nhận & Đóng Gói',
            subtitle:
                'Đã duyệt ($confirmedCount) · Đang đóng gói ($packingCount)',
            count: confirmedCount + packingCount,
            badgeColor: AppColors.navyPrimary,
            onTap: () => _navigateOrdersWithFilter(OrderStatus.packing),
          ),
          const SizedBox(height: 10),
          _FulfillmentStageTile(
            stepNumber: '3',
            title: 'Đang Giao Bưu Tá (Shipped)',
            subtitle: 'Đơn vị vận chuyển đang giao tới khách',
            count: shippedCount,
            badgeColor: AppColors.onSurface,
            onTap: () => _navigateOrdersWithFilter(OrderStatus.shipped),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _MiniStageTile(
                  label: '4. Đã Giao (Delivered)',
                  count: deliveredCount,
                  accent: AppColors.emerald,
                  bg: AppColors.emeraldBg,
                  onTap: () => _navigateOrdersWithFilter(OrderStatus.delivered),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MiniStageTile(
                  label: '5. Hoàn Tất Đối Soát',
                  count: completedCount,
                  accent: AppColors.navyPrimary,
                  bg: AppColors.surfaceLow,
                  onTap: () => _navigateOrdersWithFilter(OrderStatus.completed),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceLow,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Tổng đơn kỳ này: ${orders.length}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
                Text(
                  'Đã huỷ: $canceledCount đơn',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: canceledCount > 0
                        ? AppColors.crimson
                        : AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBestSellersCard(
    List<Order> orders,
    List<SellerStockItem> allProducts,
  ) {
    final productStats = <String, ({int count, num revenue})>{};
    for (final o in orders) {
      if (RevenueCalculator.isValidRevenueOrder(o) &&
          o.firstItemName.isNotEmpty) {
        final prev = productStats[o.firstItemName];
        final net = RevenueCalculator.orderNetRevenue(o);
        productStats[o.firstItemName] = (
          count: (prev?.count ?? 0) + 1,
          revenue: (prev?.revenue ?? 0) + net,
        );
      }
    }
    final topList = (productStats.entries.toList()
          ..sort((a, b) => b.value.count.compareTo(a.value.count)))
        .take(5)
        .toList();
    final productByName = {for (final p in allProducts) p.productName: p};

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _stitchCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppColors.flameSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.local_fire_department_rounded,
                  size: 18,
                  color: AppColors.flame,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Sản Phẩm Đặt Mua Nhiều Nhất',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => context.go('/seller/products'),
                child: const Text(
                  'Quản lý SP →',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navyPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (topList.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  'Chưa có đơn hàng nào trong khoảng thời gian này.',
                  style: TextStyle(color: AppColors.outline, fontSize: 13),
                ),
              ),
            )
          else
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.line),
                borderRadius: BorderRadius.circular(12),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    color: AppColors.surfaceLow,
                    child: const Row(
                      children: [
                        SizedBox(
                          width: 34,
                          child: Text(
                            '#',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            'SẢN PHẨM / SKU',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ),
                        Text(
                          'ĐƠN / DOANH THU',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  for (int idx = 0; idx < topList.length; idx++) ...[
                    if (idx > 0)
                      const Divider(height: 1, color: AppColors.line),
                    Builder(
                      builder: (_) {
                        final entry = topList[idx];
                        final matched = productByName[entry.key];
                        final isTop = idx == 0;
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 26,
                                height: 26,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: isTop
                                      ? AppColors.navyPrimary
                                      : AppColors.surfaceLow,
                                  borderRadius: BorderRadius.circular(7),
                                ),
                                child: Text(
                                  '${idx + 1}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: isTop
                                        ? Colors.white
                                        : AppColors.navyPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      entry.key,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.onSurface,
                                      ),
                                    ),
                                    if (matched != null)
                                      Text(
                                        'SKU: ${matched.sku} · Tồn: ${matched.stockAvailable}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: AppColors.onSurfaceVariant,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  adminPillBadge(
                                    '${entry.value.count} đơn',
                                    fg: AppColors.navyPrimary,
                                    bg: AppColors.surfaceLow,
                                    borderColor: AppColors.line,
                                    fontSize: 11.5,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    formatPrice(entry.value.revenue),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.flame,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildUrgentAlertsCard(
    List<SellerStockItem> allProducts,
    List<Order> allOrders,
  ) {
    final lowStockItems = allProducts
        .where((p) => p.stockAvailable <= 5)
        .toList()
      ..sort((a, b) => a.stockAvailable.compareTo(b.stockAvailable));
    final pendingOrders = allOrders
        .where((o) =>
            o.status == OrderStatus.pending || o.awaitingTransfer)
        .take(4)
        .toList();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _stitchCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppColors.crimsonBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.warning_amber_rounded,
                  size: 18,
                  color: AppColors.crimson,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Cảnh Báo Tồn Kho & Đơn Chờ Duyệt',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => context.go('/seller/inventory'),
                child: const Text(
                  'Xem kho →',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navyPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'TỒN KHO THẤP (≤ 5)',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: AppColors.outline,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(height: 8),
          if (lowStockItems.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.emeraldBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'Tất cả mặt hàng đều có tồn kho an toàn (> 5).',
                style: TextStyle(
                  color: AppColors.emerald,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          else
            for (final item in lowStockItems.take(4)) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: AppColors.canvas,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.line),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.productName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onSurface,
                            ),
                          ),
                          Text(
                            'SKU: ${item.sku} · ${formatPrice(item.price)}',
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
                    const SizedBox(width: 8),
                    adminPillBadge(
                      item.stockAvailable <= 0
                          ? 'HẾT HÀNG'
                          : 'Còn ${item.stockAvailable}',
                      fg: item.stockAvailable <= 0
                          ? AppColors.crimson
                          : AppColors.amberWarn,
                      bg: item.stockAvailable <= 0
                          ? AppColors.crimsonBg
                          : AppColors.amberBg,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ],
                ),
              ),
            ],
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'ĐƠN HÀNG CHỜ DUYỆT / CHỜ CK',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.outline,
                  letterSpacing: 0.7,
                ),
              ),
              TextButton(
                onPressed: () => _navigateOrdersWithFilter(OrderStatus.pending),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Xem tất cả →',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navyPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (pendingOrders.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceLow,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'Không có đơn hàng nào đang chờ duyệt.',
                style: TextStyle(
                  color: AppColors.onSurfaceVariant,
                  fontSize: 12.5,
                ),
              ),
            )
          else
            for (final order in pendingOrders) ...[
              InkWell(
                onTap: () => _navigateOrdersWithFilter(OrderStatus.pending),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLow,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  '#${order.shortCode}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.5,
                                    color: AppColors.navyPrimary,
                                  ),
                                ),
                                adminPillBadge(
                                  order.status.label,
                                  fg: _statusMeta[order.status]!.fg,
                                  bg: _statusMeta[order.status]!.bg,
                                  fontSize: 10.5,
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${order.shipping.receiverName} · ${order.firstItemName.isNotEmpty ? order.firstItemName : '${order.itemCount} sản phẩm'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        formatPrice(order.total),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                          color: AppColors.flame,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
        ],
      ),
    );
  }
}

