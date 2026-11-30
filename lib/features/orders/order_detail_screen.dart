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

part 'order_detail_screen_sections.dart';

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
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isWide = screenWidth >= 900;
    final isMobile = screenWidth < 600;

    return Scaffold(
      backgroundColor: AppColors.canvas,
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
}
