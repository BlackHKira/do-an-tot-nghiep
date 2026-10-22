// lib/features/seller/seller_orders_screen.dart
// Màn hình Quản lý Đơn hàng cho Người bán (Seller).

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/firebase_providers.dart';
import '../../core/theme.dart';
import '../../models/order.dart';
import 'seller_providers.dart';

class SellerOrdersScreen extends ConsumerWidget {
  const SellerOrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filteredOrdersAsync = ref.watch(filteredSellerOrdersProvider);
    final allOrdersAsync = ref.watch(sellerOrdersStreamProvider);
    final selectedFilter = ref.watch(sellerOrderFilterStatusProvider);
    final currentQuery = ref.watch(sellerOrderSearchQueryProvider);

    final currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: CustomScrollView(
        slivers: [
          // Top Header & Stats
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Quản lý Đơn hàng',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Duyệt đơn, trừ tồn kho tự động, xác nhận thanh toán và theo dõi vận chuyển.',
                    style: TextStyle(fontSize: 14, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 20),

                  // Quick Stats Row
                  allOrdersAsync.when(
                    data: (allOrders) => _buildStatsRow(allOrders),
                    loading: () => const SizedBox(height: 60),
                    error: (_, __) => const SizedBox.shrink(),
                  ),

                  const SizedBox(height: 20),

                  // Search Bar & Filter Tabs
                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextField(
                            decoration: InputDecoration(
                              hintText: 'Tìm theo mã đơn, tên khách hàng, số điện thoại...',
                              prefixIcon: const Icon(Icons.search, color: Color(0xFF64748B)),
                              suffixIcon: currentQuery.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.clear, size: 18),
                                      onPressed: () => ref
                                          .read(sellerOrderSearchQueryProvider.notifier)
                                          .state = '',
                                    )
                                  : null,
                              isDense: true,
                              filled: true,
                              fillColor: const Color(0xFFF1F5F9),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A)),
                            onChanged: (val) => ref
                                .read(sellerOrderSearchQueryProvider.notifier)
                                .state = val,
                          ),
                          const SizedBox(height: 12),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                _filterChip(
                                  label: 'Tất cả',
                                  isSelected: selectedFilter == null,
                                  onTap: () => ref
                                      .read(sellerOrderFilterStatusProvider.notifier)
                                      .state = null,
                                ),
                                const SizedBox(width: 8),
                                _filterChip(
                                  label: 'Chờ duyệt',
                                  badgeColor: const Color(0xFFF59E0B),
                                  isSelected: selectedFilter == OrderStatus.pending,
                                  onTap: () => ref
                                      .read(sellerOrderFilterStatusProvider.notifier)
                                      .state = OrderStatus.pending,
                                ),
                                const SizedBox(width: 8),
                                _filterChip(
                                  label: 'Đã duyệt',
                                  badgeColor: const Color(0xFF3B82F6),
                                  isSelected: selectedFilter == OrderStatus.confirmed,
                                  onTap: () => ref
                                      .read(sellerOrderFilterStatusProvider.notifier)
                                      .state = OrderStatus.confirmed,
                                ),
                                const SizedBox(width: 8),
                                _filterChip(
                                  label: 'Đang đóng gói',
                                  badgeColor: const Color(0xFF8B5CF6),
                                  isSelected: selectedFilter == OrderStatus.packing,
                                  onTap: () => ref
                                      .read(sellerOrderFilterStatusProvider.notifier)
                                      .state = OrderStatus.packing,
                                ),
                                const SizedBox(width: 8),
                                _filterChip(
                                  label: 'Đang giao',
                                  badgeColor: const Color(0xFF06B6D4),
                                  isSelected: selectedFilter == OrderStatus.shipped,
                                  onTap: () => ref
                                      .read(sellerOrderFilterStatusProvider.notifier)
                                      .state = OrderStatus.shipped,
                                ),
                                const SizedBox(width: 8),
                                _filterChip(
                                  label: 'Giao thành công',
                                  badgeColor: const Color(0xFF10B981),
                                  isSelected: selectedFilter == OrderStatus.delivered,
                                  onTap: () => ref
                                      .read(sellerOrderFilterStatusProvider.notifier)
                                      .state = OrderStatus.delivered,
                                ),
                                const SizedBox(width: 8),
                                _filterChip(
                                  label: 'Đã huỷ',
                                  badgeColor: const Color(0xFFEF4444),
                                  isSelected: selectedFilter == OrderStatus.canceled,
                                  onTap: () => ref
                                      .read(sellerOrderFilterStatusProvider.notifier)
                                      .state = OrderStatus.canceled,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Orders List
          filteredOrdersAsync.when(
            loading: () => const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (err, _) => SliverFillRemaining(
              child: Center(
                child: Text('Lỗi tải danh sách đơn: $err',
                    style: const TextStyle(color: Color(0xFFEF4444))),
              ),
            ),
            data: (orders) {
              if (orders.isEmpty) {
                return const SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.inbox_rounded, size: 56, color: Color(0xFF94A3B8)),
                        SizedBox(height: 12),
                        Text(
                          'Không tìm thấy đơn hàng nào phù hợp',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final order = orders[index];
                      return _SellerOrderCard(
                        order: order,
                        currencyFormat: currencyFormat,
                      );
                    },
                    childCount: orders.length,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow(List<Order> orders) {
    final pendingCount = orders.where((o) => o.status == OrderStatus.pending).length;
    final confirmedCount = orders.where((o) => o.status == OrderStatus.confirmed).length;
    final shippingCount =
        orders.where((o) => o.status == OrderStatus.shipped || o.status == OrderStatus.packing).length;
    final completedCount = orders.where((o) => o.status == OrderStatus.delivered).length;

    return Row(
      children: [
        Expanded(
          child: _statItem(
            'Chờ duyệt',
            pendingCount.toString(),
            const Color(0xFFFEF3C7),
            const Color(0xFFD97706),
            Icons.hourglass_top_rounded,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _statItem(
            'Đã duyệt',
            confirmedCount.toString(),
            const Color(0xFFDBEAFE),
            const Color(0xFF2563EB),
            Icons.check_circle_outline_rounded,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _statItem(
            'Đang giao',
            shippingCount.toString(),
            const Color(0xFFE0E7FF),
            const Color(0xFF4F46E5),
            Icons.local_shipping_outlined,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _statItem(
            'Thành công',
            completedCount.toString(),
            const Color(0xFFD1FAE5),
            const Color(0xFF059669),
            Icons.done_all_rounded,
          ),
        ),
      ],
    );
  }

  Widget _statItem(String title, String count, Color bg, Color text, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: text, size: 26),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                count,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: text,
                ),
              ),
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: text.withOpacity(0.85),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _filterChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    Color? badgeColor,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (badgeColor != null) ...[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: badgeColor, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? Colors.white : const Color(0xFF475569),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SellerOrderCard extends ConsumerStatefulWidget {
  const _SellerOrderCard({
    required this.order,
    required this.currencyFormat,
  });

  final Order order;
  final NumberFormat currencyFormat;

  @override
  ConsumerState<_SellerOrderCard> createState() => _SellerOrderCardState();
}

class _SellerOrderCardState extends ConsumerState<_SellerOrderCard> {
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final staffUid = ref.watch(firebaseAuthProvider).currentUser?.uid ?? '';
    final sellerRepo = ref.watch(sellerRepositoryProvider);

    final statusColor = _statusColor(order.status);
    final isVietQrUnpaid =
        order.paymentMethod == PaymentMethod.bankTransfer &&
        order.paymentStatus != PaymentStatus.paid;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Order Code & Status Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Đơn: ${order.shortCode}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  order.createdAt != null
                      ? DateFormat('dd/MM/yyyy HH:mm').format(order.createdAt!)
                      : '---',
                  style: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: statusColor.withOpacity(0.3)),
                  ),
                  child: Text(
                    order.status.label,
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 24, color: Color(0xFFF1F5F9)),

            // Recipient & Shipping Information
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.person_outline, size: 16, color: Color(0xFF64748B)),
                          const SizedBox(width: 6),
                          Text(
                            order.shipping.receiverName,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '(${order.shipping.phone})',
                            style: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.location_on_outlined, size: 16, color: Color(0xFF64748B)),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '${order.shipping.addressLine}, ${order.shipping.district}, ${order.shipping.city}',
                              style: const TextStyle(fontSize: 13, color: Color(0xFF475569)),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      if (order.shipping.note.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.note_alt_outlined, size: 16, color: Color(0xFF64748B)),
                            const SizedBox(width: 6),
                            Text(
                              'Ghi chú: ${order.shipping.note}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontStyle: FontStyle.italic,
                                color: Color(0xFF475569),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 16),

                // Payment Info & Total
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        widget.currencyFormat.format(order.total),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.brand600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            order.paymentMethod == PaymentMethod.bankTransfer
                                ? 'Chuyển khoản VietQR'
                                : 'Thanh toán COD',
                            style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: order.paymentStatus == PaymentStatus.paid
                                  ? const Color(0xFFD1FAE5)
                                  : const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              order.paymentStatus == PaymentStatus.paid
                                  ? 'Đã thanh toán'
                                  : 'Chưa thanh toán',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: order.paymentStatus == PaymentStatus.paid
                                    ? const Color(0xFF059669)
                                    : const Color(0xFFD97706),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Order Items Subcollection Preview
            _OrderItemsPreview(orderId: order.id, currencyFormat: widget.currencyFormat),

            const SizedBox(height: 16),

            // Action Buttons
            if (_isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(8.0),
                  child: CircularProgressIndicator(),
                ),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.end,
                children: [
                  // Nút xác nhận nhận tiền VietQR nếu khách đã chuyển tiền
                  if (isVietQrUnpaid && order.status != OrderStatus.canceled)
                    ElevatedButton.icon(
                      icon: const Icon(Icons.price_check_rounded, size: 16),
                      label: const Text('Xác nhận đã nhận tiền'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF059669),
                        foregroundColor: Colors.white,
                        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () => _confirmPayment(context, sellerRepo, staffUid),
                    ),

                  // Nút Duyệt đơn (chuyển sang confirmed + tự trừ kho)
                  if (order.status == OrderStatus.pending)
                    ElevatedButton.icon(
                      icon: const Icon(Icons.check_rounded, size: 16),
                      label: const Text('Duyệt đơn & Trừ kho'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.brand600,
                        foregroundColor: Colors.white,
                        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () => _confirmOrder(context, sellerRepo, staffUid),
                    ),

                  // Nút Chuyển sang Đang đóng gói
                  if (order.status == OrderStatus.confirmed)
                    ElevatedButton.icon(
                      icon: const Icon(Icons.inventory_2_outlined, size: 16),
                      label: const Text('Đóng gói xong'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF8B5CF6),
                        foregroundColor: Colors.white,
                        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () => _updateStatus(
                        context,
                        sellerRepo,
                        staffUid,
                        OrderStatus.packing,
                        'Đã chuyển sang trạng thái Đang đóng gói',
                      ),
                    ),

                  // Nút Chuyển sang Đang giao
                  if (order.status == OrderStatus.packing)
                    ElevatedButton.icon(
                      icon: const Icon(Icons.local_shipping_outlined, size: 16),
                      label: const Text('Giao cho đơn vị vận chuyển'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0284C7),
                        foregroundColor: Colors.white,
                        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () => _updateStatus(
                        context,
                        sellerRepo,
                        staffUid,
                        OrderStatus.shipped,
                        'Đã bàn giao cho đơn vị vận chuyển',
                      ),
                    ),

                  // Nút Xác nhận giao thành công
                  if (order.status == OrderStatus.shipped)
                    ElevatedButton.icon(
                      icon: const Icon(Icons.done_all_rounded, size: 16),
                      label: const Text('Giao hàng thành công'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF10B981),
                        foregroundColor: Colors.white,
                        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () => _updateStatus(
                        context,
                        sellerRepo,
                        staffUid,
                        OrderStatus.delivered,
                        'Đơn hàng giao thành công',
                      ),
                    ),

                  // Nút Huỷ đơn hàng
                  if (order.status != OrderStatus.delivered &&
                      order.status != OrderStatus.completed &&
                      order.status != OrderStatus.canceled)
                    OutlinedButton.icon(
                      icon: const Icon(Icons.cancel_outlined, size: 16),
                      label: const Text('Huỷ đơn'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFEF4444),
                        side: const BorderSide(color: Color(0xFFFCA5A5)),
                        textStyle: const TextStyle(fontSize: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () => _showCancelDialog(context, sellerRepo, staffUid),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Color _statusColor(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return const Color(0xFFD97706);
      case OrderStatus.confirmed:
        return const Color(0xFF2563EB);
      case OrderStatus.packing:
        return const Color(0xFF8B5CF6);
      case OrderStatus.shipped:
        return const Color(0xFF0284C7);
      case OrderStatus.delivered:
      case OrderStatus.completed:
        return const Color(0xFF059669);
      case OrderStatus.canceled:
        return const Color(0xFFDC2626);
    }
  }

  Future<void> _confirmOrder(
    BuildContext context,
    dynamic sellerRepo,
    String staffUid,
  ) async {
    setState(() => _isLoading = true);
    try {
      await sellerRepo.confirmOrder(order: widget.order, staffUid: staffUid);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đã duyệt đơn hàng và trừ kho thành công!'),
            backgroundColor: Color(0xFF059669),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi khi duyệt đơn: $e'),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _confirmPayment(
    BuildContext context,
    dynamic sellerRepo,
    String staffUid,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xác nhận tiền chuyển khoản'),
        content: Text(
          'Bạn đã kiểm tra tài khoản và xác nhận nhận đủ ${widget.currencyFormat.format(widget.order.total)} cho đơn ${widget.order.shortCode}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Huỷ'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF059669),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isLoading = true);
    try {
      await sellerRepo.confirmBankTransferPayment(order: widget.order, staffUid: staffUid);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đã ghi nhận thanh toán thành công!'),
            backgroundColor: Color(0xFF059669),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi xác nhận thanh toán: $e'),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _updateStatus(
    BuildContext context,
    dynamic sellerRepo,
    String staffUid,
    OrderStatus nextStatus,
    String successMsg,
  ) async {
    setState(() => _isLoading = true);
    try {
      await sellerRepo.updateOrderStatus(
        order: widget.order,
        nextStatus: nextStatus,
        staffUid: staffUid,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(successMsg), backgroundColor: const Color(0xFF059669)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi cập nhật đơn: $e'), backgroundColor: const Color(0xFFEF4444)),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showCancelDialog(
    BuildContext context,
    dynamic sellerRepo,
    String staffUid,
  ) async {
    final reasonController = TextEditingController();
    final shouldCancel = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Huỷ đơn hàng'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Xác nhận huỷ đơn ${widget.order.shortCode}? Nếu đơn đã duyệt, hàng sẽ được hoàn lại kho.',
              style: const TextStyle(fontSize: 13, color: Color(0xFF475569)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                labelText: 'Lý do huỷ đơn *',
                hintText: 'VD: Khách đổi ý, hết hàng đột xuất...',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Đóng'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              if (reasonController.text.trim().isEmpty) return;
              Navigator.pop(ctx, true);
            },
            child: const Text('Xác nhận huỷ'),
          ),
        ],
      ),
    );

    if (shouldCancel == true && reasonController.text.trim().isNotEmpty) {
      setState(() => _isLoading = true);
      try {
        await sellerRepo.cancelOrderByStaff(
          order: widget.order,
          reason: reasonController.text.trim(),
          staffUid: staffUid,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Đã huỷ đơn hàng thành công!'),
              backgroundColor: Color(0xFFEF4444),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Lỗi khi huỷ đơn: $e'),
              backgroundColor: const Color(0xFFEF4444),
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }
}

class _OrderItemsPreview extends StatelessWidget {
  const _OrderItemsPreview({
    required this.orderId,
    required this.currencyFormat,
  });

  final String orderId;
  final NumberFormat currencyFormat;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .doc(orderId)
          .collection('items')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          );
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const SizedBox.shrink();
        }

        final items = snapshot.data!.docs
            .map((d) => OrderItem.fromFirestore(d.id, d.data()))
            .toList();

        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFF1F5F9)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Sản phẩm trong đơn:',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 6),
              ...items.map(
                (item) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      const Icon(Icons.circle, size: 6, color: AppColors.brand600),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          item.productName,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF1E293B),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        'x${item.quantity}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Text(
                        currencyFormat.format(item.unitPrice * item.quantity),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF334155),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
