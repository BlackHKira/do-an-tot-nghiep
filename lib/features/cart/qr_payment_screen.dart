// lib/features/cart/qr_payment_screen.dart
// Màn hình Thanh toán VietQR — QR động chuẩn VietQR & EMVCo, đếm ngược 15 phút, copy 1-click.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/file_download.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/vietqr.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/order.dart';
import '../catalog/catalog_providers.dart';
import '../orders/order_providers.dart';
import '../shell/customer_ui.dart';
import '../shell/web_footer.dart';

class QrPaymentScreen extends ConsumerStatefulWidget {
  const QrPaymentScreen({super.key});

  @override
  ConsumerState<QrPaymentScreen> createState() => _QrPaymentScreenState();
}

class _QrPaymentScreenState extends ConsumerState<QrPaymentScreen> {
  static const _initialCountdownSeconds = 900;
  int _remainingSeconds = _initialCountdownSeconds;
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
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
      'Đã sao chép $label vào bộ nhớ tạm: $text',
      backgroundColor: AppColors.ink1,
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

  @override
  Widget build(BuildContext context) {
    final orderId = GoRouterState.of(context).uri.queryParameters['orderId'] ?? '';
    if (orderId.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Thanh toán VietQR')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: AppColors.errDark),
              const SizedBox(height: 12),
              const Text('Không tìm thấy thông tin đơn hàng'),
              const SizedBox(height: 16),
              ElevatedButton(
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

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Thanh toán chuyển khoản VietQR'),
        elevation: 0.5,
      ),
      body: orderAsync.when(
        loading: () => const AppLoadingState(),
        error: (e, _) => AppErrorState(message: 'Lỗi tải đơn hàng: $e'),
        data: (order) {
          if (order == null) {
            return const Center(child: Text('Đơn hàng không tồn tại'));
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

          final isWide = MediaQuery.sizeOf(context).width >= 860;
          final isExpired = _remainingSeconds <= 0;
          final qrCard = _buildQrCard(
            qrUrl: qrUrl,
            total: order.total,
            shortCode: order.shortCode,
            isExpired: isExpired,
          );
          final detailsCard = _buildDetailsCard(
            context,
            order: order,
            bankBin: bankBin,
            bankAccountNo: bankAccountNo,
            bankAccountName: bankAccountName,
          );

          return ListView(
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1000),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 24),
                    child: Column(
                      children: [
                        _buildCountdownBanner(order.shortCode, isExpired),
                        const SizedBox(height: 24),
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
                          const SizedBox(height: 20),
                          detailsCard,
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

  Widget _buildCountdownBanner(String shortCode, bool isExpired) {
    final (timerColor, timerBg, timerBorder) = isExpired || _remainingSeconds <= 120
        ? (AppColors.err, const Color(0xFFFEF2F2), const Color(0xFFFECACA))
        : _remainingSeconds <= 300
            ? (const Color(0xFFEA580C), const Color(0xFFFFF7ED), const Color(0xFFFED7AA))
            : (AppColors.brand600, AppColors.brand50, AppColors.brand200);

    return CustomerCard(
      padding: const EdgeInsets.all(16),
      boxShadow: const [
        BoxShadow(color: Color(0x06000000), blurRadius: 8, offset: Offset(0, 2)),
      ],
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.info_outline, color: AppColors.brand600),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Đơn hàng $shortCode đã được tạo thành công! Vui lòng quét mã VietQR để hoàn tất thanh toán.',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink1,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          CustomerBanner(
            bgColor: timerBg,
            borderColor: timerBorder,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isExpired ? Icons.error_outline : Icons.timer_outlined,
                  size: 20,
                  color: timerColor,
                ),
                const SizedBox(width: 8),
                Text(
                  isExpired
                      ? 'Mã thanh toán QR đã hết hạn hiệu lực'
                      : 'Thời gian hiệu lực thanh toán: ',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: timerColor,
                  ),
                ),
                if (!isExpired)
                  Text(
                    _formattedCountdown,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: timerColor,
                      letterSpacing: 0.5,
                    ),
                  ),
                if (isExpired) ...[
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    onPressed: _resetTimer,
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text('Lấy mã mới'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.err,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ],
              ],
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
  }) {
    return CustomerCard(
      padding: const EdgeInsets.all(20),
      radius: 16,
      boxShadow: const [
        BoxShadow(color: Color(0x08000000), blurRadius: 10, offset: Offset(0, 4)),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.qr_code_2, color: AppColors.brand600),
              SizedBox(width: 8),
              Text('Quét mã để thanh toán',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ],
          ),
          const SizedBox(height: 16),
          Stack(
            alignment: Alignment.center,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  color: Colors.white,
                  padding: const EdgeInsets.all(8),
                  child: Image.network(
                    qrUrl,
                    width: 280,
                    height: 340,
                    fit: BoxFit.contain,
                    loadingBuilder: (_, child, progress) => progress == null
                        ? child
                        : const SizedBox(
                            width: 280,
                            height: 340,
                            child: Center(child: CircularProgressIndicator()),
                          ),
                    errorBuilder: (_, __, ___) => Container(
                      width: 280,
                      height: 340,
                      alignment: Alignment.center,
                      color: AppColors.bg,
                      child: const Text('Không tải được ảnh QR VietQR'),
                    ),
                  ),
                ),
              ),
              if (isExpired)
                Container(
                  width: 280,
                  height: 340,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.timer_off_outlined,
                          size: 48, color: AppColors.err),
                      const SizedBox(height: 12),
                      const Text(
                        'Mã QR đã hết hạn',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.err,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 20),
                        child: Text(
                          'Vui lòng bấm bên dưới để gia hạn mã thanh toán mới',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: AppColors.ink3),
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _resetTimer,
                        icon: const Icon(Icons.refresh, size: 18),
                        label: const Text('Lấy mã mới'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.brand600,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Số tiền: ${formatPrice(total)}',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.errDark,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Hỗ trợ hơn 40 ngân hàng & Ví điện tử (Napas 247)',
            style: TextStyle(fontSize: 12, color: AppColors.ink3),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 40,
            child: OutlinedButton.icon(
              onPressed: () => _handleDownloadQr(qrUrl, shortCode),
              icon: const Icon(Icons.download_rounded, size: 18),
              label: const Text('Lưu / Tải ảnh mã QR về máy'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.ink1,
                side: const BorderSide(color: AppColors.line2),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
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
        value: 'Mã BIN: $bankBin (Vietcombank / Napas)',
        raw: bankBin,
        highlight: false,
        color: null as Color?,
        hint: null as String?,
      ),
      (
        label: 'Số tài khoản',
        value: bankAccountNo,
        raw: bankAccountNo,
        highlight: true,
        color: null,
        hint: null,
      ),
      (
        label: 'Tên chủ tài khoản',
        value: bankAccountName,
        raw: bankAccountName,
        highlight: false,
        color: null,
        hint: null,
      ),
      (
        label: 'Số tiền cần chuyển',
        value: formatPrice(order.total),
        raw: order.total.round().toString(),
        highlight: false,
        color: AppColors.errDark,
        hint: null,
      ),
      (
        label: 'Nội dung chuyển khoản (bắt buộc)',
        value: order.shortCode,
        raw: order.shortCode,
        highlight: true,
        color: null,
        hint: 'Vui lòng điền chính xác nội dung này để hệ thống tự động đối soát',
      ),
    ];

    return CustomerCard(
      padding: const EdgeInsets.all(24),
      radius: 16,
      boxShadow: const [
        BoxShadow(color: Color(0x08000000), blurRadius: 10, offset: Offset(0, 4)),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Thông tin chuyển khoản thủ công',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          const Text(
            'Nếu không quét được mã QR, bạn có thể chuyển khoản thủ công theo thông tin dưới đây (Bấm vào từng dòng để sao chép):',
            style: TextStyle(fontSize: 12.5, color: AppColors.ink3),
          ),
          const Divider(height: 24),
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            _buildCopyRow(
              context,
              label: rows[i].label,
              value: rows[i].value,
              rawToCopy: rows[i].raw,
              isHighlight: rows[i].highlight,
              valueColor: rows[i].color,
              hint: rows[i].hint,
            ),
          ],
          const Divider(height: 28),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: () =>
                  context.go('/order-success?orderId=${order.id}&method=vietqr'),
              icon: const Icon(Icons.check_circle_outline, size: 20),
              label: const Text(
                'Tôi đã chuyển khoản thành công',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.ok,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton.icon(
              onPressed: () => context.go('/order/${order.id}'),
              icon: const Icon(Icons.receipt_long_outlined, size: 18),
              label: const Text('Xem chi tiết đơn hàng'),
              style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCopyRow(
    BuildContext context, {
    required String label,
    required String value,
    required String rawToCopy,
    bool isHighlight = false,
    Color? valueColor,
    String? hint,
  }) {
    return InkWell(
      onTap: () => _copyToClipboard(context, rawToCopy, label),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isHighlight ? AppColors.bg : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isHighlight ? AppColors.line2 : AppColors.line,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.ink3)),
                  const SizedBox(height: 3),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: valueColor ?? AppColors.ink1,
                    ),
                  ),
                  if (hint != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      hint,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFFEA580C),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AppColors.line2),
              ),
              child: const Icon(Icons.copy_rounded,
                  size: 16, color: AppColors.brand600),
            ),
          ],
        ),
      ),
    );
  }
}
