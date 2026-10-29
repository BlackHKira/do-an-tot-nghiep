// lib/features/admin/admin_dashboard_screen.dart
// Màn hình Bảng điều khiển & Thống kê kinh doanh / hệ thống (Admin & Seller Dashboard).
// Phục vụ đặc tả §6.1 & Checklist GĐ 2.4:
// - Thống kê doanh thu theo thời gian, số lượng đơn hàng theo trạng thái
// - Thống kê tỷ lệ hoàn tất đơn, phương thức thanh toán COD vs VietQR
// - Top sản phẩm bán chạy và cảnh báo tồn kho thấp cần nhập hàng
// - Danh sách đơn hàng mới nhất cần xử lý realtime

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../models/order.dart';
import '../../models/user_profile.dart';
import '../../repositories/admin_repository.dart';
import '../../repositories/seller_repository.dart';
import '../seller/seller_providers.dart';

/// Provider danh sách người dùng cho thống kê
final _dashboardUsersProvider = StreamProvider<List<UserProfile>>((ref) {
  return ref.watch(adminRepositoryProvider).allUsersStream();
});

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  // Bộ lọc thời gian: 0: Tất cả, 1: Hôm nay, 2: 7 ngày qua, 3: 30 ngày qua
  int _timeFilterIndex = 0;

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(sellerOrdersStreamProvider);
    final productsAsync = ref.watch(sellerProductsStreamProvider);
    final usersAsync = ref.watch(_dashboardUsersProvider);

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
          final allUsers = usersAsync.value ?? const <UserProfile>[];

          // Lọc đơn theo thời gian đã chọn
          final now = DateTime.now();
          final filteredOrders = allOrders.where((order) {
            if (_timeFilterIndex == 0) return true;
            if (order.createdAt == null) return false;
            final diff = now.difference(order.createdAt!);
            if (_timeFilterIndex == 1) {
              return diff.inHours < 24 && order.createdAt!.day == now.day;
            }
            if (_timeFilterIndex == 2) {
              return diff.inDays <= 7;
            }
            if (_timeFilterIndex == 3) {
              return diff.inDays <= 30;
            }
            return true;
          }).toList();

          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              // Header & Time Range Selector
              _buildHeader(context),
              const SizedBox(height: 20),

              // KPI Metric Cards
              _buildMetricCards(
                orders: filteredOrders,
                allProducts: allProducts,
                allUsers: allUsers,
              ),
              const SizedBox(height: 24),

              // Order Status Pipeline & Payment Breakdown
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: _buildOrderStatusPipeline(filteredOrders),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    flex: 2,
                    child: _buildPaymentMethodCard(filteredOrders),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // 2 Cột: Top sản phẩm bán chạy & Cảnh báo tồn kho thấp
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _buildBestSellersCard(filteredOrders, allProducts),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: _buildLowStockAlertCard(allProducts),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Danh sách đơn hàng mới nhất
              _buildRecentOrdersCard(context, filteredOrders),
            ],
          );
        },
      ),
    );
  }

  /// Tiêu đề Dashboard và bộ lọc thời gian
  Widget _buildHeader(BuildContext context) {
    const filterLabels = ['Toàn thời gian', 'Hôm nay', '7 ngày qua', '30 ngày qua'];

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
                const Text(
                  'Tổng Quan & Thống Kê',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Báo cáo doanh thu, tình hình vận hành đơn hàng, luân chuyển kho và chỉ số kinh doanh realtime.',
              style: TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
            ),
          ],
        ),

        // Bộ lọc thời gian Segmented
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: const Color(0xFFE2E8F0),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int i = 0; i < filterLabels.length; i++)
                InkWell(
                  onTap: () => setState(() => _timeFilterIndex = i),
                  borderRadius: BorderRadius.circular(7),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: _timeFilterIndex == i ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(7),
                      boxShadow: _timeFilterIndex == i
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
                      filterLabels[i],
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight:
                            _timeFilterIndex == i ? FontWeight.w700 : FontWeight.w500,
                        color: _timeFilterIndex == i
                            ? const Color(0xFF0F172A)
                            : const Color(0xFF64748B),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// 4 Thẻ KPI chính
  Widget _buildMetricCards({
    required List<Order> orders,
    required List<SellerStockItem> allProducts,
    required List<UserProfile> allUsers,
  }) {
    // 1. Doanh thu: chỉ tính đơn completed hoặc delivered hoặc đã paid
    final revenueOrders = orders.where((o) =>
        o.status == OrderStatus.completed ||
        o.status == OrderStatus.delivered ||
        o.paymentStatus == PaymentStatus.paid);
    final totalRevenue = revenueOrders.fold<num>(0, (sum, o) => sum + o.total);

    // 2. Đơn hàng
    final totalOrders = orders.length;
    final pendingOrders = orders.where((o) => o.status == OrderStatus.pending).length;

    // 3. Sản phẩm
    final activeProducts = allProducts.where((p) => p.isAvailable).length;

    // 4. Cảnh báo kho
    final lowStockCount =
        allProducts.where((p) => p.stockAvailable <= 5 && p.stockAvailable > 0).length;
    final outOfStockCount = allProducts.where((p) => p.stockAvailable == 0).length;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 900;
        final cardWidth = isNarrow
            ? (constraints.maxWidth - 12) / 2
            : (constraints.maxWidth - 36) / 4;

        final items = [
          _MetricCardData(
            title: 'Doanh Thu Hợp Lệ',
            value: formatPrice(totalRevenue),
            subtext: '${revenueOrders.length} đơn đã giao / thanh toán',
            icon: Icons.payments_rounded,
            accentColor: const Color(0xFF10B981),
            bgColor: const Color(0xFFECFDF5),
          ),
          _MetricCardData(
            title: 'Tổng Đơn Hàng',
            value: '$totalOrders đơn',
            subtext: pendingOrders > 0
                ? '$pendingOrders đơn chờ duyệt ngay'
                : 'Đã xử lý hết đơn mới',
            subtextColor: pendingOrders > 0 ? const Color(0xFFD97706) : null,
            icon: Icons.receipt_long_rounded,
            accentColor: const Color(0xFF3B82F6),
            bgColor: const Color(0xFFEFF6FF),
          ),
          _MetricCardData(
            title: 'Sản Phẩm Đang Bán',
            value: '${allProducts.length} SP',
            subtext: '$activeProducts sản phẩm đang bật bán',
            icon: Icons.inventory_2_rounded,
            accentColor: const Color(0xFF8B5CF6),
            bgColor: const Color(0xFFF5F3FF),
          ),
          _MetricCardData(
            title: 'Cảnh Báo Kho',
            value: '${lowStockCount + outOfStockCount} mặt hàng',
            subtext: outOfStockCount > 0
                ? '$outOfStockCount hết hàng, $lowStockCount sắp hết'
                : (lowStockCount > 0
                    ? '$lowStockCount mặt hàng tồn ≤ 5'
                    : 'Tồn kho ổn định'),
            subtextColor: (lowStockCount + outOfStockCount) > 0
                ? const Color(0xFFEF4444)
                : const Color(0xFF10B981),
            icon: Icons.warning_amber_rounded,
            accentColor: (lowStockCount + outOfStockCount) > 0
                ? const Color(0xFFEF4444)
                : const Color(0xFF10B981),
            bgColor: (lowStockCount + outOfStockCount) > 0
                ? const Color(0xFFFEF2F2)
                : const Color(0xFFECFDF5),
          ),
        ];

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: items
              .map(
                (item) => SizedBox(
                  width: cardWidth,
                  child: _MetricCard(data: item),
                ),
              )
              .toList(),
        );
      },
    );
  }

  /// Khối phân bố trạng thái đơn hàng (Fulfillment Pipeline)
  Widget _buildOrderStatusPipeline(List<Order> orders) {
    final total = orders.isEmpty ? 1 : orders.length;

    final counts = <OrderStatus, int>{
      for (final s in OrderStatus.values) s: 0,
    };
    for (final o in orders) {
      counts[o.status] = (counts[o.status] ?? 0) + 1;
    }

    final statusColors = {
      OrderStatus.pending: const Color(0xFFF59E0B),
      OrderStatus.confirmed: const Color(0xFF3B82F6),
      OrderStatus.packing: const Color(0xFF6366F1),
      OrderStatus.shipped: const Color(0xFF0284C7),
      OrderStatus.delivered: const Color(0xFF10B981),
      OrderStatus.completed: const Color(0xFF059669),
      OrderStatus.canceled: const Color(0xFFEF4444),
    };

    return Container(
      padding: const EdgeInsets.all(20),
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
              const Icon(Icons.alt_route_rounded, color: Color(0xFF4F46E5), size: 20),
              const SizedBox(width: 8),
              const Text(
                'Quy Trình Xử Lý Đơn Hàng (6 Bước + Hủy)',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
              const Spacer(),
              Text(
                'Tổng: ${orders.length} đơn',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Thanh tiến trình phân đoạn màu đa sắc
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
                        child: Container(
                          color: statusColors[status],
                        ),
                      ),
                  if (orders.isEmpty)
                    Expanded(
                      child: Container(color: const Color(0xFFE2E8F0)),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Danh sách chi tiết từng trạng thái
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
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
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
        ],
      ),
    );
  }

  /// Khối phân loại phương thức thanh toán (COD vs VietQR)
  Widget _buildPaymentMethodCard(List<Order> orders) {
    int codCount = 0;
    int qrCount = 0;
    num codRevenue = 0;
    num qrRevenue = 0;

    for (final o in orders) {
      if (o.paymentMethod == PaymentMethod.bankTransfer) {
        qrCount++;
        qrRevenue += o.total;
      } else {
        codCount++;
        codRevenue += o.total;
      }
    }

    final totalOrders = orders.isEmpty ? 1 : orders.length;
    final codPercent = (codCount / totalOrders * 100).round();
    final qrPercent = (qrCount / totalOrders * 100).round();

    return Container(
      padding: const EdgeInsets.all(20),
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
          const Row(
            children: [
              Icon(Icons.pie_chart_rounded, color: Color(0xFF0284C7), size: 20),
              SizedBox(width: 8),
              Text(
                'Hình Thức Thanh Toán',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // VietQR
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: Row(
              children: [
                const Icon(Icons.qr_code_2_rounded, color: Color(0xFF2563EB), size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Chuyển khoản VietQR',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E3A8A),
                        ),
                      ),
                      Text(
                        formatPrice(qrRevenue),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF3B82F6),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '$qrCount đơn ($qrPercent%)',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E3A8A),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // COD
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFBBF7D0)),
            ),
            child: Row(
              children: [
                const Icon(Icons.local_shipping_rounded,
                    color: Color(0xFF059669), size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Tiền mặt khi nhận (COD)',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF064E3B),
                        ),
                      ),
                      Text(
                        formatPrice(codRevenue),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF10B981),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '$codCount đơn ($codPercent%)',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF064E3B),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Top sản phẩm được mua nhiều nhất
  Widget _buildBestSellersCard(
    List<Order> orders,
    List<SellerStockItem> allProducts,
  ) {
    // Tổng hợp số lượng mua theo tên sản phẩm từ firstItemName và itemCount
    final productSales = <String, int>{};
    for (final o in orders) {
      if (o.status != OrderStatus.canceled && o.firstItemName.isNotEmpty) {
        productSales[o.firstItemName] =
            (productSales[o.firstItemName] ?? 0) + (o.itemCount > 0 ? o.itemCount : 1);
      }
    }

    final sortedItems = productSales.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topList = sortedItems.take(5).toList();

    return Container(
      padding: const EdgeInsets.all(20),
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
          const Row(
            children: [
              Icon(Icons.local_fire_department_rounded,
                  color: Color(0xFFEA580C), size: 20),
              SizedBox(width: 8),
              Text(
                'Sản Phẩm Đặt Mua Nhiều Nhất',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
            ],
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
                        '${item.value} lượt đặt',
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
              const Icon(Icons.warning_amber_rounded,
                  color: Color(0xFFDC2626), size: 20),
              const SizedBox(width: 8),
              const Text(
                'Cảnh Báo Tồn Kho Thấp (≤ 5)',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => context.go('/seller/inventory'),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Xem tất cả kho →',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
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
          else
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
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isZero
                            ? const Color(0xFFFEE2E2)
                            : const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        isZero ? 'HẾT HÀNG (0)' : 'Còn ${item.stockAvailable}',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: isZero
                              ? const Color(0xFFDC2626)
                              : const Color(0xFFB45309),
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

  /// Danh sách đơn hàng mới nhất
  Widget _buildRecentOrdersCard(BuildContext context, List<Order> orders) {
    final recent = orders.take(6).toList();

    return Container(
      padding: const EdgeInsets.all(20),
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
              const Icon(Icons.schedule_rounded, color: Color(0xFF4F46E5), size: 20),
              const SizedBox(width: 8),
              const Text(
                'Đơn Hàng Gần Đây Cần Xử Lý',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => context.go('/seller/orders'),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Xem toàn bộ đơn hàng →',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (recent.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: Text(
                  'Chưa có đơn hàng nào trong hệ thống.',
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
                              Row(
                                children: [
                                  Text(
                                    order.shortCode,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  _StatusChip(status: order.status),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${order.shipping.receiverName} (${order.shipping.phone}) · ${order.firstItemName.isNotEmpty ? order.firstItemName : '${order.itemCount} món'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF64748B),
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
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            Text(
                              order.createdAt != null
                                  ? formatDateTime(order.createdAt!)
                                  : '',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF94A3B8),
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
      ),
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
    required this.icon,
    required this.accentColor,
    required this.bgColor,
  });

  final String title;
  final String value;
  final String subtext;
  final Color? subtextColor;
  final IconData icon;
  final Color accentColor;
  final Color bgColor;
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.data});

  final _MetricCardData data;

  @override
  Widget build(BuildContext context) {
    return Container(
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                data.title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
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
          Text(
            data.value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
              letterSpacing: -0.5,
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
