// lib/features/orders/orders_screen.dart
// Màn hình Danh sách Đơn hàng của tôi — Phân loại tab trạng thái đơn,
// hiển thị card tóm tắt đơn, tình trạng thanh toán và điều hướng chi tiết.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/order.dart';
import '../shell/web_footer.dart';
import 'order_providers.dart';

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  final _tabs = const [
    Tab(text: 'Tất cả'),
    Tab(text: 'Chờ xác nhận'),
    Tab(text: 'Đang chuẩn bị'),
    Tab(text: 'Đang giao'),
    Tab(text: 'Đã giao'),
    Tab(text: 'Đã huỷ'),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  List<Order> _filterOrders(List<Order> orders, int tabIndex) {
    switch (tabIndex) {
      case 1: // Chờ xác nhận
        return orders.where((o) => o.status == OrderStatus.pending).toList();
      case 2: // Đang chuẩn bị (confirmed, packing)
        return orders
            .where((o) =>
                o.status == OrderStatus.confirmed ||
                o.status == OrderStatus.packing)
            .toList();
      case 3: // Đang giao
        return orders.where((o) => o.status == OrderStatus.shipped).toList();
      case 4: // Đã giao / Hoàn tất
        return orders
            .where((o) =>
                o.status == OrderStatus.delivered ||
                o.status == OrderStatus.completed)
            .toList();
      case 5: // Đã huỷ
        return orders.where((o) => o.status == OrderStatus.canceled).toList();
      case 0:
      default:
        return orders;
    }
  }

  @override
  Widget build(BuildContext context) {
    final myOrdersAsync = ref.watch(myOrdersProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Đơn hàng của tôi'),
        elevation: 0.5,
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: AppTheme.primaryColor,
          unselectedLabelColor: const Color(0xFF64748B),
          indicatorColor: AppTheme.primaryColor,
          indicatorWeight: 3,
          tabs: _tabs,
          onTap: (_) => setState(() {}),
        ),
      ),
      body: myOrdersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Lỗi tải danh sách đơn hàng: $e',
              style: const TextStyle(color: Color(0xFFB91C1C)),
            ),
          ),
        ),
        data: (allOrders) {
          final filtered = _filterOrders(allOrders, _tabController.index);

          return ListView(
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                    child: filtered.isEmpty
                        ? _buildEmptyState(context, _tabController.index)
                        : Column(
                            children: filtered
                                .map((order) => _buildOrderCard(context, order))
                                .toList(),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 40),
              const WebFooter(),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, int tabIndex) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 20),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.receipt_long_outlined, size: 64, color: Color(0xFFCBD5E1)),
          const SizedBox(height: 16),
          Text(
            tabIndex == 0
                ? 'Bạn chưa có đơn hàng nào'
                : 'Không có đơn hàng nào trong mục này',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Color(0xFF334155),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Hãy dạo một vòng cửa hàng và chọn những món đồ điện tử ưng ý nhé!',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () => context.go('/'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Khám phá sản phẩm ngay'),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderCard(BuildContext context, Order order) {
    final statusColor = _getStatusColor(order.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x04000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        onTap: () => context.push('/order/${order.id}'),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Mã đơn + Ngày + Badge trạng thái
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.local_shipping_outlined, size: 18, color: Color(0xFF64748B)),
                      const SizedBox(width: 6),
                      Text(
                        order.shortCode,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      if (order.createdAt != null) ...[
                        const SizedBox(width: 8),
                        Text(
                          '• ${formatDateTime(order.createdAt!)}',
                          style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                        ),
                      ],
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: statusColor.withOpacity(0.3)),
                    ),
                    child: Text(
                      order.status.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 20),
              // Body: Tóm tắt sản phẩm
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.inventory_2_outlined, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          order.firstItemName.isNotEmpty
                              ? order.firstItemName
                              : 'Đơn hàng đồ điện tử',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          order.itemCount > 1
                              ? 'Tổng cộng ${order.itemCount} sản phẩm'
                              : '1 sản phẩm',
                          style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 20),
              // Footer: Tổng tiền + Phương thức thanh toán + Buttons
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'Tổng thanh toán: ',
                              style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                            ),
                            Text(
                              formatPrice(order.total),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFFB91C1C),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Text(
                              order.paymentMethod == PaymentMethod.bankTransfer
                                  ? 'VietQR'
                                  : 'COD',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF475569),
                              ),
                            ),
                            const Text(' • ', style: TextStyle(color: Color(0xFF94A3B8))),
                            Text(
                              order.paymentStatus.label,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: order.paymentStatus == PaymentStatus.paid
                                    ? const Color(0xFF16A34A)
                                    : const Color(0xFFEA580C),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (order.awaitingTransfer) ...[
                    OutlinedButton.icon(
                      onPressed: () => context.push('/qr?orderId=${order.id}'),
                      icon: const Icon(Icons.qr_code, size: 16),
                      label: const Text('Mã QR'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primaryColor,
                        side: const BorderSide(color: AppTheme.primaryColor),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  ElevatedButton(
                    onPressed: () => context.push('/order/${order.id}'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF1F5F9),
                      foregroundColor: const Color(0xFF0F172A),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    ),
                    child: const Text('Xem chi tiết'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getStatusColor(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return const Color(0xFFEA580C); // Cam
      case OrderStatus.confirmed:
      case OrderStatus.packing:
        return const Color(0xFF0284C7); // Xanh dương
      case OrderStatus.shipped:
        return const Color(0xFF7C3AED); // Tím
      case OrderStatus.delivered:
      case OrderStatus.completed:
        return const Color(0xFF16A34A); // Xanh lá
      case OrderStatus.canceled:
        return const Color(0xFF94A3B8); // Xám
    }
  }
}
