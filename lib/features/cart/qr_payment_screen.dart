// lib/features/cart/qr_payment_screen.dart
// Màn hình Thanh toán VietQR EMVCo (Stitch Screen 9 UC-13) —
// 3-step Stepper, timer giữ mã QR nền peach #FFDBCE, QR Napas 247,
// card bên phải có accent hairline #00288E -> #A73A00, copy 1-click & mã CK nổi bật.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/file_download.dart';
import '../../core/firebase_providers.dart';
import '../../core/format.dart';
import '../../core/sepay_service.dart';
import '../../core/theme.dart';
import '../../core/vietqr.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/order.dart';
import '../catalog/catalog_providers.dart';
import '../orders/order_providers.dart';
import '../shell/customer_ui.dart';
import '../shell/web_footer.dart';
import 'checkout_screen.dart';
part 'qr_payment_screen_sections.dart';

class QrPaymentScreen extends ConsumerStatefulWidget {
  const QrPaymentScreen({super.key});

  @override
  ConsumerState<QrPaymentScreen> createState() => _QrPaymentScreenState();
}

class _QrPaymentScreenState extends ConsumerState<QrPaymentScreen> {
  static const _initialCountdownSeconds = 900;
  int _remainingSeconds = _initialCountdownSeconds;
  DateTime? _deadlineOverride;
  DateTime? _activeDeadline;
  Timer? _countdownTimer;
  Timer? _sepayTimer;
  bool _isCheckingSepay = false;
  bool _isManualVerifying = false;
  bool _paymentSuccess = false;
  bool _isCanceling = false;
  String? _lastPolledOrderId;
  String? _autoCancelTriggeredForOrderId;
  SepayPaymentCheckResult? _latestCheckResult;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _sepayTimer?.cancel();
    super.dispose();
  }

  void _syncDeadlineFromOrder(Order order) {
    final baseDeadline = _deadlineOverride ?? order.vietQrDeadline;
    if (baseDeadline == null) return;
    _activeDeadline = baseDeadline;
    final diff = baseDeadline.difference(DateTime.now()).inSeconds;
    _remainingSeconds = diff > 0 ? diff : 0;
  }

  Future<void> _handlePaymentConfirmed(
    Order order,
    SepayPaymentCheckResult result,
  ) async {
    _sepayTimer?.cancel();
    _countdownTimer?.cancel();
    try {
      await ref.read(orderRepositoryProvider).markVietQrOrderPaid(order.id);
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _latestCheckResult = result;
      _paymentSuccess = true;
    });
    final paidInt = result.totalReceived.round();
    final overpaidInt = result.overpaidAmount.round();
    AppFeedback.showSnackBar(
      context,
      result.isOverpaid
          ? '🎉 SePAY đã nhận ${formatPrice(paidInt)} (Chuyển dư +${formatPrice(overpaidInt)}). Shop sẽ liên hệ hoàn lại phần tiền thừa!'
          : '🎉 SePAY đã xác nhận nhận tiền ${formatPrice(paidInt)}! Đang hoàn tất đơn hàng...',
      backgroundColor: AppColors.emerald,
      duration: const Duration(seconds: 4),
    );
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    if (!mounted) return;
    final overpaidQuery = overpaidInt > 0 ? '&overpaid=$overpaidInt' : '';
    context.go(
      '/order-success?orderId=${order.id}&method=vietqr&paidAmount=$paidInt$overpaidQuery',
    );
  }

  Future<void> _triggerAutoCancelIfNeeded(Order order) async {
    if (_autoCancelTriggeredForOrderId == order.id) return;
    if (_paymentSuccess || order.status != OrderStatus.pending) return;
    if (order.paymentStatus != PaymentStatus.unpaid) return;
    if ((_latestCheckResult?.totalReceived ?? 0) > 0) return;
    // Bảo vệ chống Auto-Cancel oan khi cổng SePay đang gián đoạn kết nối mạng.
    if (_latestCheckResult != null && !_latestCheckResult!.apiReachable) {
      return;
    }
    if (_deadlineOverride != null && DateTime.now().isBefore(_deadlineOverride!)) {
      return;
    }
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    _autoCancelTriggeredForOrderId = order.id;
    _sepayTimer?.cancel();
    _countdownTimer?.cancel();
    try {
      await ref.read(orderRepositoryProvider).autoCancelIfVietQrExpired(
            order,
            actorUid: user.uid,
          );
      if (mounted) {
        AppFeedback.showSnackBar(
          context,
          'Đơn hàng ${order.shortCode} đã tự động huỷ do quá hạn 15 phút chưa thanh toán.',
          isError: true,
          duration: const Duration(seconds: 4),
        );
      }
    } catch (_) {
      _autoCancelTriggeredForOrderId = null;
    }
  }

  void _setupSepayPolling(Order order, String sepayToken, String? accountNumber) {
    if (sepayToken.trim().isEmpty && !SepayService.hasProxyConfigured) return;
    if (_sepayTimer != null && _lastPolledOrderId == order.id) return;
    _lastPolledOrderId = order.id;
    _sepayTimer?.cancel();

    _sepayTimer = Timer.periodic(const Duration(seconds: 4), (_) async {
      if (!mounted || _isCheckingSepay || _paymentSuccess || _remainingSeconds <= 0) {
        return;
      }
      final latestOrder = ref.read(orderStreamProvider(order.id)).value;
      if (latestOrder?.paymentStatus == PaymentStatus.paid ||
          latestOrder?.status == OrderStatus.canceled) {
        _sepayTimer?.cancel();
        return;
      }
      _isCheckingSepay = true;
      try {
        final result = await SepayService.verifyOrderPayment(
          order: order,
          apiKey: sepayToken,
          targetAccountNumber: accountNumber,
        );
        if (!mounted) return;
        if (result.isPaid) {
          await _handlePaymentConfirmed(order, result);
        } else if (result.isUnderpaid) {
          final prevReceived = _latestCheckResult?.totalReceived ?? 0;
          setState(() => _latestCheckResult = result);
          if (prevReceived != result.totalReceived) {
            AppFeedback.showSnackBar(
              context,
              '⚠️ Đã nhận ${formatPrice(result.totalReceived)}, còn thiếu ${formatPrice(result.remainingAmount)}. Mã QR đã đổi sang số tiền còn thiếu!',
              backgroundColor: AppColors.amberWarn,
              duration: const Duration(seconds: 5),
            );
          }
        } else {
          setState(() => _latestCheckResult = result);
        }
      } finally {
        if (mounted) setState(() => _isCheckingSepay = false);
      }
    });
  }

  Future<void> _verifyPaymentNow(
    Order order,
    String sepayToken,
    String? accountNumber,
  ) async {
    if (_isManualVerifying || _paymentSuccess) return;
    if (order.paymentStatus == PaymentStatus.paid) {
      context.go('/order-success?orderId=${order.id}&method=vietqr');
      return;
    }

    setState(() => _isManualVerifying = true);
    try {
      final result = await SepayService.verifyOrderPayment(
        order: order,
        apiKey: sepayToken,
        targetAccountNumber: accountNumber,
      );
      if (!mounted) return;

      if (result.isPaid) {
        await _handlePaymentConfirmed(order, result);
        return;
      }

      setState(() => _latestCheckResult = result);

      if (result.isUnderpaid) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: AppColors.amberWarn),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Thanh toán chưa đủ số tiền',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16.5),
                  ),
                ),
              ],
            ),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hệ thống SePay đã nhận được một phần tiền chuyển khoản cho đơn ${order.shortCode}, nhưng vẫn còn thiếu:',
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: AppColors.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.amberBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.amberWarn.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Column(
                      children: [
                        CustomerKVRow(
                          label: 'Tổng tiền đơn hàng',
                          value: formatPrice(result.expectedTotal),
                          padding: const EdgeInsets.symmetric(vertical: 2),
                        ),
                        CustomerKVRow(
                          label: 'Đã nhận qua SePay',
                          value: formatPrice(result.totalReceived),
                          valueStyle: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.emerald,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 2),
                        ),
                        const Divider(height: 12),
                        CustomerKVRow(
                          label: 'Số tiền còn thiếu',
                          value: formatPrice(result.remainingAmount),
                          valueStyle: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                            color: AppColors.crimson,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 2),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Mã QR trên màn hình đã tự động cập nhật sang đúng số tiền còn thiếu (${formatPrice(result.remainingAmount)}). Vui lòng quét chuyển bù với giữ nguyên nội dung ${order.shortCode}.',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.onSurface,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.navyPrimary,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Quét mã QR chuyển bù'),
              ),
            ],
          ),
        );
        return;
      }

      // Chưa nhận được khoản chuyển khoản nào (SepayMatchStatus.none)
      final action = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.info_outline_rounded, color: AppColors.crimson),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Chưa tìm thấy giao dịch',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16.5),
                ),
              ),
            ],
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Text(
              result.apiReachable
                  ? 'Hệ thống SePay chưa ghi nhận khoản chuyển khoản nào có nội dung "${order.shortCode}".\n\n'
                      'Nếu bạn vừa chuyển khoản, ngân hàng có thể mất 10–30 giây để xử lý liên ngân hàng. '
                      'Đơn hàng sẽ tự động huỷ sau 15 phút nếu không thanh toán (còn lại: $_formattedCountdown).\n\n'
                      'Mã tra cứu phiên: ${result.traceId}'
                  : 'Hiện không kết nối được cổng đối soát tự động SePay. Đơn hàng được tạm giữ (không tự huỷ oan) để cửa hàng đối soát thủ công.\n\n'
                      'Mã tra cứu phiên: ${result.traceId}',
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.onSurfaceVariant,
                height: 1.45,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'manual'),
              child: const Text('Chờ Shop đối soát thủ công'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, 'retry'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.navyPrimary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Kiểm tra lại ngay'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      if (action == 'retry') {
        await _verifyPaymentNow(order, sepayToken, accountNumber);
      } else if (action == 'manual') {
        context.go(
          '/order-success?orderId=${order.id}&method=vietqr&verify=pending',
        );
      }
    } finally {
      if (mounted) setState(() => _isManualVerifying = false);
    }
  }

  void _startTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_activeDeadline != null) {
        final diff = _activeDeadline!.difference(DateTime.now()).inSeconds;
        final next = diff > 0 ? diff : 0;
        if (next != _remainingSeconds) {
          setState(() => _remainingSeconds = next);
        }
        if (next <= 0) {
          timer.cancel();
        }
      } else if (_remainingSeconds > 0) {
        setState(() => _remainingSeconds--);
      } else {
        timer.cancel();
      }
    });
  }

  void _resetTimer() {
    setState(() {
      _deadlineOverride = DateTime.now().add(Order.vietQrPaymentWindow);
      _activeDeadline = _deadlineOverride;
      _remainingSeconds = _initialCountdownSeconds;
    });
    _startTimer();
    AppFeedback.showSnackBar(
      context,
      'Đã gia hạn thêm 15 phút để bạn hoàn tất chuyển khoản phần còn thiếu',
      duration: const Duration(seconds: 3),
    );
  }

  String get _formattedCountdown {
    final m = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _copyToClipboard(BuildContext context, String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    AppFeedback.showSnackBar(
      context,
      'Đã sao chép $label: $text',
      backgroundColor: AppColors.navyPrimary,
      duration: const Duration(seconds: 2),
    );
  }

  void _handleDownloadQr(String qrUrl, String shortCode) {
    final success =
        triggerUrlDownload(url: qrUrl, fileName: 'VietQR_$shortCode.png');
    AppFeedback.showSnackBar(
      context,
      success
          ? 'Đang lưu ảnh mã QR VietQR về máy...'
          : 'Đã mở liên kết ảnh mã QR VietQR',
      duration: const Duration(seconds: 2),
    );
  }

  Future<void> _showCancelDialog(Order order) async {
    const quickReasons = [
      'Đổi ý không mua nữa',
      'Muốn đổi phương thức thanh toán',
      'Đặt nhầm sản phẩm',
    ];
    final reasonController = TextEditingController();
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
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bạn có chắc chắn muốn huỷ đơn hàng ${order.shortCode} không? Chọn nhanh hoặc nhập lý do huỷ đơn:',
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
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

    setState(() => _isCanceling = true);
    try {
      await ref.read(orderRepositoryProvider).cancelOrder(
            orderId: order.id,
            uid: user.uid,
            reason: reasonController.text.trim(),
          );
      _sepayTimer?.cancel();
      _countdownTimer?.cancel();
      if (!mounted) return;
      AppFeedback.showSnackBar(context, 'Đã huỷ đơn hàng thành công');
      context.go('/order/${order.id}');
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
    final orderId = GoRouterState.of(context).uri.queryParameters['orderId'] ?? '';
    if (orderId.isEmpty) {
      return Scaffold(
        backgroundColor: AppColors.canvas,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: AppColors.crimson),
              const SizedBox(height: 12),
              const Text('Không tìm thấy thông tin đơn hàng'),
              const SizedBox(height: 16),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.navyPrimary,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => context.go('/'),
                child: const Text('Về trang chủ'),
              ),
            ],
          ),
        ),
      );
    }

    final orderAsync = ref.watch(orderStreamProvider(orderId));
    final store = ref.watch(storeSettingsProvider).value;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isWide = screenWidth >= 900;
    final isMobile = screenWidth < 600;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: orderAsync.when(
        loading: () => const AppLoadingState(),
        error: (e, _) => AppErrorState(message: 'Lỗi tải đơn hàng: $e'),
        data: (order) {
          if (order == null) {
            return const Center(child: Text('Đơn hàng không tồn tại'));
          }

          if (order.paymentStatus == PaymentStatus.paid && !_paymentSuccess) {
            _sepayTimer?.cancel();
            _countdownTimer?.cancel();
            _paymentSuccess = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              AppFeedback.showSnackBar(
                context,
                '🎉 Thanh toán VietQR đã được xác nhận! Đang hoàn tất đơn hàng...',
                backgroundColor: AppColors.emerald,
                duration: const Duration(seconds: 3),
              );
              context.go('/order-success?orderId=${order.id}&method=vietqr');
            });
          }

          if (order.status == OrderStatus.canceled) {
            _sepayTimer?.cancel();
            _countdownTimer?.cancel();
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: CustomerCard(
                    padding: const EdgeInsets.all(28),
                    radius: 16,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 68,
                          height: 68,
                          decoration: const BoxDecoration(
                            color: AppColors.crimsonBg,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.timer_off_rounded,
                            size: 36,
                            color: AppColors.crimson,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Đơn hàng ${order.shortCode} đã bị huỷ',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          order.cancelReason?.isNotEmpty == true
                              ? order.cancelReason!
                              : 'Đơn hàng đã hết thời hạn thanh toán VietQR 15 phút.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: AppColors.onSurfaceVariant,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          alignment: WrapAlignment.center,
                          children: [
                            ElevatedButton.icon(
                              onPressed: () => context.go('/order/${order.id}'),
                              icon: const Icon(Icons.receipt_long_outlined, size: 18),
                              label: const Text('Xem chi tiết đơn'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.navyPrimary,
                                foregroundColor: Colors.white,
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => context.go('/'),
                              icon: const Icon(Icons.home_outlined, size: 18),
                              label: const Text('Về trang chủ'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }

          _syncDeadlineFromOrder(order);

          final bankBin = (store?.bankBin.isNotEmpty ?? false)
              ? store!.bankBin
              : '970436';
          final bankAccountNo = (store?.bankAccountNo.isNotEmpty ?? false)
              ? store!.bankAccountNo
              : '0000000000';
          final bankAccountName = (store?.bankAccountName.isNotEmpty ?? false)
              ? store!.bankAccountName
              : 'DHHSHOP DEMO';

          final sepayToken = SepayService.resolveApiKey(store?.sepayApiKey);
          final isUnderpaid = _latestCheckResult?.isUnderpaid == true;
          final amountToTransfer = isUnderpaid
              ? _latestCheckResult!.remainingAmount
              : order.total;

          final qrUrl = VietQrHelper.buildQuickLink(
            bankBin: bankBin,
            bankAccountNo: bankAccountNo,
            amount: amountToTransfer,
            content: order.shortCode,
            accountName: bankAccountName,
          );

          final isExpired = _remainingSeconds <= 0;
          if (isExpired && !isUnderpaid && !_paymentSuccess) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _triggerAutoCancelIfNeeded(order);
            });
          }

          final qrCard = _buildQrCard(
            qrUrl: qrUrl,
            total: amountToTransfer,
            shortCode: order.shortCode,
            isExpired: isExpired,
            isMobile: isMobile,
            isUnderpaid: isUnderpaid,
          );
          final detailsCard = _buildDetailsCard(
            context,
            order: order,
            bankBin: bankBin,
            bankAccountNo: bankAccountNo,
            bankAccountName: bankAccountName,
            amountToTransfer: amountToTransfer,
            isUnderpaid: isUnderpaid,
            sepayToken: sepayToken,
          );

          final canAutoVerifySepay =
              sepayToken.isNotEmpty || SepayService.hasProxyConfigured;
          if (canAutoVerifySepay && !_paymentSuccess && !isExpired) {
            _setupSepayPolling(order, sepayToken, bankAccountNo);
          }

          return ListView(
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      isMobile ? 12 : 20,
                      isMobile ? 14 : 24,
                      isMobile ? 12 : 20,
                      32,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        CheckoutFlowStepper(
                          activeStep: 2,
                          itemCount: order.itemCount > 0 ? order.itemCount : null,
                          isQrPayment: true,
                        ),
                        SizedBox(height: isMobile ? 14 : 20),
                        _buildCountdownBanner(order, isExpired),
                        if (isUnderpaid) ...[
                          const SizedBox(height: 14),
                          _buildUnderpaidBanner(order, _latestCheckResult!),
                        ],
                        SizedBox(height: isMobile ? 14 : 20),
                        if (isWide)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 5, child: qrCard),
                              const SizedBox(width: 24),
                              Expanded(flex: 6, child: detailsCard),
                            ],
                          )
                        else ...[
                          qrCard,
                          const SizedBox(height: 18),
                          detailsCard,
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
