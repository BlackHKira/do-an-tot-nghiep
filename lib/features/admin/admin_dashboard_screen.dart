// lib/features/admin/admin_dashboard_screen.dart
// Màn hình Bảng điều khiển & Thống kê kinh doanh (dùng chung cho Admin & Seller).
// Phục vụ đặc tả §6.1 & Checklist GĐ 2.4:
// - KPI: Doanh thu đã thu / chờ thu, tổng đơn, sản phẩm đang bán, cảnh báo kho
// - Biểu đồ doanh thu theo ngày/tháng (đã thu vs chờ thu)
// - Phân bố trạng thái đơn hàng, phương thức thanh toán COD vs VietQR
// - Top sản phẩm bán chạy và cảnh báo tồn kho thấp cần nhập hàng
// - Danh sách đơn hàng đang chờ xử lý realtime
//
// Quy ước tính doanh thu thống nhất với màn Quản lý Doanh thu (/seller/revenue):
// - Không tính đơn Đã huỷ hoặc Đã hoàn tiền
// - "Đã thu"  = đơn Đã giao / Hoàn tất hoặc đã thanh toán (VietQR đã xác nhận)
// - "Chờ thu" = các đơn hợp lệ còn lại (đang xử lý)
// - Doanh thu đơn = Tổng giá trị đơn − Phí vận chuyển nội địa

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../models/order.dart';
import '../../repositories/seller_repository.dart';
import '../seller/seller_providers.dart';

/// Bộ lọc thời gian của Dashboard.
enum _DashboardRange {
  today('Hôm nay'),
  last7Days('7 ngày qua'),
  last30Days('30 ngày qua'),
  allTime('Toàn thời gian');

  const _DashboardRange(this.label);
  final String label;
}

// ─── Quy tắc tính doanh thu (thống nhất với màn Quản lý Doanh thu) ───────────

bool _isValidRevenueOrder(Order o) =>
    o.status != OrderStatus.canceled && o.paymentStatus != PaymentStatus.refunded;

bool _isPaidOrder(Order o) =>
    _isValidRevenueOrder(o) &&
    (o.status == OrderStatus.delivered ||
        o.status == OrderStatus.completed ||
        o.paymentStatus == PaymentStatus.paid);

num _netRevenue(Order o) {
  final net = o.total - o.deliveryFee;
  return net >= 0 ? net : o.subtotal;
}

DateTime _startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  // Mặc định xem 30 ngày gần nhất (giống màn Quản lý Doanh thu)
  _DashboardRange _range = _DashboardRange.last30Days;

  /// Mốc bắt đầu của khoảng thời gian đang chọn (null = toàn thời gian).
  DateTime? get _rangeStart {
    final today = _startOfDay(DateTime.now());
    switch (_range) {
      case _DashboardRange.today:
        return today;
      case _DashboardRange.last7Days:
        return today.subtract(const Duration(days: 6));
      case _DashboardRange.last30Days:
        return today.subtract(const Duration(days: 29));
      case _DashboardRange.allTime:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(sellerOrdersStreamProvider);
    final productsAsync = ref.watch(sellerProductsStreamProvider);
    final isMobile = MediaQuery.sizeOf(context).width < 600;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: ordersAsync.when(
        loading: () => const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 12),
              Text(
                'Đang tổng hợp dữ liệu kinh doanh...',
                style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
              ),
            ],
          ),
        ),
        error: (err, _) => Center(
          child: Text(
            'Lỗi tải dữ liệu dashboard: $err',
            style: const TextStyle(color: Colors.red),
          ),
        ),
        data: (allOrders) {
          final allProducts = productsAsync.value ?? const <SellerStockItem>[];

          // Lọc đơn theo khoảng thời gian đã chọn
          final start = _rangeStart;
          final filteredOrders = start == null
              ? allOrders
              : allOrders
                  .where((o) => o.createdAt != null && !o.createdAt!.isBefore(start))
                  .toList();

          return ListView(
            padding: EdgeInsets.all(isMobile ? 14 : 24),
            children: [
              _buildHeader(),
              const SizedBox(height: 20),

              // 4 thẻ KPI
              _buildMetricCards(orders: filteredOrders, allProducts: allProducts),
              const SizedBox(height: 20),

              // Biểu đồ doanh thu theo thời gian
              _RevenueChartCard(orders: allOrders, range: _range),
              const SizedBox(height: 20),

              // Trạng thái đơn & Hình thức thanh toán
              _twoColumns(
                left: _buildOrderStatusPipeline(filteredOrders),
                right: _buildPaymentMethodCard(filteredOrders),
                leftFlex: 3,
                rightFlex: 2,
              ),
              const SizedBox(height: 20),

              // Top bán chạy & Cảnh báo tồn kho thấp
              _twoColumns(
                left: _buildBestSellersCard(filteredOrders),
                right: _buildLowStockAlertCard(allProducts),
              ),
              const SizedBox(height: 20),

              // Đơn hàng đang chờ xử lý (không phụ thuộc bộ lọc thời gian)
              _buildPendingOrdersCard(allOrders),
            ],
          );
        },
      ),
    );
  }

  /// Hai cột cạnh nhau trên màn rộng, tự xếp dọc trên màn hẹp (mobile/tablet).
  Widget _twoColumns({
    required Widget left,
    required Widget right,
    int leftFlex = 1,
    int rightFlex = 1,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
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
  }

  /// Tiêu đề Dashboard và bộ lọc thời gian
  Widget _buildHeader() {
    return Wrap(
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
                const Flexible(
                  child: Text(
                    'Tổng Quan & Thống Kê',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Doanh thu, tình hình xử lý đơn hàng, tồn kho và chỉ số kinh doanh realtime.',
              style: TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
            ),
          ],
        ),

        // Bộ lọc thời gian dạng Segmented (cuộn ngang được trên màn hẹp)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: const Color(0xFFE2E8F0),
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
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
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
                          fontWeight: _range == r ? FontWeight.w700 : FontWeight.w500,
                          color: _range == r
                              ? const Color(0xFF0F172A)
                              : const Color(0xFF64748B),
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
  }

  /// 4 Thẻ KPI chính (bấm vào để đi tới màn quản lý tương ứng)
  Widget _buildMetricCards({
    required List<Order> orders,
    required List<SellerStockItem> allProducts,
  }) {
    // 1. Doanh thu (cùng công thức màn Quản lý Doanh thu)
    num paidRevenue = 0;
    num unpaidRevenue = 0;
    int paidCount = 0;
    int unpaidCount = 0;
    for (final o in orders) {
      if (!_isValidRevenueOrder(o)) continue;
      if (_isPaidOrder(o)) {
        paidRevenue += _netRevenue(o);
        paidCount++;
      } else {
        unpaidRevenue += _netRevenue(o);
        unpaidCount++;
      }
    }

    // 2. Đơn hàng
    final totalOrders = orders.length;
    final pendingOrders = orders.where((o) => o.status == OrderStatus.pending).length;
    final canceledOrders = orders.where((o) => o.status == OrderStatus.canceled).length;
    final cancelRate = totalOrders == 0 ? 0 : (canceledOrders / totalOrders * 100).round();

    // 3. Sản phẩm
    final activeProducts = allProducts.where((p) => p.isAvailable).length;
    final hiddenProducts = allProducts.length - activeProducts;

    // 4. Cảnh báo kho
    final lowStockCount = allProducts.where((p) => p.isLowStock).length;
    final outOfStockCount = allProducts.where((p) => p.isOutOfStock).length;
    final hasStockIssue = (lowStockCount + outOfStockCount) > 0;

    final items = [
      _MetricCardData(
        title: 'Doanh Thu Đã Thu',
        value: formatPrice(paidRevenue),
        subtext: 'Chờ thu: ${formatPrice(unpaidRevenue)} · $unpaidCount đơn',
        tooltip: 'Doanh thu (đã trừ phí ship) của $paidCount đơn đã giao / đã thanh toán.\n'
            'Không tính đơn đã huỷ hoặc hoàn tiền.',
        icon: Icons.payments_rounded,
        accentColor: const Color(0xFF10B981),
        bgColor: const Color(0xFFECFDF5),
        route: '/seller/revenue',
      ),
      _MetricCardData(
        title: 'Tổng Đơn Hàng',
        value: '$totalOrders đơn',
        subtext: pendingOrders > 0
            ? '$pendingOrders đơn đang chờ duyệt'
            : 'Không có đơn chờ duyệt · Huỷ $cancelRate%',
        subtextColor: pendingOrders > 0 ? const Color(0xFFD97706) : null,
        icon: Icons.receipt_long_rounded,
        accentColor: const Color(0xFF3B82F6),
        bgColor: const Color(0xFFEFF6FF),
        route: '/seller/orders',
      ),
      _MetricCardData(
        title: 'Sản Phẩm Đang Bán',
        value: '$activeProducts SP',
        subtext: hiddenProducts > 0
            ? 'Tổng ${allProducts.length} SP · $hiddenProducts đang tạm ẩn'
            : 'Tất cả ${allProducts.length} SP đang mở bán',
        icon: Icons.inventory_2_rounded,
        accentColor: const Color(0xFF8B5CF6),
        bgColor: const Color(0xFFF5F3FF),
        route: '/seller/products',
      ),
      _MetricCardData(
        title: 'Cảnh Báo Kho',
        value: '${lowStockCount + outOfStockCount} mặt hàng',
        subtext: hasStockIssue
            ? '$outOfStockCount hết hàng · $lowStockCount sắp hết (≤ 5)'
            : 'Tồn kho ổn định',
        subtextColor: hasStockIssue ? const Color(0xFFEF4444) : const Color(0xFF10B981),
        icon: Icons.warning_amber_rounded,
        accentColor: hasStockIssue ? const Color(0xFFEF4444) : const Color(0xFF10B981),
        bgColor: hasStockIssue ? const Color(0xFFFEF2F2) : const Color(0xFFECFDF5),
        route: '/seller/inventory',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final columns = w < 520 ? 1 : (w < 900 ? 2 : 4);
        final cardWidth = (w - 12 * (columns - 1)) / columns;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: items
              .map((item) => SizedBox(width: cardWidth, child: _MetricCard(data: item)))
              .toList(),
        );
      },
    );
  }

  BoxDecoration get _cardDecoration => BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      );

  Widget _cardTitle({
    required IconData icon,
    required Color color,
    required String title,
    Widget? trailing,
  }) {
    return Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F172A),
            ),
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 8), trailing],
      ],
    );
  }

  /// Khối phân bố trạng thái đơn hàng (Fulfillment Pipeline)
  Widget _buildOrderStatusPipeline(List<Order> orders) {
    final total = orders.isEmpty ? 1 : orders.length;

    final counts = <OrderStatus, int>{for (final s in OrderStatus.values) s: 0};
    for (final o in orders) {
      counts[o.status] = (counts[o.status] ?? 0) + 1;
    }

    const statusColors = {
      OrderStatus.pending: Color(0xFFF59E0B),
      OrderStatus.confirmed: Color(0xFF3B82F6),
      OrderStatus.packing: Color(0xFF6366F1),
      OrderStatus.shipped: Color(0xFF0284C7),
      OrderStatus.delivered: Color(0xFF10B981),
      OrderStatus.completed: Color(0xFF059669),
      OrderStatus.canceled: Color(0xFFEF4444),
    };

    final successCount =
        (counts[OrderStatus.delivered] ?? 0) + (counts[OrderStatus.completed] ?? 0);
    final successRate = orders.isEmpty ? 0 : (successCount / total * 100).round();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle(
            icon: Icons.alt_route_rounded,
            color: const Color(0xFF4F46E5),
            title: 'Trạng Thái Đơn Hàng',
            trailing: Text(
              'Tổng: ${orders.length} đơn',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF64748B),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Thanh tiến trình phân đoạn màu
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
                        child: Container(color: statusColors[status]),
                      ),
                  if (orders.isEmpty)
                    Expanded(child: Container(color: const Color(0xFFE2E8F0))),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          Wrap(
            spacing: 16,
            runSpacing: 10,
            children: OrderStatus.values.map((status) {
              final count = counts[status] ?? 0;
              final percent = orders.isEmpty ? 0 : (count / total * 100).round();
              final color = statusColors[status]!;

              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    status.label,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF334155),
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
            }).toList(),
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
      ),
    );
  }

  /// Khối phân loại phương thức thanh toán (chỉ tính đơn không bị huỷ)
  Widget _buildPaymentMethodCard(List<Order> orders) {
    final validOrders = orders.where(_isValidRevenueOrder).toList();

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

    final totalOrders = validOrders.isEmpty ? 1 : validOrders.length;
    final codRatio = validOrders.isEmpty ? 0.0 : codCount / totalOrders;
    final qrRatio = validOrders.isEmpty ? 0.0 : qrCount / totalOrders;

    Widget methodTile({
      required IconData icon,
      required String label,
      required num revenue,
      required int count,
      required double ratio,
      required Color fg,
      required Color bg,
      required Color border,
    }) {
      return Container(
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
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: fg),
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
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: fg),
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
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle(
            icon: Icons.pie_chart_rounded,
            color: const Color(0xFF0284C7),
            title: 'Hình Thức Thanh Toán',
          ),
          const SizedBox(height: 4),
          const Text(
            'Không tính đơn đã huỷ / hoàn tiền',
            style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
          ),
          const SizedBox(height: 14),
          methodTile(
            icon: Icons.qr_code_2_rounded,
            label: 'Chuyển khoản VietQR',
            revenue: qrRevenue,
            count: qrCount,
            ratio: qrRatio,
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
            ratio: codRatio,
            fg: const Color(0xFF047857),
            bg: const Color(0xFFF0FDF4),
            border: const Color(0xFFBBF7D0),
          ),
        ],
      ),
    );
  }

  /// Top sản phẩm được đặt nhiều nhất (theo sản phẩm chính của đơn không huỷ)
  Widget _buildBestSellersCard(List<Order> orders) {
    final productSales = <String, int>{};
    for (final o in orders) {
      if (_isValidRevenueOrder(o) && o.firstItemName.isNotEmpty) {
        productSales[o.firstItemName] = (productSales[o.firstItemName] ?? 0) + 1;
      }
    }

    final topList = (productSales.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value)))
        .take(5)
        .toList();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle(
            icon: Icons.local_fire_department_rounded,
            color: const Color(0xFFEA580C),
            title: 'Sản Phẩm Đặt Mua Nhiều Nhất',
          ),
          const SizedBox(height: 16),
          if (topList.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'Chưa có đơn hàng nào trong khoảng thời gian này.',
                  style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: topList.length,
              separatorBuilder: (_, index) => const Divider(height: 14),
              itemBuilder: (context, idx) {
                final item = topList[idx];
                final rankColor = idx == 0
                    ? const Color(0xFFF59E0B)
                    : (idx == 1
                        ? const Color(0xFF94A3B8)
                        : (idx == 2 ? const Color(0xFFD97706) : const Color(0xFF64748B)));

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
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${item.value} đơn',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF475569),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  /// Cảnh báo tồn kho thấp (Low Stock Alert)
  Widget _buildLowStockAlertCard(List<SellerStockItem> allProducts) {
    final lowStockItems = allProducts.where((p) => p.stockAvailable <= 5).toList()
      ..sort((a, b) => a.stockAvailable.compareTo(b.stockAvailable));
    final displayItems = lowStockItems.take(5).toList();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle(
            icon: Icons.warning_amber_rounded,
            color: const Color(0xFFDC2626),
            title: 'Cảnh Báo Tồn Kho Thấp (≤ 5)',
            trailing: TextButton(
              onPressed: () => context.go('/seller/inventory'),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Xem kho →',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (displayItems.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'Tất cả mặt hàng đều có tồn kho an toàn (> 5).',
                  style: TextStyle(color: Color(0xFF10B981), fontSize: 13),
                ),
              ),
            )
          else ...[
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: displayItems.length,
              separatorBuilder: (_, index) => const Divider(height: 14),
              itemBuilder: (context, idx) {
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
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          Text(
                            'SKU: ${item.sku} · Giá: ${formatPrice(item.price)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isZero ? const Color(0xFFFEE2E2) : const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        isZero ? 'HẾT HÀNG' : 'Còn ${item.stockAvailable}',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: isZero ? const Color(0xFFDC2626) : const Color(0xFFB45309),
                        ),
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
                style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
              ),
            ],
          ],
        ],
      ),
    );
  }

  /// Danh sách đơn hàng đang chờ xử lý (chưa giao xong và chưa huỷ)
  Widget _buildPendingOrdersCard(List<Order> allOrders) {
    const activeStatuses = {
      OrderStatus.pending,
      OrderStatus.confirmed,
      OrderStatus.packing,
      OrderStatus.shipped,
    };
    final activeOrders = allOrders.where((o) => activeStatuses.contains(o.status)).toList();
    final recent = activeOrders.take(6).toList();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle(
            icon: Icons.schedule_rounded,
            color: const Color(0xFF4F46E5),
            title: 'Đơn Hàng Đang Chờ Xử Lý (${activeOrders.length})',
            trailing: TextButton(
              onPressed: () => context.go('/seller/orders'),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Xem tất cả →',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (recent.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: Text(
                  'Không có đơn hàng nào cần xử lý. 🎉',
                  style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: recent.length,
              separatorBuilder: (_, index) => const Divider(height: 16),
              itemBuilder: (context, idx) {
                final order = recent[idx];
                return InkWell(
                  onTap: () => context.go('/seller/orders'),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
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
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                  _StatusChip(status: order.status),
                                  if (order.awaitingTransfer)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFF7ED),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: const Text(
                                        'Chờ xác nhận CK',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFFC2410C),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${order.shipping.receiverName} (${order.shipping.phone}) · ${order.firstItemName.isNotEmpty ? order.firstItemName : '${order.itemCount} món'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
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
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            Text(
                              order.createdAt != null ? formatDateTime(order.createdAt!) : '',
                              style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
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
      ),
    );
  }
}

/// Biểu đồ cột doanh thu theo thời gian (đã thu + chờ thu, xếp chồng).
/// - Hôm nay / 7 ngày qua: 7 cột theo ngày
/// - 30 ngày qua: 30 cột theo ngày
/// - Toàn thời gian: 12 cột theo tháng
class _RevenueChartCard extends StatelessWidget {
  const _RevenueChartCard({required this.orders, required this.range});

  final List<Order> orders;
  final _DashboardRange range;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = _startOfDay(now);
    final byMonth = range == _DashboardRange.allTime;
    final bucketCount = byMonth ? 12 : (range == _DashboardRange.last30Days ? 30 : 7);

    // Khởi tạo các mốc thời gian (bucket)
    final buckets = <DateTime>[
      for (int i = bucketCount - 1; i >= 0; i--)
        byMonth ? DateTime(now.year, now.month - i) : today.subtract(Duration(days: i)),
    ];
    final paid = List<num>.filled(bucketCount, 0);
    final unpaid = List<num>.filled(bucketCount, 0);

    for (final o in orders) {
      if (!_isValidRevenueOrder(o) || o.createdAt == null) continue;
      final c = o.createdAt!;
      final key = byMonth ? DateTime(c.year, c.month) : _startOfDay(c);
      final idx = buckets.indexOf(key);
      if (idx < 0) continue;
      if (_isPaidOrder(o)) {
        paid[idx] += _netRevenue(o);
      } else {
        unpaid[idx] += _netRevenue(o);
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
    String labelOf(DateTime d) =>
        byMonth ? '${two(d.month)}/${d.year % 100}' : '${two(d.day)}/${two(d.month)}';
    // Với 30 cột chỉ hiện nhãn cách quãng để không bị chồng chữ
    final labelStep = bucketCount > 12 ? 5 : 1;

    const paidColor = Color(0xFF10B981);
    const unpaidColor = Color(0xFFFBBF24);
    const chartHeight = 170.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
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
                  const Icon(Icons.bar_chart_rounded, color: Color(0xFF2563EB), size: 20),
                  const SizedBox(width: 8),
                  Text(
                    byMonth
                        ? 'Doanh Thu 12 Tháng Gần Nhất'
                        : 'Doanh Thu $bucketCount Ngày Gần Nhất',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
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
                  style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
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
                        message: '${byMonth ? 'Tháng' : 'Ngày'} ${labelOf(buckets[i])}\n'
                            'Đã thu: ${formatPrice(paid[i])}\n'
                            'Chờ thu: ${formatPrice(unpaid[i])}',
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: bucketCount > 12 ? 1.5 : 6),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              ClipRRect(
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      height: chartHeight * (unpaid[i] / maxValue),
                                      color: unpaidColor,
                                    ),
                                    Container(
                                      height: chartHeight * (paid[i] / maxValue),
                                      color: paidColor,
                                    ),
                                  ],
                                ),
                              ),
                              if (paid[i] + unpaid[i] == 0)
                                Container(height: 2, color: const Color(0xFFE2E8F0)),
                              const SizedBox(height: 6),
                              SizedBox(
                                height: 14,
                                child: (i % labelStep == 0 || i == bucketCount - 1)
                                    ? FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          labelOf(buckets[i]),
                                          style: const TextStyle(
                                            fontSize: 10.5,
                                            color: Color(0xFF64748B),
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
              style: TextStyle(fontSize: 11.5, color: Color(0xFF94A3B8)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _legend(Color color, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 6),
        Text(
          text,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF334155),
          ),
        ),
      ],
    );
  }
}

/// Dữ liệu thẻ KPI
class _MetricCardData {
  const _MetricCardData({
    required this.title,
    required this.value,
    required this.subtext,
    this.subtextColor,
    this.tooltip,
    this.route,
    required this.icon,
    required this.accentColor,
    required this.bgColor,
  });

  final String title;
  final String value;
  final String subtext;
  final Color? subtextColor;
  final String? tooltip;
  final String? route;
  final IconData icon;
  final Color accentColor;
  final Color bgColor;
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.data});

  final _MetricCardData data;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        data.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ),
                    if (data.tooltip != null) ...[
                      const SizedBox(width: 4),
                      Tooltip(
                        message: data.tooltip!,
                        triggerMode: TooltipTriggerMode.tap,
                        child: const Icon(
                          Icons.help_outline_rounded,
                          size: 15,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: data.bgColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(data.icon, color: data.accentColor, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              data.value,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
                letterSpacing: -0.5,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            data.subtext,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: data.subtextColor ?? const Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );

    if (data.route == null) return card;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => context.go(data.route!),
        child: card,
      ),
    );
  }
}

/// Chip trạng thái đơn hàng nhỏ gọn
class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    switch (status) {
      case OrderStatus.pending:
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFFB45309);
        break;
      case OrderStatus.confirmed:
        bg = const Color(0xFFDBEAFE);
        fg = const Color(0xFF1D4ED8);
        break;
      case OrderStatus.packing:
        bg = const Color(0xFFEDE9FE);
        fg = const Color(0xFF6D28D9);
        break;
      case OrderStatus.shipped:
        bg = const Color(0xFFE0F2FE);
        fg = const Color(0xFF0369A1);
        break;
      case OrderStatus.delivered:
      case OrderStatus.completed:
        bg = const Color(0xFFD1FAE5);
        fg = const Color(0xFF047857);
        break;
      case OrderStatus.canceled:
        bg = const Color(0xFFFEE2E2);
        fg = const Color(0xFFB91C1C);
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        status.label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}
