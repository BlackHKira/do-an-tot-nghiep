// lib/features/orders/order_detail_screen.dart
// Màn hình Chi tiết đơn hàng — timeline trạng thái, sản phẩm snapshot, địa chỉ, VAT và huỷ đơn.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/firebase_providers.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/order.dart';
import '../shell/customer_ui.dart';
import '../shell/web_footer.dart';
import 'order_providers.dart';

class OrderDetailScreen extends ConsumerStatefulWidget {
  const OrderDetailScreen({required this.orderId, super.key});

  final String orderId;

  @override
  ConsumerState<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends ConsumerState<OrderDetailScreen> {
  bool _isCanceling = false;

  Future<void> _showCancelDialog(Order order) async {
    final reasonController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Huỷ đơn hàng'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bạn có chắc chắn muốn huỷ đơn hàng ${order.shortCode} không? Vui lòng nhập lý do huỷ đơn:',
                style: const TextStyle(fontSize: 13.5, color: AppColors.ink2),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: reasonController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Lý do huỷ đơn *',
                  hintText: 'Ví dụ: Đổi ý không mua nữa, đặt nhầm...',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Vui lòng cung cấp lý do huỷ đơn'
                    : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Đóng'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) Navigator.pop(ctx, true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.errDark,
              foregroundColor: Colors.white,
            ),
            child: const Text('Xác nhận huỷ'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    setState(() => _isCanceling = true);
    try {
      await ref.read(orderRepositoryProvider).cancelOrder(
            orderId: order.id,
            uid: user.uid,
            reason: reasonController.text.trim(),
          );
      if (mounted) {
        AppFeedback.showSnackBar(context, 'Đã huỷ đơn hàng thành công');
      }
    } catch (e) {
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          'Không thể huỷ đơn: $e',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _isCanceling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final orderAsync = ref.watch(orderStreamProvider(widget.orderId));
    final itemsAsync = ref.watch(orderItemsProvider(widget.orderId));
    final shortId = widget.orderId.length < 8
        ? widget.orderId
        : widget.orderId.substring(0, 8);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text('Đơn hàng: ${shortId.toUpperCase()}'),
        elevation: 0.5,
      ),
      body: orderAsync.when(
        loading: () => const AppLoadingState(),
        error: (e, _) => AppErrorState(message: 'Lỗi tải chi tiết đơn: $e'),
        data: (order) {
          if (order == null) {
            return const Center(child: Text('Đơn hàng không tồn tại'));
          }

          final isWide = MediaQuery.sizeOf(context).width >= 900;
          final leftColumn = Column(
            children: [
              _buildItemsCard(itemsAsync),
              const SizedBox(height: 20),
              _buildShippingCard(order.shipping),
              if (order.invoiceInfo?.required == true) ...[
                const SizedBox(height: 20),
                _buildInvoiceCard(order.invoiceInfo!),
              ],
            ],
          );
          final summaryCard = _buildSummaryAndActionCard(context, order);

          return ListView(
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1000),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildStatusBanner(order),
                        const SizedBox(height: 20),
                        if (isWide)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 6, child: leftColumn),
                              const SizedBox(width: 20),
                              Expanded(flex: 4, child: summaryCard),
                            ],
                          )
                        else ...[
                          leftColumn,
                          const SizedBox(height: 20),
                          summaryCard,
                        ],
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

  Widget _buildStatusBanner(Order order) {
    final statusColor = orderStatusColor(order.status);

    return CustomerCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mã đơn hàng: ${order.shortCode}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (order.createdAt != null)
                    Text(
                      'Thời gian đặt: ${formatDateTime(order.createdAt!)}',
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.ink3),
                    ),
                ],
              ),
              CustomerBadge(
                label: order.status.label,
                bgColor: statusColor.withValues(alpha: 0.12),
                fgColor: statusColor,
                borderColor: statusColor.withValues(alpha: 0.4),
                fontSize: 13,
                radius: 20,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              ),
            ],
          ),
          if (order.status == OrderStatus.canceled &&
              order.cancelReason != null) ...[
            const SizedBox(height: 14),
            CustomerBanner(
              bgColor: const Color(0xFFFEF2F2),
              borderColor: const Color(0xFFFECACA),
              padding: const EdgeInsets.all(12),
              icon: Icons.cancel_outlined,
              iconColor: AppColors.errDark,
              child: Text(
                'Lý do huỷ: ${order.cancelReason}',
                style:
                    const TextStyle(color: Color(0xFF991B1B), fontSize: 13),
              ),
            ),
          ] else ...[
            const SizedBox(height: 20),
            _buildTimeline(order.status),
          ],
        ],
      ),
    );
  }

  Widget _buildTimeline(OrderStatus currentStatus) {
    const steps = [
      OrderStatus.pending,
      OrderStatus.confirmed,
      OrderStatus.packing,
      OrderStatus.shipped,
      OrderStatus.delivered,
    ];
    final currentIndex = steps.indexOf(currentStatus);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < steps.length; i++) ...[
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: currentIndex >= i
                        ? (currentIndex == i ? AppColors.brand600 : AppColors.ok)
                        : AppColors.line,
                  ),
                  child: Icon(
                    currentIndex >= i ? Icons.check : Icons.circle,
                    size: currentIndex >= i ? 18 : 8,
                    color: currentIndex >= i ? Colors.white : AppColors.ink4,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  steps[i].label,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight:
                        currentIndex >= i ? FontWeight.bold : FontWeight.normal,
                    color:
                        currentIndex >= i ? AppColors.ink1 : AppColors.ink4,
                  ),
                ),
              ],
            ),
            if (i < steps.length - 1)
              Container(
                width: 50,
                height: 3,
                margin: const EdgeInsets.only(bottom: 20, left: 4, right: 4),
                color: currentIndex > i ? AppColors.ok : AppColors.line,
              ),
          ],
        ],
      ),
    );
  }

  Widget _sectionCard({
    required IconData icon,
    required String title,
    Widget? trailing,
    required Widget child,
  }) =>
      CustomerCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: AppColors.brand600),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                ?trailing,
              ],
            ),
            const Divider(height: 24),
            child,
          ],
        ),
      );

  Widget _buildItemsCard(AsyncValue<List<OrderItem>> itemsAsync) {
    return _sectionCard(
      icon: Icons.shopping_bag_outlined,
      title: 'Danh sách sản phẩm',
      child: itemsAsync.when(
        loading: () => const Center(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: CircularProgressIndicator(),
          ),
        ),
        error: (e, _) =>
            Text('Lỗi tải sản phẩm: $e', style: const TextStyle(color: Colors.red)),
        data: (items) {
          if (items.isEmpty) {
            return const Text('Không tìm thấy danh sách sản phẩm');
          }
          return ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: items.length,
            separatorBuilder: (_, __) => const Divider(height: 20),
            itemBuilder: (_, idx) {
              final item = items[idx];
              return Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.bg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.devices, color: AppColors.ink3),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.productName,
                          style: const TextStyle(
                              fontSize: 13.5, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Đơn giá: ${formatPrice(item.unitPrice)} × ${item.quantity}',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.ink3),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    formatPrice(item.lineTotal),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.ink1,
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildShippingCard(ShippingInfo shipping) {
    return _sectionCard(
      icon: Icons.location_on_outlined,
      title: 'Địa chỉ nhận hàng',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(shipping.receiverName,
              style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 4),
          Text('Số điện thoại: ${shipping.phone}',
              style: const TextStyle(color: AppColors.ink2, fontSize: 13)),
          const SizedBox(height: 4),
          Text('${shipping.addressLine}, ${shipping.district}, ${shipping.city}',
              style: const TextStyle(color: AppColors.ink2, fontSize: 13)),
          if (shipping.note.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'Ghi chú: ${shipping.note}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontStyle: FontStyle.italic,
                  color: AppColors.ink3,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInvoiceCard(InvoiceInfo invoice) {
    final badgeLabel = invoice.issued
        ? (invoice.invoiceNumber.isNotEmpty
            ? 'Đã xuất • Số ${invoice.invoiceNumber}'
            : 'Đã xuất HĐ')
        : 'Chờ xuất HĐ';
    final fields = [
      ('Tên công ty:', invoice.companyName),
      ('Mã số thuế:', invoice.taxCode),
      ('Địa chỉ công ty:', invoice.companyAddress),
      ('Email nhận HĐ:', invoice.email),
    ];

    return _sectionCard(
      icon: Icons.receipt_long_outlined,
      title: 'Thông tin hoá đơn GTGT (VAT)',
      trailing: CustomerBadge(
        label: badgeLabel,
        bgColor: invoice.issued ? AppColors.okLight : AppColors.warnLight,
        fgColor: invoice.issued ? AppColors.okDark : const Color(0xFFB45309),
        fontSize: 11.5,
        radius: 20,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      ),
      child: Column(
        children: [
          for (var i = 0; i < fields.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 120,
                  child: Text(fields[i].$1,
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.ink3)),
                ),
                Expanded(
                  child: Text(
                    fields[i].$2,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink1,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSummaryAndActionCard(BuildContext context, Order order) {
    final isPaid = order.paymentStatus == PaymentStatus.paid;

    return CustomerCard(
      title: 'Thông tin thanh toán',
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CustomerKVRow(
            label: 'Hình thức:',
            value: order.paymentMethod.label,
            valueStyle:
                const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
          CustomerKVRow(
            label: 'Trạng thái tiền:',
            valueWidget: CustomerBadge(
              label: order.paymentStatus.label,
              bgColor: isPaid ? AppColors.okLight : AppColors.warnLight,
              fgColor: isPaid ? AppColors.ok : const Color(0xFFD97706),
              fontSize: 12,
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            ),
          ),
          const Divider(height: 20),
          CustomerKVRow(
            label: 'Tiền hàng:',
            value: formatPrice(order.subtotal),
            valueStyle: const TextStyle(fontSize: 14, color: AppColors.ink1),
          ),
          CustomerKVRow(
            label: 'Phí giao hàng:',
            value: formatPrice(order.deliveryFee),
            valueStyle: const TextStyle(fontSize: 14, color: AppColors.ink1),
          ),
          const Divider(height: 20),
          CustomerKVRow(
            label: 'Tổng thanh toán:',
            labelStyle:
                const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            value: formatPrice(order.total),
            valueStyle: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.errDark,
            ),
          ),
          const SizedBox(height: 24),
          if (order.awaitingTransfer) ...[
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton.icon(
                onPressed: () => context.push('/qr?orderId=${order.id}'),
                icon: const Icon(Icons.qr_code),
                label: const Text('Xem mã QR thanh toán'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.brand600,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (order.canCustomerCancel) ...[
            SizedBox(
              width: double.infinity,
              height: 44,
              child: OutlinedButton.icon(
                onPressed: _isCanceling ? null : () => _showCancelDialog(order),
                icon: const Icon(Icons.cancel_outlined, size: 18),
                label: _isCanceling
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Huỷ đơn hàng này'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.errDark,
                  side: const BorderSide(color: Color(0xFFFECACA)),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          SizedBox(
            width: double.infinity,
            height: 42,
            child: TextButton.icon(
              onPressed: () => context.go('/orders'),
              icon: const Icon(Icons.arrow_back, size: 18),
              label: const Text('Danh sách đơn hàng'),
            ),
          ),
        ],
      ),
    );
  }
}
