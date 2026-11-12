// lib/features/cart/qr_payment_screen.dart
// Màn hình Thanh toán VietQR — Hiển thị mã QR động chuẩn VietQR & EMVCo,
// đếm ngược hiệu lực 15 phút, tải ảnh QR, copy 1-click và xác nhận thanh toán.

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/file_download.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/vietqr.dart';
import '../../models/order.dart';
import '../catalog/catalog_providers.dart';
import '../orders/order_providers.dart';
import '../shell/web_footer.dart';

class QrPaymentScreen extends ConsumerStatefulWidget {
  const QrPaymentScreen({super.key});

  @override
  ConsumerState<QrPaymentScreen> createState() => _QrPaymentScreenState();
}

class _QrPaymentScreenState extends ConsumerState<QrPaymentScreen> {
  // Đếm ngược 15 phút (900 giây)
  static const int _initialCountdownSeconds = 900;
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
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Đã gia hạn thêm 15 phút hiệu lực mã QR thanh toán'),
        duration: Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String get _formattedCountdown {
    final minutes = _remainingSeconds ~/ 60;
    final seconds = _remainingSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  void _copyToClipboard(BuildContext context, String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_outline, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text('Đã sao chép $label vào bộ nhớ tạm: $text')),
          ],
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF0F172A),
      ),
    );
  }

  void _handleDownloadQr(String qrUrl, String shortCode) {
    final success = triggerUrlDownload(url: qrUrl, fileName: 'VietQR_$shortCode.png');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Đang lưu ảnh mã QR VietQR về máy...'
              : 'Đã mở liên kết ảnh mã QR VietQR',
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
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
              const Icon(Icons.error_outline, size: 48, color: Color(0xFFB91C1C)),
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
    final storeSettings = ref.watch(storeSettingsProvider).value;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Thanh toán chuyển khoản VietQR'),
        elevation: 0.5,
      ),
      body: orderAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Text('Lỗi tải đơn hàng: $e', style: const TextStyle(color: Colors.red)),
        ),
        data: (order) {
          if (order == null) {
            return const Center(child: Text('Đơn hàng không tồn tại'));
          }

          final bankBin = (storeSettings?.bankBin.isNotEmpty ?? false)
              ? storeSettings!.bankBin
              : '970436'; // Vietcombank fallback
          final bankAccountNo = (storeSettings?.bankAccountNo.isNotEmpty ?? false)
              ? storeSettings!.bankAccountNo
              : '0000000000';
          final bankAccountName = (storeSettings?.bankAccountName.isNotEmpty ?? false)
              ? storeSettings!.bankAccountName
              : 'DHHSHOP DEMO';

          final qrUrl = VietQrHelper.buildQuickLink(
            bankBin: bankBin,
            bankAccountNo: bankAccountNo,
            amount: order.total,
            content: order.shortCode,
            accountName: bankAccountName,
          );

          final isWide = MediaQuery.of(context).size.width >= 860;
          final isExpired = _remainingSeconds <= 0;

          Color timerColor;
          Color timerBg;
          Color timerBorder;

          if (isExpired) {
            timerColor = const Color(0xFFDC2626);
            timerBg = const Color(0xFFFEF2F2);
            timerBorder = const Color(0xFFFECACA);
          } else if (_remainingSeconds <= 120) {
            timerColor = const Color(0xFFDC2626);
            timerBg = const Color(0xFFFEF2F2);
            timerBorder = const Color(0xFFFECACA);
          } else if (_remainingSeconds <= 300) {
            timerColor = const Color(0xFFEA580C);
            timerBg = const Color(0xFFFFF7ED);
            timerBorder = const Color(0xFFFED7AA);
          } else {
            timerColor = AppColors.brand600;
            timerBg = const Color(0xFFEFF6FF);
            timerBorder = const Color(0xFFBFDBFE);
          }

          return ListView(
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1000),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                    child: Column(
                      children: [
                        // Thanh trạng thái đơn & Đồng hồ đếm ngược
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x06000000),
                                blurRadius: 8,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.info_outline, color: AppColors.brand600),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      'Đơn hàng ${order.shortCode} đã được tạo thành công! Vui lòng quét mã VietQR để hoàn tất thanh toán.',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF0F172A),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              // Đồng hồ đếm ngược 15 phút
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                decoration: BoxDecoration(
                                  color: timerBg,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: timerBorder),
                                ),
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
                                          backgroundColor: const Color(0xFFDC2626),
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 6,
                                          ),
                                          visualDensity: VisualDensity.compact,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        isWide
                            ? Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 5,
                                    child: _buildQrCard(
                                      qrUrl: qrUrl,
                                      total: order.total,
                                      shortCode: order.shortCode,
                                      isExpired: isExpired,
                                    ),
                                  ),
                                  const SizedBox(width: 24),
                                  Expanded(
                                    flex: 6,
                                    child: _buildDetailsCard(
                                      context,
                                      order: order,
                                      bankBin: bankBin,
                                      bankAccountNo: bankAccountNo,
                                      bankAccountName: bankAccountName,
                                      isExpired: isExpired,
                                    ),
                                  ),
                                ],
                              )
                            : Column(
                                children: [
                                  _buildQrCard(
                                    qrUrl: qrUrl,
                                    total: order.total,
                                    shortCode: order.shortCode,
                                    isExpired: isExpired,
                                  ),
                                  const SizedBox(height: 20),
                                  _buildDetailsCard(
                                    context,
                                    order: order,
                                    bankBin: bankBin,
                                    bankAccountNo: bankAccountNo,
                                    bankAccountName: bankAccountName,
                                    isExpired: isExpired,
                                  ),
                                ],
                              ),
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

  Widget _buildQrCard({
    required String qrUrl,
    required num total,
    required String shortCode,
    required bool isExpired,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              Icon(Icons.qr_code_2, color: AppColors.brand600),
              SizedBox(width: 8),
              Text(
                'Quét mã để thanh toán',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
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
                    loadingBuilder: (_, child, progress) {
                      if (progress == null) return child;
                      return Container(
                        width: 280,
                        height: 340,
                        alignment: Alignment.center,
                        child: const CircularProgressIndicator(),
                      );
                    },
                    errorBuilder: (_, __, ___) => Container(
                      width: 280,
                      height: 340,
                      alignment: Alignment.center,
                      color: const Color(0xFFF1F5F9),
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
                    color: Colors.white.withOpacity(0.92),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.timer_off_outlined, size: 48, color: Color(0xFFDC2626)),
                      const SizedBox(height: 12),
                      const Text(
                        'Mã QR đã hết hạn',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFDC2626),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 20),
                        child: Text(
                          'Vui lòng bấm bên dưới để gia hạn mã thanh toán mới',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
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
              color: Color(0xFFB91C1C),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Hỗ trợ hơn 40 ngân hàng & Ví điện tử (Napas 247)',
            style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 16),
          // Nút tải ảnh mã QR
          SizedBox(
            width: double.infinity,
            height: 40,
            child: OutlinedButton.icon(
              onPressed: () => _handleDownloadQr(qrUrl, shortCode),
              icon: const Icon(Icons.download_rounded, size: 18),
              label: const Text('Lưu / Tải ảnh mã QR về máy'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF0F172A),
                side: const BorderSide(color: Color(0xFFCBD5E1)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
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
    required bool isExpired,
  }) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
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
            style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
          ),
          const Divider(height: 24),
          _buildCopyRow(
            context,
            label: 'Ngân hàng thụ hưởng',
            value: 'Mã BIN: $bankBin (Vietcombank / Napas)',
            rawToCopy: bankBin,
          ),
          const SizedBox(height: 12),
          _buildCopyRow(
            context,
            label: 'Số tài khoản',
            value: bankAccountNo,
            rawToCopy: bankAccountNo,
            isHighlight: true,
          ),
          const SizedBox(height: 12),
          _buildCopyRow(
            context,
            label: 'Tên chủ tài khoản',
            value: bankAccountName,
            rawToCopy: bankAccountName,
          ),
          const SizedBox(height: 12),
          _buildCopyRow(
            context,
            label: 'Số tiền cần chuyển',
            value: formatPrice(order.total),
            rawToCopy: order.total.round().toString(),
            valueColor: const Color(0xFFB91C1C),
          ),
          const SizedBox(height: 12),
          _buildCopyRow(
            context,
            label: 'Nội dung chuyển khoản (bắt buộc)',
            value: order.shortCode,
            rawToCopy: order.shortCode,
            isHighlight: true,
            hint: 'Vui lòng điền chính xác nội dung này để hệ thống tự động đối soát',
          ),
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
                backgroundColor: const Color(0xFF16A34A),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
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
                  borderRadius: BorderRadius.circular(8),
                ),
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
          color: isHighlight ? const Color(0xFFF1F5F9) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isHighlight ? const Color(0xFFCBD5E1) : const Color(0xFFE2E8F0),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: valueColor ?? const Color(0xFF0F172A),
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
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: const Icon(
                Icons.copy_rounded,
                size: 16,
                color: AppColors.brand600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
