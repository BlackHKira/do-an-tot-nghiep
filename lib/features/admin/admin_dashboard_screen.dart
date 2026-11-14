// lib/features/admin/admin_dashboard_screen.dart
// Màn hình Bảng điều khiển & Thống kê kinh doanh (dùng chung cho Admin & Seller).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/revenue_calculator.dart';
import '../../core/theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/order.dart';
import '../../repositories/seller_repository.dart';
import '../seller/seller_providers.dart';
import 'widgets/admin_ui_helpers.dart';

enum _DashboardRange {
  today('Hôm nay'),
  last7Days('7 ngày qua'),
  last30Days('30 ngày qua'),
  allTime('Toàn thời gian');

  const _DashboardRange(this.label);
  final String label;
}

const _statusMeta =
    <OrderStatus, ({Color dot, Color bg, Color fg})>{
  OrderStatus.pending: (
    dot: Color(0xFFF59E0B),
    bg: Color(0xFFFEF3C7),
    fg: Color(0xFFB45309),
  ),
  OrderStatus.confirmed: (
    dot: Color(0xFF3B82F6),
    bg: Color(0xFFDBEAFE),
    fg: Color(0xFF1D4ED8),
  ),
  OrderStatus.packing: (
    dot: Color(0xFF6366F1),
    bg: Color(0xFFEDE9FE),
    fg: Color(0xFF6D28D9),
  ),
  OrderStatus.shipped: (
    dot: Color(0xFF0284C7),
    bg: Color(0xFFE0F2FE),
    fg: Color(0xFF0369A1),
  ),
  OrderStatus.delivered: (
    dot: Color(0xFF10B981),
    bg: Color(0xFFD1FAE5),
    fg: Color(0xFF047857),
  ),
  OrderStatus.completed: (
    dot: Color(0xFF059669),
    bg: Color(0xFFD1FAE5),
    fg: Color(0xFF047857),
  ),
  OrderStatus.canceled: (
    dot: Color(0xFFEF4444),
    bg: Color(0xFFFEE2E2),
    fg: Color(0xFFB91C1C),
  ),
};

DateTime _startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

BoxDecoration _dashCardDecoration() => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.line),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.02),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ],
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

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(sellerOrdersStreamProvider);
    final productsAsync = ref.watch(sellerProductsStreamProvider);
    final isMobile = MediaQuery.sizeOf(context).width < 600;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: ordersAsync.when(
        loading: () => const AppLoadingState(
          message: 'Đang tổng hợp dữ liệu kinh doanh...',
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

          return ListView(
            padding: EdgeInsets.all(isMobile ? 14 : 24),
            children: [
              _buildHeader(isMobile),
              const SizedBox(height: 20),
              _buildMetricCards(
                orders: filteredOrders,
                allProducts: allProducts,
              ),
              const SizedBox(height: 20),
              _RevenueChartCard(orders: allOrders, range: _range),
              const SizedBox(height: 20),
              _twoColumns(
                left: _buildOrderStatusPipeline(filteredOrders),
                right: _buildPaymentMethodCard(filteredOrders),
                leftFlex: 3,
                rightFlex: 2,
              ),
              const SizedBox(height: 20),
              _twoColumns(
                left: _buildBestSellersCard(filteredOrders),
                right: _buildLowStockAlertCard(allProducts),
              ),
              const SizedBox(height: 20),
              _buildPendingOrdersCard(allOrders),
            ],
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

  Widget _buildHeader(bool isMobile) => Wrap(
        spacing: 16,
        runSpacing: 12,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF6366F1).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.dashboard_rounded,
                      color: Color(0xFF6366F1),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      'Tổng Quan & Thống Kê',
                      style: TextStyle(
                        fontSize: isMobile ? 20 : 24,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink1,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Doanh thu, tình hình xử lý đơn hàng, tồn kho và chỉ số kinh doanh realtime.',
                style: TextStyle(fontSize: 13.5, color: AppColors.ink3),
              ),
            ],
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: AppColors.line,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final r in _DashboardRange.values)
                    InkWell(
                      onTap: () => setState(() => _range = r),
                      borderRadius: BorderRadius.circular(7),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: isMobile ? 12 : 14,
                          vertical: isMobile ? 9 : 7,
                        ),
                        decoration: BoxDecoration(
                          color: _range == r ? Colors.white : Colors.transparent,
                          borderRadius: BorderRadius.circular(7),
                          boxShadow: _range == r
                              ? [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.08),
                                    blurRadius: 4,
                                    offset: const Offset(0, 1),
                                  ),
                                ]
                              : null,
                        ),
                        child: Text(
                          r.label,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: _range == r
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: _range == r ? AppColors.ink1 : AppColors.ink3,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      );

  Widget _buildMetricCards({
    required List<Order> orders,
    required List<SellerStockItem> allProducts,
  }) {
    final summary = RevenueCalculator.summarize(orders);
    final totalOrders = orders.length;
    final pendingOrders =
        orders.where((o) => o.status == OrderStatus.pending).length;
    final canceledOrders =
        orders.where((o) => o.status == OrderStatus.canceled).length;
    final cancelRate =
        totalOrders == 0 ? 0 : (canceledOrders / totalOrders * 100).round();

    final activeProducts = allProducts.where((p) => p.isAvailable).length;
    final hiddenProducts = allProducts.length - activeProducts;
    final lowStockCount = allProducts.where((p) => p.isLowStock).length;
    final outOfStockCount = allProducts.where((p) => p.isOutOfStock).length;
    final hasStockIssue = (lowStockCount + outOfStockCount) > 0;

    final cards = [
      (
        title: 'Doanh Thu Đã Thu',
        value: formatPrice(summary.paidRevenue),
        subtitle:
            'Chờ thu: ${formatPrice(summary.unpaidRevenue)} · ${summary.unpaidCount} đơn',
        subtitleColor: null as Color?,
        tooltip:
            'Doanh thu (đã trừ phí ship) của ${summary.paidCount} đơn đã giao / đã thanh toán.\n'
            'Không tính đơn đã huỷ hoặc hoàn tiền.',
        icon: Icons.payments_rounded,
        accent: AppColors.ok,
        bg: const Color(0xFFECFDF5),
        route: '/seller/revenue',
      ),
      (
        title: 'Tổng Đơn Hàng',
        value: '$totalOrders đơn',
        subtitle: pendingOrders > 0
            ? '$pendingOrders đơn đang chờ duyệt'
            : 'Không có đơn chờ duyệt · Huỷ $cancelRate%',
        subtitleColor:
            pendingOrders > 0 ? const Color(0xFFD97706) : null,
        tooltip: null as String?,
        icon: Icons.receipt_long_rounded,
        accent: const Color(0xFF3B82F6),
        bg: const Color(0xFFEFF6FF),
        route: '/seller/orders',
      ),
      (
        title: 'Sản Phẩm Đang Bán',
        value: '$activeProducts SP',
        subtitle: hiddenProducts > 0
            ? 'Tổng ${allProducts.length} SP · $hiddenProducts đang tạm ẩn'
            : 'Tất cả ${allProducts.length} SP đang mở bán',
        subtitleColor: null as Color?,
        tooltip: null as String?,
        icon: Icons.inventory_2_rounded,
        accent: const Color(0xFF8B5CF6),
        bg: const Color(0xFFF5F3FF),
        route: '/seller/products',
      ),
      (
        title: 'Cảnh Báo Kho',
        value: '${lowStockCount + outOfStockCount} mặt hàng',
        subtitle: hasStockIssue
            ? '$outOfStockCount hết hàng · $lowStockCount sắp hết (≤ 5)'
            : 'Tồn kho ổn định',
        subtitleColor: hasStockIssue ? const Color(0xFFEF4444) : AppColors.ok,
        tooltip: null as String?,
        icon: Icons.warning_amber_rounded,
        accent: hasStockIssue ? const Color(0xFFEF4444) : AppColors.ok,
        bg: hasStockIssue ? const Color(0xFFFEF2F2) : const Color(0xFFECFDF5),
        route: '/seller/inventory',
      ),
    ];

    return LayoutBuilder(
      builder: (_, constraints) {
        final w = constraints.maxWidth;
        final columns = w < 520 ? 1 : (w < 900 ? 2 : 4);
        final cardWidth = (w - 12 * (columns - 1)) / columns;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final c in cards)
              AppMetricCard(
                title: c.title,
                value: c.value,
                subtitle: c.subtitle,
                subtitleColor: c.subtitleColor,
                tooltip: c.tooltip,
                icon: c.icon,
                color: c.accent,
                iconBgColor: c.bg,
                valueColor: AppColors.ink1,
                width: cardWidth,
                iconOnRight: true,
                onTap: () => context.go(c.route),
              ),
          ],
        );
      },
    );
  }

  Widget _cardSection({
    required IconData icon,
    required Color color,
    required String title,
    Widget? trailing,
    required List<Widget> children,
  }) =>
      Builder(
        builder: (ctx) => Container(
          padding: EdgeInsets.all(
            MediaQuery.sizeOf(ctx).width < 600 ? 14 : 20,
          ),
          decoration: _dashCardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink1,
                    ),
                  ),
                ),
                if (trailing != null) ...[const SizedBox(width: 8), trailing],
              ],
            ),
            ...children,
          ],
        ),
      ),
    );

  Widget _navTextLink(String label, String route) => TextButton(
        onPressed: () => context.go(route),
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
        ),
      );

  Widget _buildOrderStatusPipeline(List<Order> orders) {
    final total = orders.isEmpty ? 1 : orders.length;
    final counts = <OrderStatus, int>{for (final s in OrderStatus.values) s: 0};
    for (final o in orders) {
      counts[o.status] = (counts[o.status] ?? 0) + 1;
    }

    final successCount = (counts[OrderStatus.delivered] ?? 0) +
        (counts[OrderStatus.completed] ?? 0);
    final successRate = orders.isEmpty ? 0 : (successCount / total * 100).round();

    return _cardSection(
      icon: Icons.alt_route_rounded,
      color: const Color(0xFF4F46E5),
      title: 'Trạng Thái Đơn Hàng',
      trailing: Text(
        'Tổng: ${orders.length} đơn',
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.ink3,
        ),
      ),
      children: [
        const SizedBox(height: 16),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 12,
            child: Row(
              children: [
                for (final status in OrderStatus.values)
                  if ((counts[status] ?? 0) > 0)
                    Expanded(
                      flex: counts[status]!,
                      child: Container(color: _statusMeta[status]!.dot),
                    ),
                if (orders.isEmpty)
                  Expanded(child: Container(color: AppColors.line)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 16,
          runSpacing: 10,
          children: [
            for (final status in OrderStatus.values)
              Builder(builder: (_) {
                final count = counts[status] ?? 0;
                final percent =
                    orders.isEmpty ? 0 : (count / total * 100).round();
                final color = _statusMeta[status]!.dot;
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration:
                          BoxDecoration(color: color, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      status.label,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.ink2,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$count ($percent%)',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                  ],
                );
              }),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            'Tỷ lệ giao thành công: $successRate% · Đã huỷ: ${counts[OrderStatus.canceled]} đơn',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF475569),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentMethodCard(List<Order> orders) {
    final validOrders =
        orders.where(RevenueCalculator.isValidRevenueOrder).toList();
    int codCount = 0;
    int qrCount = 0;
    num codRevenue = 0;
    num qrRevenue = 0;
    for (final o in validOrders) {
      if (o.paymentMethod == PaymentMethod.bankTransfer) {
        qrCount++;
        qrRevenue += o.total;
      } else {
        codCount++;
        codRevenue += o.total;
      }
    }
    final denom = validOrders.isEmpty ? 1 : validOrders.length;

    Widget methodTile({
      required IconData icon,
      required String label,
      required num revenue,
      required int count,
      required double ratio,
      required Color fg,
      required Color bg,
      required Color border,
    }) =>
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: border),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(icon, color: fg, size: 26),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: fg,
                          ),
                        ),
                        Text(
                          formatPrice(revenue),
                          style: TextStyle(
                            fontSize: 12,
                            color: fg.withValues(alpha: 0.85),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '$count đơn (${(ratio * 100).round()}%)',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: fg,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 6,
                  backgroundColor: Colors.white,
                  valueColor: AlwaysStoppedAnimation(fg),
                ),
              ),
            ],
          ),
        );

    return _cardSection(
      icon: Icons.pie_chart_rounded,
      color: AppColors.brand600,
      title: 'Hình Thức Thanh Toán',
      children: [
        const SizedBox(height: 4),
        const Text(
          'Không tính đơn đã huỷ / hoàn tiền',
          style: TextStyle(fontSize: 12, color: AppColors.ink4),
        ),
        const SizedBox(height: 14),
        methodTile(
          icon: Icons.qr_code_2_rounded,
          label: 'Chuyển khoản VietQR',
          revenue: qrRevenue,
          count: qrCount,
          ratio: validOrders.isEmpty ? 0 : qrCount / denom,
          fg: const Color(0xFF1D4ED8),
          bg: const Color(0xFFEFF6FF),
          border: const Color(0xFFBFDBFE),
        ),
        const SizedBox(height: 12),
        methodTile(
          icon: Icons.local_shipping_rounded,
          label: 'Tiền mặt khi nhận (COD)',
          revenue: codRevenue,
          count: codCount,
          ratio: validOrders.isEmpty ? 0 : codCount / denom,
          fg: const Color(0xFF047857),
          bg: const Color(0xFFF0FDF4),
          border: const Color(0xFFBBF7D0),
        ),
      ],
    );
  }

  Widget _buildBestSellersCard(List<Order> orders) {
    final productSales = <String, int>{};
    for (final o in orders) {
      if (RevenueCalculator.isValidRevenueOrder(o) &&
          o.firstItemName.isNotEmpty) {
        productSales[o.firstItemName] =
            (productSales[o.firstItemName] ?? 0) + 1;
      }
    }
    final topList = (productSales.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value)))
        .take(5)
        .toList();

    const rankColors = [
      AppColors.warn,
      AppColors.ink4,
      Color(0xFFD97706),
    ];

    return _cardSection(
      icon: Icons.local_fire_department_rounded,
      color: const Color(0xFFEA580C),
      title: 'Sản Phẩm Đặt Mua Nhiều Nhất',
      children: [
        const SizedBox(height: 16),
        if (topList.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text(
                'Chưa có đơn hàng nào trong khoảng thời gian này.',
                style: TextStyle(color: AppColors.ink4, fontSize: 13),
              ),
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: topList.length,
            separatorBuilder: (_, __) => const Divider(height: 14),
            itemBuilder: (_, idx) {
              final item = topList[idx];
              final rankColor =
                  idx < rankColors.length ? rankColors[idx] : AppColors.ink3;
              return Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: rankColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${idx + 1}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: rankColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      item.key,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink1,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  adminPillBadge(
                    '${item.value} đơn',
                    fg: const Color(0xFF475569),
                    bg: AppColors.bg,
                    fontSize: 12,
                    radius: 6,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                  ),
                ],
              );
            },
          ),
      ],
    );
  }

  Widget _buildLowStockAlertCard(List<SellerStockItem> allProducts) {
    final lowStockItems = allProducts
        .where((p) => p.stockAvailable <= 5)
        .toList()
      ..sort((a, b) => a.stockAvailable.compareTo(b.stockAvailable));
    final displayItems = lowStockItems.take(5).toList();

    return _cardSection(
      icon: Icons.warning_amber_rounded,
      color: AppColors.errDark,
      title: 'Cảnh Báo Tồn Kho Thấp (≤ 5)',
      trailing: _navTextLink('Xem kho →', '/seller/inventory'),
      children: [
        const SizedBox(height: 16),
        if (displayItems.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text(
                'Tất cả mặt hàng đều có tồn kho an toàn (> 5).',
                style: TextStyle(color: AppColors.ok, fontSize: 13),
              ),
            ),
          )
        else ...[
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: displayItems.length,
            separatorBuilder: (_, __) => const Divider(height: 14),
            itemBuilder: (_, idx) {
              final item = displayItems[idx];
              final isZero = item.stockAvailable <= 0;
              return Row(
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
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink1,
                          ),
                        ),
                        Text(
                          'SKU: ${item.sku} · Giá: ${formatPrice(item.price)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.ink3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  adminPillBadge(
                    isZero ? 'HẾT HÀNG' : 'Còn ${item.stockAvailable}',
                    fg: isZero ? AppColors.errDark : const Color(0xFFB45309),
                    bg: isZero
                        ? AppColors.errLight
                        : const Color(0xFFFEF3C7),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    radius: 6,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                  ),
                ],
              );
            },
          ),
          if (lowStockItems.length > displayItems.length) ...[
            const SizedBox(height: 10),
            Text(
              '+ ${lowStockItems.length - displayItems.length} mặt hàng khác cần nhập thêm',
              style: const TextStyle(fontSize: 12, color: AppColors.ink4),
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildPendingOrdersCard(List<Order> allOrders) {
    const activeStatuses = {
      OrderStatus.pending,
      OrderStatus.confirmed,
      OrderStatus.packing,
      OrderStatus.shipped,
    };
    final activeOrders =
        allOrders.where((o) => activeStatuses.contains(o.status)).toList();
    final recent = activeOrders.take(6).toList();

    return _cardSection(
      icon: Icons.schedule_rounded,
      color: const Color(0xFF4F46E5),
      title: 'Đơn Hàng Đang Chờ Xử Lý (${activeOrders.length})',
      trailing: _navTextLink('Xem tất cả →', '/seller/orders'),
      children: [
        const SizedBox(height: 16),
        if (recent.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(
              child: Text(
                'Không có đơn hàng nào cần xử lý. 🎉',
                style: TextStyle(color: AppColors.ink4, fontSize: 13),
              ),
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: recent.length,
            separatorBuilder: (_, __) => const Divider(height: 16),
            itemBuilder: (_, idx) {
              final order = recent[idx];
              final statusStyle = _statusMeta[order.status]!;
              return InkWell(
                onTap: () => context.go('/seller/orders'),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.bg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.receipt_rounded,
                          size: 18,
                          color: Color(0xFF475569),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  order.shortCode,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                    color: AppColors.ink1,
                                  ),
                                ),
                                adminPillBadge(
                                  order.status.label,
                                  fg: statusStyle.fg,
                                  bg: statusStyle.bg,
                                  fontSize: 11,
                                  radius: 4,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                ),
                                if (order.awaitingTransfer)
                                  adminPillBadge(
                                    'Chờ xác nhận CK',
                                    fg: const Color(0xFFC2410C),
                                    bg: const Color(0xFFFFF7ED),
                                    fontSize: 11,
                                    radius: 4,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${order.shipping.receiverName} (${order.shipping.phone}) · ${order.firstItemName.isNotEmpty ? order.firstItemName : '${order.itemCount} món'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.ink3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            formatPrice(order.total),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                              color: AppColors.ink1,
                            ),
                          ),
                          Text(
                            order.createdAt != null
                                ? formatDateTime(order.createdAt!)
                                : '',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.ink4,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

class _RevenueChartCard extends StatelessWidget {
  const _RevenueChartCard({required this.orders, required this.range});

  final List<Order> orders;
  final _DashboardRange range;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = _startOfDay(now);
    final byMonth = range == _DashboardRange.allTime;
    final bucketCount =
        byMonth ? 12 : (range == _DashboardRange.last30Days ? 30 : 7);

    final buckets = <DateTime>[
      for (int i = bucketCount - 1; i >= 0; i--)
        byMonth
            ? DateTime(now.year, now.month - i)
            : today.subtract(Duration(days: i)),
    ];
    final paid = List<num>.filled(bucketCount, 0);
    final unpaid = List<num>.filled(bucketCount, 0);

    for (final o in orders) {
      if (!RevenueCalculator.isValidRevenueOrder(o) || o.createdAt == null) {
        continue;
      }
      final c = o.createdAt!;
      final key = byMonth ? DateTime(c.year, c.month) : _startOfDay(c);
      final idx = buckets.indexOf(key);
      if (idx < 0) continue;
      final net = RevenueCalculator.orderNetRevenue(o);
      if (RevenueCalculator.isPaidOrder(o)) {
        paid[idx] += net;
      } else {
        unpaid[idx] += net;
      }
    }

    num maxValue = 0;
    num totalPaid = 0;
    num totalUnpaid = 0;
    for (int i = 0; i < bucketCount; i++) {
      final sum = paid[i] + unpaid[i];
      if (sum > maxValue) maxValue = sum;
      totalPaid += paid[i];
      totalUnpaid += unpaid[i];
    }

    String two(int n) => n.toString().padLeft(2, '0');
    String labelOf(DateTime d) => byMonth
        ? '${two(d.month)}/${d.year % 100}'
        : '${two(d.day)}/${two(d.month)}';
    final labelStep = bucketCount > 12 ? 5 : 1;

    const paidColor = AppColors.ok;
    const unpaidColor = Color(0xFFFBBF24);
    const chartHeight = 170.0;

    return Container(
      padding: EdgeInsets.all(
        MediaQuery.sizeOf(context).width < 600 ? 14 : 20,
      ),
      decoration: adminCardDecoration(radius: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 16,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.bar_chart_rounded,
                    color: Color(0xFF2563EB),
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    byMonth
                        ? 'Doanh Thu 12 Tháng Gần Nhất'
                        : 'Doanh Thu $bucketCount Ngày Gần Nhất',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink1,
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 14,
                runSpacing: 6,
                children: [
                  _legend(paidColor, 'Đã thu: ${formatPrice(totalPaid)}'),
                  _legend(unpaidColor, 'Chờ thu: ${formatPrice(totalUnpaid)}'),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (maxValue <= 0)
            const SizedBox(
              height: chartHeight,
              child: Center(
                child: Text(
                  'Chưa có doanh thu trong khoảng thời gian này.',
                  style: TextStyle(color: AppColors.ink4, fontSize: 13),
                ),
              ),
            )
          else
            SizedBox(
              height: chartHeight + 22,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (int i = 0; i < bucketCount; i++)
                    Expanded(
                      child: Tooltip(
                        message:
                            '${byMonth ? 'Tháng' : 'Ngày'} ${labelOf(buckets[i])}\n'
                            'Đã thu: ${formatPrice(paid[i])}\n'
                            'Chờ thu: ${formatPrice(unpaid[i])}',
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: bucketCount > 12 ? 1.5 : 6,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              ClipRRect(
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(4),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      height:
                                          chartHeight * (unpaid[i] / maxValue),
                                      color: unpaidColor,
                                    ),
                                    Container(
                                      height:
                                          chartHeight * (paid[i] / maxValue),
                                      color: paidColor,
                                    ),
                                  ],
                                ),
                              ),
                              if (paid[i] + unpaid[i] == 0)
                                Container(height: 2, color: AppColors.line),
                              const SizedBox(height: 6),
                              SizedBox(
                                height: 14,
                                child: (i % labelStep == 0 ||
                                        i == bucketCount - 1)
                                    ? FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          labelOf(buckets[i]),
                                          style: const TextStyle(
                                            fontSize: 10.5,
                                            color: AppColors.ink3,
                                          ),
                                        ),
                                      )
                                    : null,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          if (range == _DashboardRange.today) ...[
            const SizedBox(height: 8),
            const Text(
              'Đang xem "Hôm nay" — biểu đồ hiển thị 7 ngày gần nhất để so sánh.',
              style: TextStyle(fontSize: 11.5, color: AppColors.ink4),
            ),
          ],
        ],
      ),
    );
  }

  Widget _legend(Color color, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.ink2,
            ),
          ),
        ],
      );
}
