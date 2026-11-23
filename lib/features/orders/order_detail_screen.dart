// lib/features/orders/order_detail_screen.dart
// Màn hình Chi tiết đơn hàng (Stitch Screen 11 UC-14) —
// White AppBar, 5-step Horizontal Fulfillment Stepper, 2-col Logistics & VAT info cards,
// và card Tóm tắt thanh toán có hairline #00288E -> #A73A00 + WebFooter.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/firebase_providers.dart';
import '../../core/format.dart';
import '../../core/sepay_service.dart';
import '../../core/settings_providers.dart';
import '../../core/theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/order.dart';
import '../cart/checkout_screen.dart';
import '../shell/customer_ui.dart';
import '../shell/web_footer.dart';
import 'order_providers.dart';

/// Pill trạng thái đơn hàng theo bảng màu Stitch Tech Commerce Minimal.
class StitchOrderStatusBadge extends StatelessWidget {
  const StitchOrderStatusBadge({super.key, required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg) = switch (status) {
      OrderStatus.pending ||
      OrderStatus.confirmed ||
      OrderStatus.packing =>
        (AppColors.flameBright, Colors.white),
      OrderStatus.shipped => (AppColors.navyPrimary, Colors.white),
      OrderStatus.delivered ||
      OrderStatus.completed =>
        (AppColors.emeraldBg, AppColors.emerald),
      OrderStatus.canceled =>
        (AppColors.statusCanceledBg, AppColors.statusCanceledFg),
    };

    return CustomerBadge(
      label: status.label,
      icon: status == OrderStatus.canceled ? Icons.cancel_outlined : Icons.circle,
      bgColor: bg,
      fgColor: fg,
      fontSize: 11.5,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    );
  }
}

/// Stepper 5 bước xử lý đơn hàng theo Stitch Screen 11 UC-14:
/// 1. Đặt hàng -> 2. Xác nhận -> 3. Đóng gói -> 4. Đang giao -> 5. Giao thành công.
class OrderFulfillmentStepper extends StatelessWidget {
  const OrderFulfillmentStepper({
    super.key,
    required this.status,
    this.createdAt,
    this.compact = false,
  });

  final OrderStatus status;
  final DateTime? createdAt;
  final bool compact;

  int get _activeStepIndex => switch (status) {
        OrderStatus.pending => 0,
        OrderStatus.confirmed => 1,
        OrderStatus.packing => 2,
        OrderStatus.shipped => 3,
        OrderStatus.delivered || OrderStatus.completed => 4,
        OrderStatus.canceled => -1,
      };

  @override
  Widget build(BuildContext context) {
    final currentIndex = _activeStepIndex;
    final isDelivered =
        status == OrderStatus.delivered || status == OrderStatus.completed;
    final timeStr = createdAt != null ? formatDateTime(createdAt!) : null;

    final steps = [
      (
        title: compact ? '1. Đặt hàng' : '1. Đặt hàng',
        subtitle: timeStr ?? 'Đã ghi nhận SKU',
        icon: Icons.receipt_long_outlined,
      ),
      (
        title: '2. Xác nhận',
        subtitle: currentIndex > 1
            ? 'Đã xác nhận đơn'
            : (currentIndex == 1 ? 'Đang xác nhận' : 'Chờ xác nhận'),
        icon: Icons.fact_check_outlined,
      ),
      (
        title: '3. Đóng gói',
        subtitle: currentIndex > 2
            ? 'Đã niêm phong'
            : (currentIndex == 2 ? 'Đang xử lý kho' : 'Chờ đóng gói'),
        icon: Icons.inventory_2_outlined,
      ),
      (
        title: '4. Đang giao',
        subtitle: currentIndex > 3
            ? 'Đã bàn giao'
            : (currentIndex == 3 ? 'Đang vận chuyển' : 'Chờ lấy hàng'),
        icon: Icons.local_shipping_outlined,
      ),
      (
        title: '5. Giao thành công',
        subtitle: isDelivered ? 'Đã hoàn tất' : 'Đồng kiểm khi nhận',
        icon: Icons.verified_outlined,
      ),
    ];

    return Container(
      padding: EdgeInsets.all(compact ? 12 : 16),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.surfaceHigh),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!compact) ...[
            Row(
              children: [
                const Icon(
                  Icons.timeline_rounded,
                  size: 18,
                  color: AppColors.navyPrimary,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Tiến Trình Xử Lý Đơn Hàng Tự Động',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.onSurface,
                    ),
                  ),
                ),
                Text(
                  isDelivered ? 'Hoàn tất 100%' : 'Đồng bộ realtime',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isDelivered ? AppColors.emerald : AppColors.flame,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
          LayoutBuilder(
            builder: (context, constraints) {
              final stepWidth = compact ? 104.0 : 132.0;
              final connectorW = compact ? 26.0 : 38.0;
              final neededWidth =
                  steps.length * stepWidth + (steps.length - 1) * connectorW;
              final useExpanded = constraints.maxWidth >= neededWidth;

              Widget buildNode(int i) {
                final done = isDelivered
                    ? true
                    : i < currentIndex;
                final active = !isDelivered && i == currentIndex;

                final Color circleBg = done
                    ? AppColors.navyPrimary
                    : (active
                        ? AppColors.flameBright
                        : AppColors.surfaceContainer);
                final Color iconColor =
                    (done || active) ? Colors.white : AppColors.outline;
                final Color labelColor = done
                    ? AppColors.navyPrimary
                    : (active ? AppColors.flame : AppColors.outline);

                final column = Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: compact ? 34 : 40,
                      height: compact ? 34 : 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: active ? AppColors.flameSoft : Colors.transparent,
                      ),
                      alignment: Alignment.center,
                      child: Container(
                        width: compact ? 28 : 32,
                        height: compact ? 28 : 32,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: circleBg,
                        ),
                        child: Icon(
                          done ? Icons.check_rounded : steps[i].icon,
                          size: compact ? 15 : 17,
                          color: iconColor,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      steps[i].title,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: compact ? 11 : 12,
                        fontWeight: (done || active)
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: labelColor,
                      ),
                    ),
                    if (!compact) ...[
                      const SizedBox(height: 2),
                      Text(
                        steps[i].subtitle,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: active
                              ? AppColors.flame
                              : AppColors.onSurfaceVariant,
                          fontWeight:
                              active ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                    ],
                  ],
                );

                return useExpanded
                    ? Expanded(child: column)
                    : SizedBox(width: stepWidth, child: column);
              }

              Widget buildConnector(int i) {
                final reached = isDelivered || currentIndex > i;
                return SizedBox(
                  width: useExpanded ? 24 : connectorW,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: compact ? 24 : 38),
                    child: Container(
                      height: 3,
                      decoration: BoxDecoration(
                        color: reached
                            ? AppColors.navyPrimary
                            : AppColors.surfaceHighest,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                );
              }

              final row = Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < steps.length; i++) ...[
                    buildNode(i),
                    if (i < steps.length - 1) buildConnector(i),
                  ],
                ],
              );

              if (useExpanded) return row;
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(width: neededWidth, child: row),
              );
            },
          ),
        ],
      ),
    );
  }
}

class OrderDetailScreen extends ConsumerStatefulWidget {
  const OrderDetailScreen({required this.orderId, super.key});

  final String orderId;

  @override
  ConsumerState<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends ConsumerState<OrderDetailScreen> {
  bool _isCanceling = false;
  bool _isRequestingReturn = false;
  bool _autoCancelAttempted = false;

  void _scheduleAutoCancelIfExpired(Order order) {
    if (_autoCancelAttempted || !order.isVietQrExpired()) return;
    final uid = ref.read(authStateProvider).value?.uid ?? '';
    if (uid.isEmpty) return;
    _autoCancelAttempted = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await ref
          .read(orderRepositoryProvider)
          .autoCancelIfVietQrExpired(order, actorUid: uid);
    });
  }

  Future<void> _showCancelDialog(Order order) async {
    const quickReasons = [
      'Đổi ý không mua nữa',
      'Muốn đổi phương thức thanh toán',
      'Đặt nhầm sản phẩm',
    ];
    final isPaid = order.paymentStatus == PaymentStatus.paid;
    final reasonController = TextEditingController();
    final bankController = TextEditingController();
    final accNoController = TextEditingController();
    final accNameController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text(
            'Huỷ đơn hàng',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isPaid) ...[
                      CustomerBanner(
                        bgColor: AppColors.amberBg,
                        borderColor: AppColors.amberWarn.withValues(alpha: 0.45),
                        padding: const EdgeInsets.all(12),
                        icon: Icons.warning_amber_rounded,
                        iconColor: AppColors.amberWarn,
                        child: const Text(
                          'Bạn đã thanh toán đơn hàng này. Vui lòng cung cấp tài khoản ngân hàng để cửa hàng hoàn lại 100% số tiền.',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.warnDark,
                            height: 1.35,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Text(
                      'Bạn có chắc chắn muốn huỷ đơn hàng ${order.shortCode} không? Chọn nhanh hoặc nhập lý do huỷ đơn:',
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final chip in quickReasons)
                          ChoiceChip(
                            label: Text(
                              chip,
                              style: const TextStyle(fontSize: 12),
                            ),
                            selected: reasonController.text.trim() == chip,
                            selectedColor: AppColors.primaryFixed,
                            onSelected: (_) {
                              setDialogState(() {
                                reasonController.text = chip;
                              });
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: reasonController,
                      maxLines: 2,
                      onChanged: (_) => setDialogState(() {}),
                      decoration: InputDecoration(
                        labelText: 'Lý do huỷ đơn *',
                        hintText: 'Ví dụ: Đổi ý không mua nữa, đặt nhầm...',
                        filled: true,
                        fillColor: AppColors.surfaceLow,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Vui lòng cung cấp lý do huỷ đơn'
                          : null,
                    ),
                    if (isPaid) ...[
                      const SizedBox(height: 14),
                      const Text(
                        'Thông tin tài khoản nhận hoàn tiền',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: bankController,
                        decoration: InputDecoration(
                          labelText: 'Tên ngân hàng *',
                          hintText: 'Ví dụ: Vietcombank, Techcombank, MB Bank...',
                          filled: true,
                          fillColor: AppColors.surfaceLow,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Vui lòng nhập tên ngân hàng'
                            : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: accNoController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Số tài khoản *',
                          hintText: 'Nhập chính xác số tài khoản nhận tiền',
                          filled: true,
                          fillColor: AppColors.surfaceLow,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Vui lòng nhập số tài khoản'
                            : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: accNameController,
                        textCapitalization: TextCapitalization.characters,
                        decoration: InputDecoration(
                          labelText: 'Tên chủ tài khoản *',
                          hintText: 'Ví dụ: NGUYEN VAN A',
                          filled: true,
                          fillColor: AppColors.surfaceLow,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Vui lòng nhập tên chủ tài khoản'
                            : null,
                      ),
                    ],
                  ],
                ),
              ),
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
                backgroundColor: AppColors.crimson,
                foregroundColor: Colors.white,
              ),
              child: const Text('Xác nhận huỷ'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true) return;

    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final reason = reasonController.text.trim();
    final cancelReason = isPaid
        ? '$reason | TK nhận hoàn tiền: ${bankController.text.trim()} - ${accNoController.text.trim()} - ${accNameController.text.trim()}'
        : reason;

    setState(() => _isCanceling = true);
    try {
      await ref.read(orderRepositoryProvider).cancelOrder(
            orderId: order.id,
            uid: user.uid,
            reason: cancelReason,
          );
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          isPaid
              ? 'Đã huỷ đơn hàng. Cửa hàng sẽ hoàn tiền về tài khoản bạn cung cấp.'
              : 'Đã huỷ đơn hàng thành công',
        );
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

  Future<void> _showReturnRequestDialog(Order order) async {
    final reasonController = TextEditingController();
    final bankController = TextEditingController();
    final accNoController = TextEditingController();
    final accNameController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Yêu cầu trả hàng / Hoàn tiền',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CustomerBanner(
                    bgColor: AppColors.infoLight,
                    borderColor: AppColors.brand200,
                    padding: const EdgeInsets.all(12),
                    icon: Icons.assignment_return_outlined,
                    iconColor: AppColors.infoDark,
                    child: Text(
                      'Còn ${order.remainingReturnDays} ngày trong hạn đổi trả / hoàn tiền 7 ngày kể từ ngày nhận hàng. Sau khi cửa hàng nhận lại sản phẩm sẽ hoàn ${formatPrice(order.total)}.',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.infoDark,
                        height: 1.35,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: reasonController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: 'Lý do trả hàng / tình trạng sản phẩm *',
                      hintText:
                          'Ví dụ: Sản phẩm lỗi kỹ thuật, không đúng mô tả, còn nguyên hộp phụ kiện...',
                      filled: true,
                      fillColor: AppColors.surfaceLow,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Vui lòng mô tả lý do trả hàng / tình trạng sản phẩm'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Thông tin tài khoản nhận hoàn tiền',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: bankController,
                    decoration: InputDecoration(
                      labelText: 'Tên ngân hàng *',
                      hintText: 'Ví dụ: Vietcombank, Techcombank, MB Bank...',
                      filled: true,
                      fillColor: AppColors.surfaceLow,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Vui lòng nhập tên ngân hàng'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: accNoController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Số tài khoản *',
                      hintText: 'Nhập chính xác số tài khoản nhận tiền',
                      filled: true,
                      fillColor: AppColors.surfaceLow,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Vui lòng nhập số tài khoản'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: accNameController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      labelText: 'Tên chủ tài khoản *',
                      hintText: 'Ví dụ: NGUYEN VAN A',
                      filled: true,
                      fillColor: AppColors.surfaceLow,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Vui lòng nhập tên chủ tài khoản'
                        : null,
                  ),
                ],
              ),
            ),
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
              backgroundColor: AppColors.flame,
              foregroundColor: Colors.white,
            ),
            child: const Text('Gửi yêu cầu trả hàng'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final combinedReason =
        '${reasonController.text.trim()} | TK nhận hoàn tiền: ${bankController.text.trim()} - ${accNoController.text.trim()} - ${accNameController.text.trim()}';

    setState(() => _isRequestingReturn = true);
    try {
      await ref.read(orderRepositoryProvider).requestOrderReturn(
            order: order,
            uid: user.uid,
            reason: combinedReason,
          );
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          'Đã gửi yêu cầu trả hàng / hoàn tiền thành công',
          backgroundColor: AppColors.emerald,
        );
      }
    } catch (e) {
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          'Không thể gửi yêu cầu trả hàng: $e',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _isRequestingReturn = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final orderAsync = ref.watch(orderStreamProvider(widget.orderId));
    final itemsAsync = ref.watch(orderItemsProvider(widget.orderId));
    final shortId = widget.orderId.length < 8
        ? widget.orderId
        : widget.orderId.substring(0, 8);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isWide = screenWidth >= 900;
    final isMobile = screenWidth < 600;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Chi tiết đơn hàng: ${shortId.toUpperCase()}',
          style: const TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w800,
            color: AppColors.onSurface,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.line),
        ),
      ),
      body: orderAsync.when(
        loading: () => const AppLoadingState(),
        error: (e, _) => AppErrorState(message: 'Lỗi tải chi tiết đơn: $e'),
        data: (order) {
          if (order == null) {
            return const Center(child: Text('Đơn hàng không tồn tại'));
          }
          _scheduleAutoCancelIfExpired(order);

          final hasVat = order.invoiceInfo?.required == true;
          final logisticsAndVat = LayoutBuilder(
            builder: (context, constraints) {
              if (hasVat && constraints.maxWidth >= 620) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _buildShippingCard(order.shipping)),
                    const SizedBox(width: 16),
                    Expanded(child: _buildInvoiceCard(order.invoiceInfo!)),
                  ],
                );
              }
              return Column(
                children: [
                  _buildShippingCard(order.shipping),
                  if (hasVat) ...[
                    const SizedBox(height: 16),
                    _buildInvoiceCard(order.invoiceInfo!),
                  ],
                ],
              );
            },
          );

          final leftColumn = Column(
            children: [
              _buildItemsCard(itemsAsync),
              const SizedBox(height: 18),
              logisticsAndVat,
            ],
          );
          final summaryCard = _buildSummaryAndActionCard(context, order);

          return ListView(
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1160),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      isMobile ? 12 : 20,
                      isMobile ? 14 : 24,
                      isMobile ? 12 : 20,
                      32,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildStatusBanner(order),
                        const SizedBox(height: 20),
                        if (isWide)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 7, child: leftColumn),
                              const SizedBox(width: 24),
                              Expanded(flex: 5, child: summaryCard),
                            ],
                          )
                        else ...[
                          leftColumn,
                          const SizedBox(height: 18),
                          summaryCard,
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const WebFooter(),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatusBanner(Order order) {
    return CustomerCard(
      padding: const EdgeInsets.all(20),
      radius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 10,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLow,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.local_shipping_outlined,
                      size: 20,
                      color: AppColors.navyPrimary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 10,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'Đơn Hàng ${order.shortCode}',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.onSurface,
                              ),
                            ),
                            StitchOrderStatusBadge(status: order.status),
                          ],
                        ),
                        if (order.createdAt != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Đặt lúc: ${formatDateTime(order.createdAt!)}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              CustomerBadge(
                label: order.paymentMethod == PaymentMethod.bankTransfer
                    ? 'VietQR (Napas 24/7)'
                    : 'Thanh toán COD',
                icon: order.paymentMethod == PaymentMethod.bankTransfer
                    ? Icons.qr_code_2_rounded
                    : Icons.payments_outlined,
                bgColor: AppColors.surfaceLow,
                borderColor: AppColors.surfaceHigh,
                fgColor: AppColors.navyPrimary,
                fontSize: 12,
                radius: 8,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (order.status == OrderStatus.canceled)
            CustomerBanner(
              bgColor: AppColors.crimsonBg,
              borderColor: const Color(0xFFFCA5A5),
              padding: const EdgeInsets.all(14),
              icon: Icons.cancel_outlined,
              iconColor: AppColors.crimson,
              child: Text(
                order.cancelReason != null && order.cancelReason!.isNotEmpty
                    ? 'Đơn hàng đã huỷ • Lý do: ${order.cancelReason}'
                    : 'Đơn hàng đã bị huỷ',
                style: const TextStyle(
                  color: AppColors.onCrimsonBg,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          else
            OrderFulfillmentStepper(
              status: order.status,
              createdAt: order.createdAt,
            ),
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
        radius: 16,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLow,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(icon, size: 18, color: AppColors.navyPrimary),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.onSurface,
                    ),
                  ),
                ),
                ?trailing,
              ],
            ),
            const Divider(height: 22),
            child,
          ],
        ),
      );

  Widget _buildItemsCard(AsyncValue<List<OrderItem>> itemsAsync) {
    return _sectionCard(
      icon: Icons.shopping_bag_outlined,
      title: 'Kiện Hàng Đóng Gói',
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
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLow,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.surfaceHigh),
                    ),
                    child: const Icon(
                      Icons.devices_outlined,
                      color: AppColors.navyPrimary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.productName,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Đơn giá: ${formatPrice(item.unitPrice)} × ${item.quantity}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    formatPrice(item.lineTotal),
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.flame,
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
          Text(
            shipping.receiverName,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14.5,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Số điện thoại: ${shipping.phone}',
            style: const TextStyle(
              color: AppColors.navyPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${shipping.addressLine}, ${shipping.district}, ${shipping.city}',
            style: const TextStyle(
              color: AppColors.onSurfaceVariant,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          if (shipping.note.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surfaceLow,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Ghi chú: ${shipping.note}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontStyle: FontStyle.italic,
                  color: AppColors.onSurfaceVariant,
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
      ('Công ty:', invoice.companyName),
      ('MST:', invoice.taxCode),
      ('Địa chỉ:', invoice.companyAddress),
      ('Email:', invoice.email),
    ];

    return _sectionCard(
      icon: Icons.receipt_long_outlined,
      title: 'Hoá đơn GTGT (VAT)',
      trailing: CustomerBadge(
        label: badgeLabel,
        bgColor: invoice.issued ? AppColors.emeraldBg : AppColors.amberBg,
        fgColor: invoice.issued ? AppColors.emerald : AppColors.amberWarn,
        fontSize: 11,
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      ),
      child: Column(
        children: [
          for (var i = 0; i < fields.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 72,
                  child: Text(
                    fields[i].$1,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    fields[i].$2,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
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
    final isRefunded = order.paymentStatus == PaymentStatus.refunded;
    final (Color badgeBg, Color badgeFg) = isRefunded
        ? (AppColors.emeraldBg, AppColors.emerald)
        : order.needsRefund
            ? (AppColors.amberBg, AppColors.amberWarn)
            : order.isCanceledUnpaid
                ? (AppColors.surfaceLow, AppColors.onSurfaceVariant)
                : isPaid
                    ? (AppColors.emeraldBg, AppColors.emerald)
                    : (AppColors.flameSoft, AppColors.flame);

    final refundDetailReason = order.returnRequested
        ? (order.returnReason ?? '').trim()
        : (order.cancelReason ?? '').trim();

    return StitchAccentCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              const Text(
                'TÓM TẮT THANH TOÁN',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                  color: AppColors.onSurface,
                ),
              ),
              CustomerBadge(
                label: order.displayPaymentStatusLabel.toUpperCase(),
                bgColor: badgeBg,
                fgColor: badgeFg,
                fontSize: 10.5,
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceLow,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.surfaceHigh),
            ),
            child: Row(
              children: [
                Icon(
                  order.paymentMethod == PaymentMethod.bankTransfer
                      ? Icons.qr_code_2_rounded
                      : Icons.local_shipping_outlined,
                  size: 20,
                  color: AppColors.navyPrimary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.paymentMethod.label,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurface,
                        ),
                      ),
                      Text(
                        order.paymentMethod == PaymentMethod.bankTransfer
                            ? 'Nội dung CK: ${order.shortCode}'
                            : 'Thanh toán trực tiếp cho shipper',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 22),
          CustomerKVRow(
            label: 'Tiền hàng:',
            value: formatPrice(order.subtotal),
            valueStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
          CustomerKVRow(
            label: 'Phí giao hàng:',
            value: order.deliveryFee == 0
                ? 'Miễn phí'
                : formatPrice(order.deliveryFee),
            valueStyle: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: order.deliveryFee == 0
                  ? AppColors.emerald
                  : AppColors.onSurface,
            ),
          ),
          const Divider(height: 22),
          CustomerKVRow(
            label: 'Tổng thanh toán:',
            labelStyle: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.onSurface,
            ),
            value: formatPrice(order.total),
            valueStyle: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: AppColors.flame,
            ),
          ),
          const SizedBox(height: 16),
          if (order.awaitingTransfer) ...[
            CustomerBanner(
              bgColor: AppColors.flameSoft,
              borderColor: AppColors.flame.withValues(alpha: 0.3),
              padding: const EdgeInsets.all(12),
              icon: Icons.info_outline_rounded,
              iconColor: AppColors.flame,
              child: const Text(
                'Đơn hàng đang chờ chuyển khoản VietQR. Vui lòng quét mã QR thanh toán hoặc bấm "Tôi đã CK — Kiểm tra SePAY ngay" để hệ thống đối soát.',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onFlameSoft,
                  height: 1.35,
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          if (order.needsRefund) ...[
            CustomerBanner(
              bgColor: AppColors.amberBg,
              borderColor: AppColors.amberWarn.withValues(alpha: 0.45),
              padding: const EdgeInsets.all(12),
              icon: Icons.currency_exchange_rounded,
              iconColor: AppColors.amberWarn,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.returnRequested
                        ? 'Đã gửi yêu cầu trả hàng (7 ngày). Cửa hàng sẽ nhận lại hàng và hoàn trả ${formatPrice(order.total)} về tài khoản bạn cung cấp.'
                        : 'Đơn hàng đã huỷ. Cửa hàng đang xử lý hoàn trả ${formatPrice(order.total)} về tài khoản của bạn (1–3 ngày làm việc).',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.warnDark,
                      height: 1.35,
                    ),
                  ),
                  if (refundDetailReason.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Thông tin đã gửi: $refundDetailReason',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          if (isRefunded) ...[
            CustomerBanner(
              bgColor: AppColors.emeraldBg,
              borderColor: AppColors.emerald.withValues(alpha: 0.35),
              padding: const EdgeInsets.all(12),
              icon: Icons.check_circle_outline_rounded,
              iconColor: AppColors.emerald,
              child: const Text(
                'Đã hoàn tiền thành công cho đơn hàng này.',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.emerald,
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          if (order.canCustomerRequestReturn) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.infoLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.brand200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.assignment_return_outlined,
                        size: 18,
                        color: AppColors.infoDark,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Còn ${order.remainingReturnDays} ngày trong hạn đổi trả / hoàn tiền 7 ngày',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.infoDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 42,
                    child: OutlinedButton.icon(
                      onPressed: _isRequestingReturn
                          ? null
                          : () => _showReturnRequestDialog(order),
                      icon: _isRequestingReturn
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.keyboard_return_rounded, size: 18),
                      label: const Text(
                        'Yêu cầu trả hàng / Hoàn tiền',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.flame,
                        side: const BorderSide(color: AppColors.flame),
                        backgroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          if (order.isReturnWindowExpired &&
              !order.returnRequested &&
              order.paymentStatus == PaymentStatus.paid) ...[
            CustomerBanner(
              bgColor: AppColors.surfaceLow,
              borderColor: AppColors.surfaceHigh,
              padding: const EdgeInsets.all(12),
              icon: Icons.lock_clock_outlined,
              iconColor: AppColors.onSurfaceVariant,
              child: const Text(
                'Đã quá thời hạn 7 ngày đổi trả / hoàn tiền kể từ ngày nhận hàng. Đơn hàng chỉ áp dụng chính sách bảo hành chính hãng.',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          const SizedBox(height: 4),
          if (order.awaitingTransfer) ...[
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton.icon(
                onPressed: () => context.push('/qr?orderId=${order.id}'),
                icon: const Icon(Icons.qr_code_2_rounded),
                label: const Text(
                  'Xem mã QR thanh toán',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.flame,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            _CheckSepayOrderButton(order: order),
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
                  foregroundColor: AppColors.crimson,
                  side: const BorderSide(color: Color(0xFFFCA5A5)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton.icon(
              onPressed: () => context.go('/orders'),
              icon: const Icon(Icons.arrow_back_rounded, size: 18),
              label: const Text(
                'Danh sách đơn hàng',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.navyPrimary,
                side: const BorderSide(color: AppColors.primaryFixed),
                backgroundColor: AppColors.surfaceLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CheckSepayOrderButton extends ConsumerStatefulWidget {
  const _CheckSepayOrderButton({required this.order});

  final Order order;

  @override
  ConsumerState<_CheckSepayOrderButton> createState() =>
      _CheckSepayOrderButtonState();
}

class _CheckSepayOrderButtonState
    extends ConsumerState<_CheckSepayOrderButton> {
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.order.awaitingTransfer) {
        _verify(silent: true);
      }
    });
  }

  Future<void> _verify({bool silent = false}) async {
    final store = ref.read(storeSettingsProvider).value;
    final token = SepayService.resolveApiKey(store?.sepayApiKey);
    if (token.isEmpty) {
      if (!silent) {
        AppFeedback.showSnackBar(
          context,
          'Chưa cấu hình SePAY API Token trong hệ thống.',
          isError: true,
        );
      }
      return;
    }
    setState(() => _checking = true);
    try {
      final matched = await SepayService.checkPaymentForOrder(
        order: widget.order,
        apiKey: token,
        targetAccountNumber: store?.bankAccountNo,
      );
      if (!mounted) return;
      if (matched != null) {
        await ref
            .read(orderRepositoryProvider)
            .markVietQrOrderPaid(widget.order.id);
        if (!mounted) return;
        AppFeedback.showSnackBar(
          context,
          '🎉 SePAY đã xác nhận giao dịch ${formatPrice(matched.amountIn)}! Đơn hàng đã chuyển sang ĐÃ THANH TOÁN.',
          backgroundColor: AppColors.emerald,
        );
      } else if (!silent) {
        AppFeedback.showSnackBar(
          context,
          'Chưa thấy giao dịch khớp mã ${widget.order.shortCode} trên SePAY. Vui lòng chờ 10–30 giây rồi thử lại.',
        );
      }
    } catch (e) {
      if (mounted && !silent) {
        AppFeedback.showSnackBar(
          context,
          'Lỗi kiểm tra SePAY: $e',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 44,
      child: OutlinedButton.icon(
        onPressed: _checking ? null : _verify,
        icon: _checking
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.sync_rounded, size: 18),
        label: Text(
          _checking
              ? 'Đang đối soát SePAY...'
              : 'Tôi đã CK — Kiểm tra SePAY ngay',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.emerald,
          side: BorderSide(color: AppColors.emerald.withValues(alpha: 0.45)),
          backgroundColor: AppColors.emeraldBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}
