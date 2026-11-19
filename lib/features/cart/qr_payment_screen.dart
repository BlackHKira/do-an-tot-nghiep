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

class QrPaymentScreen extends ConsumerStatefulWidget {
  const QrPaymentScreen({super.key});

  @override
  ConsumerState<QrPaymentScreen> createState() => _QrPaymentScreenState();
}

class _QrPaymentScreenState extends ConsumerState<QrPaymentScreen> {
  static const _initialCountdownSeconds = 900;
  int _remainingSeconds = _initialCountdownSeconds;
  Timer? _countdownTimer;
  Timer? _sepayTimer;
  bool _isCheckingSepay = false;
  bool _paymentSuccess = false;
  bool _isCanceling = false;
  String? _lastPolledOrderId;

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

  void _setupSepayPolling(Order order, String sepayToken, String? accountNumber) {
    if (sepayToken.trim().isEmpty) return;
    if (_sepayTimer != null && _lastPolledOrderId == order.id) return;
    _lastPolledOrderId = order.id;
    _sepayTimer?.cancel();

    _sepayTimer = Timer.periodic(const Duration(seconds: 4), (_) async {
      if (!mounted || _isCheckingSepay || _paymentSuccess || _remainingSeconds <= 0) return;
      final latestOrder = ref.read(orderStreamProvider(order.id)).value;
      if (latestOrder?.paymentStatus == PaymentStatus.paid ||
          latestOrder?.status == OrderStatus.canceled) {
        _sepayTimer?.cancel();
        return;
      }
      _isCheckingSepay = true;
      try {
        final matched = await SepayService.checkPaymentForOrder(
          order: order,
          apiKey: sepayToken,
          targetAccountNumber: accountNumber,
        );
        if (matched != null && mounted) {
          _sepayTimer?.cancel();
          try {
            await ref.read(orderRepositoryProvider).markVietQrOrderPaid(order.id);
          } catch (_) {}
          if (!mounted) return;
          setState(() => _paymentSuccess = true);
          AppFeedback.showSnackBar(
            context,
            '🎉 SePAY đã xác nhận nhận tiền ${formatPrice(matched.amountIn)}! Đang hoàn tất đơn hàng...',
            backgroundColor: AppColors.emerald,
            duration: const Duration(seconds: 3),
          );
          await Future<void>.delayed(const Duration(milliseconds: 1400));
          if (mounted) {
            context.go('/order-success?orderId=${order.id}&method=vietqr');
          }
        }
      } finally {
        if (mounted) setState(() => _isCheckingSepay = false);
      }
    });
  }

  void _startTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds > 0) {
        if (mounted) setState(() => _remainingSeconds--);
      } else {
        timer.cancel();
      }
    });
  }

  void _resetTimer() {
    setState(() => _remainingSeconds = _initialCountdownSeconds);
    _startTimer();
    AppFeedback.showSnackBar(
      context,
      'Đã gia hạn thêm 15 phút hiệu lực mã QR thanh toán',
      duration: const Duration(seconds: 2),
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
        appBar: AppBar(
          title: const Text('Thanh toán VietQR'),
          backgroundColor: Colors.white,
          foregroundColor: AppColors.onSurface,
        ),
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
      appBar: isWide
          ? null
          : AppBar(
              title: const Text(
                'Cổng VietQR EMVCo',
                style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
              ),
              backgroundColor: Colors.white,
              foregroundColor: AppColors.onSurface,
              elevation: 0,
            ),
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

          final bankBin = (store?.bankBin.isNotEmpty ?? false)
              ? store!.bankBin
              : '970436';
          final bankAccountNo = (store?.bankAccountNo.isNotEmpty ?? false)
              ? store!.bankAccountNo
              : '0000000000';
          final bankAccountName = (store?.bankAccountName.isNotEmpty ?? false)
              ? store!.bankAccountName
              : 'DHHSHOP DEMO';

          final qrUrl = VietQrHelper.buildQuickLink(
            bankBin: bankBin,
            bankAccountNo: bankAccountNo,
            amount: order.total,
            content: order.shortCode,
            accountName: bankAccountName,
          );

          final isExpired = _remainingSeconds <= 0;
          final qrCard = _buildQrCard(
            qrUrl: qrUrl,
            total: order.total,
            shortCode: order.shortCode,
            isExpired: isExpired,
            isMobile: isMobile,
          );
          final detailsCard = _buildDetailsCard(
            context,
            order: order,
            bankBin: bankBin,
            bankAccountNo: bankAccountNo,
            bankAccountName: bankAccountName,
          );

          final sepayToken = SepayService.resolveApiKey(store?.sepayApiKey);
          if (sepayToken.isNotEmpty && !_paymentSuccess && !isExpired) {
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

  Widget _buildCountdownBanner(Order order, bool isExpired) {
    final isUrgent = isExpired || _remainingSeconds <= 120;
    final bgColor = isUrgent ? AppColors.crimsonBg : AppColors.flameSoft;
    final accentColor = isUrgent ? AppColors.crimson : AppColors.flame;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accentColor.withValues(alpha: 0.25)),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 10,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accentColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isExpired ? Icons.timer_off_outlined : Icons.timer_outlined,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isExpired
                          ? 'MÃ QR THANH TOÁN ĐÃ HẾT HẠN'
                          : 'THỜI GIAN GIỮ MÃ QR',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                        color: accentColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isExpired
                          ? 'Đơn hàng ${order.shortCode} chưa được thanh toán. Vui lòng gia hạn thêm 15 phút hoặc huỷ đơn hàng.'
                          : 'Đơn hàng ${order.shortCode} tự động huỷ nếu quá hạn',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: isUrgent
                            ? AppColors.onCrimsonBg
                            : AppColors.onFlameSoft,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (isExpired)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton.icon(
                  onPressed: _resetTimer,
                  icon: const Icon(Icons.refresh_rounded, size: 17),
                  label: const Text('Gia hạn thêm 15 phút'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.navyPrimary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                if (order.canCustomerCancel && order.awaitingTransfer)
                  OutlinedButton.icon(
                    onPressed:
                        _isCanceling ? null : () => _showCancelDialog(order),
                    icon: const Icon(Icons.cancel_outlined, size: 17),
                    label: const Text('Huỷ đơn hàng'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.crimson,
                      side: const BorderSide(color: AppColors.crimson),
                      backgroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
              ],
            )
          else
            Text(
              _formattedCountdown,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: accentColor,
                letterSpacing: 0.5,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildQrCard({
    required String qrUrl,
    required num total,
    required String shortCode,
    required bool isExpired,
    required bool isMobile,
  }) {
    final qrWidth = isMobile ? 240.0 : 280.0;
    final qrHeight = isMobile ? 290.0 : 330.0;

    return CustomerCard(
      padding: const EdgeInsets.all(22),
      radius: 16,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Text(
                    'NAPAS 247',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navyPrimary,
                    ),
                  ),
                  Text(
                    '  |  ',
                    style: TextStyle(color: AppColors.line2),
                  ),
                  Text(
                    'VietQR',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.flame,
                    ),
                  ),
                ],
              ),
              const CustomerBadge(
                label: 'EMVCO STANDARD',
                bgColor: AppColors.surfaceLow,
                fgColor: AppColors.onSurfaceVariant,
                fontSize: 10.5,
                radius: 6,
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.surfaceHigh, width: 1.5),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    qrUrl,
                    width: qrWidth,
                    height: qrHeight,
                    fit: BoxFit.contain,
                    loadingBuilder: (_, child, progress) => progress == null
                        ? child
                        : SizedBox(
                            width: qrWidth,
                            height: qrHeight,
                            child: const Center(
                              child: CircularProgressIndicator(),
                            ),
                          ),
                    errorBuilder: (_, __, ___) => Container(
                      width: qrWidth,
                      height: qrHeight,
                      alignment: Alignment.center,
                      color: AppColors.surfaceLow,
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.qr_code_2_rounded,
                            size: 64,
                            color: AppColors.navyPrimary,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Không tải được ảnh QR VietQR',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (isExpired)
                  Container(
                    width: qrWidth,
                    height: qrHeight,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.timer_off_outlined,
                          size: 48,
                          color: AppColors.crimson,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Mã QR đã hết hạn',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.crimson,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 20),
                          child: Text(
                            'Vui lòng bấm bên dưới để gia hạn mã thanh toán mới',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _resetTimer,
                          icon: const Icon(Icons.refresh, size: 18),
                          label: const Text('Gia hạn thêm 15 phút'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.navyPrimary,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Số tiền: ${formatPrice(total)}',
            style: const TextStyle(
              fontSize: 18.5,
              fontWeight: FontWeight.w900,
              color: AppColors.flame,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Hỗ trợ hơn 40 ngân hàng & Ví điện tử (Napas 247)',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 42,
            child: OutlinedButton.icon(
              onPressed: () => _handleDownloadQr(qrUrl, shortCode),
              icon: const Icon(Icons.download_rounded, size: 18),
              label: const Text('Lưu / Tải ảnh mã QR về máy'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.navyPrimary,
                side: const BorderSide(color: AppColors.primaryFixed),
                backgroundColor: AppColors.surfaceLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsCard(
    BuildContext context, {
    required Order order,
    required String bankBin,
    required String bankAccountNo,
    required String bankAccountName,
  }) {
    final rows = [
      (
        label: 'Ngân hàng thụ hưởng',
        value: 'Mã BIN: $bankBin (Napas 24/7)',
        raw: bankBin,
        color: null as Color?,
      ),
      (
        label: 'Số tài khoản',
        value: bankAccountNo,
        raw: bankAccountNo,
        color: AppColors.navyPrimary,
      ),
      (
        label: 'Tên chủ tài khoản',
        value: bankAccountName,
        raw: bankAccountName,
        color: null,
      ),
      (
        label: 'Số tiền cần chuyển',
        value: formatPrice(order.total),
        raw: order.total.round().toString(),
        color: AppColors.flame,
      ),
    ];

    return StitchAccentCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.qr_code_2_rounded,
                    size: 22,
                    color: AppColors.flame,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Cổng VietQR EMVCo',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.onSurface,
                    ),
                  ),
                ],
              ),
              CustomerBadge(
                label: 'Đơn hàng: ${order.shortCode}',
                bgColor: AppColors.primaryFixed,
                fgColor: AppColors.navyPrimary,
                fontSize: 11.5,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Chạm vào từng dòng thông tin bên dưới để sao chép nhanh nếu chuyển khoản thủ công:',
            style: TextStyle(fontSize: 12.5, color: AppColors.onSurfaceVariant),
          ),
          const Divider(height: 24),
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _buildCopyRow(
              context,
              label: rows[i].label,
              value: rows[i].value,
              rawToCopy: rows[i].raw,
              valueColor: rows[i].color,
            ),
          ],
          const SizedBox(height: 14),
          // Highlighted peach transfer code box
          InkWell(
            onTap: () => _copyToClipboard(
              context,
              order.shortCode,
              'Nội dung chuyển khoản',
            ),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.flameSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.flame.withValues(alpha: 0.45),
                  width: 1.5,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'NỘI DUNG CHUYỂN KHOẢN (BẮT BUỘC)',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                            color: AppColors.flame,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          order.shortCode,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: AppColors.onFlameSoft,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 3),
                        const Text(
                          'Vui lòng điền chính xác nội dung này để hệ thống tự động đối soát',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.flame,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.copy_rounded,
                          size: 16,
                          color: AppColors.flame,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Sao chép',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.flame,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 26),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: () =>
                  context.go('/order-success?orderId=${order.id}&method=vietqr'),
              icon: const Icon(Icons.check_circle_outline, size: 20),
              label: const Text(
                'Tôi đã chuyển khoản thành công',
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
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
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton.icon(
              onPressed: () => context.go('/order/${order.id}'),
              icon: const Icon(Icons.receipt_long_outlined, size: 18),
              label: const Text('Xem chi tiết đơn hàng'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.navyPrimary,
                side: const BorderSide(color: AppColors.line2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          if (order.canCustomerCancel && order.awaitingTransfer) ...[
            const SizedBox(height: 10),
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
                    : const Text('Huỷ đơn hàng'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.crimson,
                  side: const BorderSide(color: Color(0xFFFCA5A5)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCopyRow(
    BuildContext context, {
    required String label,
    required String value,
    required String rawToCopy,
    Color? valueColor,
  }) {
    return InkWell(
      onTap: () => _copyToClipboard(context, rawToCopy, label),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: AppColors.surfaceLow,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.surfaceHigh),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: valueColor ?? AppColors.onSurface,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.line),
              ),
              child: const Icon(
                Icons.copy_rounded,
                size: 16,
                color: AppColors.navyPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
