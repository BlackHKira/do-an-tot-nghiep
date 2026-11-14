// lib/features/orders/orders_screen.dart
// Màn hình Danh sách Đơn hàng của tôi — tab trạng thái, tóm tắt đơn và chi tiết.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/order.dart';
import '../shell/customer_ui.dart';
import '../shell/web_footer.dart';
import 'order_providers.dart';

const _kOrderTabs = <(String, Set<OrderStatus>?)>[
  ('Tất cả', null),
  ('Chờ xác nhận', {OrderStatus.pending}),
  ('Đang chuẩn bị', {OrderStatus.confirmed, OrderStatus.packing}),
  ('Đang giao', {OrderStatus.shipped}),
  ('Đã giao', {OrderStatus.delivered, OrderStatus.completed}),
  ('Đã huỷ', {OrderStatus.canceled}),
];

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController =
      TabController(length: _kOrderTabs.length, vsync: this);

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  List<Order> _filterOrders(List<Order> orders, int tabIndex) {
    final allowed = _kOrderTabs[tabIndex].$2;
    return allowed == null
        ? orders
        : orders.where((o) => allowed.contains(o.status)).toList();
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
          labelColor: AppColors.brand600,
          unselectedLabelColor: AppColors.ink3,
          indicatorColor: AppColors.brand600,
          indicatorWeight: 3,
          tabs: [for (final (label, _) in _kOrderTabs) Tab(text: label)],
          onTap: (_) => setState(() {}),
        ),
      ),
      body: myOrdersAsync.when(
        loading: () => const AppLoadingState(),
        error: (e, _) => AppErrorState(message: 'Lỗi tải danh sách đơn hàng: $e'),
        data: (allOrders) {
          final filtered = _filterOrders(allOrders, _tabController.index);

          return ListView(
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 20),
                    child: filtered.isEmpty
                        ? AppEmptyState(
                            icon: Icons.receipt_long_outlined,
                            title: _tabController.index == 0
                                ? 'Bạn chưa có đơn hàng nào'
                                : 'Không có đơn hàng nào trong mục này',
                            subtitle:
                                'Hãy dạo một vòng cửa hàng và chọn những món đồ điện tử ưng ý nhé!',
                            action: ElevatedButton(
                              onPressed: () => context.go('/'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.brand600,
                                foregroundColor: Colors.white,
                              ),
                              child: const Text('Khám phá sản phẩm ngay'),
                            ),
                          )
                        : Column(
                            children: [
                              for (final order in filtered)
                                _OrderCard(order: order),
                            ],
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
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final statusColor = orderStatusColor(order.status);

    return CustomerCard(
      margin: const EdgeInsets.only(bottom: 16),
      padding: EdgeInsets.zero,
      boxShadow: const [
        BoxShadow(color: Color(0x04000000), blurRadius: 8, offset: Offset(0, 2)),
      ],
      child: InkWell(
        onTap: () => context.push('/order/${order.id}'),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.local_shipping_outlined,
                          size: 18, color: AppColors.ink3),
                      const SizedBox(width: 6),
                      Text(
                        order.shortCode,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                          color: AppColors.ink1,
                        ),
                      ),
                      if (order.createdAt != null) ...[
                        const SizedBox(width: 8),
                        Text(
                          '• ${formatDateTime(order.createdAt!)}',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.ink4),
                        ),
                      ],
                    ],
                  ),
                  CustomerBadge(
                    label: order.status.label,
                    bgColor: statusColor.withValues(alpha: 0.12),
                    fgColor: statusColor,
                    borderColor: statusColor.withValues(alpha: 0.3),
                    fontSize: 12,
                    radius: 12,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                  ),
                ],
              ),
              const Divider(height: 20),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.bg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.inventory_2_outlined,
                        color: AppColors.ink3),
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
                            color: AppColors.ink1,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          order.itemCount > 1
                              ? 'Tổng cộng ${order.itemCount} sản phẩm'
                              : '1 sản phẩm',
                          style: const TextStyle(
                              fontSize: 12.5, color: AppColors.ink3),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text('Tổng thanh toán: ',
                                style: TextStyle(
                                    fontSize: 13, color: AppColors.ink3)),
                            Text(
                              formatPrice(order.total),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.errDark,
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
                            const Text(' • ',
                                style: TextStyle(color: AppColors.ink4)),
                            Text(
                              order.paymentStatus.label,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: order.paymentStatus == PaymentStatus.paid
                                    ? AppColors.ok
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
                      onPressed: () =>
                          context.push('/qr?orderId=${order.id}'),
                      icon: const Icon(Icons.qr_code, size: 16),
                      label: const Text('Mã QR'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.brand600,
                        side: const BorderSide(color: AppColors.brand600),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  ElevatedButton(
                    onPressed: () => context.push('/order/${order.id}'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.bg,
                      foregroundColor: AppColors.ink1,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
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
}
