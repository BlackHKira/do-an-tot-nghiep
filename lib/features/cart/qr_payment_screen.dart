// lib/features/cart/qr_payment_screen.dart
// Màn hình Thanh toán VietQR — Hiển thị mã QR động chuẩn VietQR & EMVCo,
// thông tin chuyển khoản kèm nút sao chép và xác nhận đã thanh toán.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/vietqr.dart';
import '../catalog/catalog_providers.dart';
import '../orders/order_providers.dart';
import '../shell/web_footer.dart';

class QrPaymentScreen extends ConsumerWidget {
  const QrPaymentScreen({super.key});

  void _copyToClipboard(BuildContext context, String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Đã sao chép $label vào bộ nhớ tạm'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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

          return ListView(
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1000),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                    child: Column(
                      children: [
                        // Thanh trạng thái đơn
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFBFDBFE)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.info_outline, color: AppTheme.primaryColor),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Đơn hàng ${order.shortCode} đã được tạo thành công! Vui lòng quét mã VietQR để hoàn tất thanh toán.',
                                  style: const TextStyle(
                                    color: Color(0xFF1E3A8A),
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                  ),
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
                                  Expanded(flex: 5, child: _buildQrCard(qrUrl, order.total)),
                                  const SizedBox(width: 24),
                                  Expanded(
                                    flex: 6,
                                    child: _buildDetailsCard(
                                      context,
                                      order: order,
                                      bankBin: bankBin,
                                      bankAccountNo: bankAccountNo,
                                      bankAccountName: bankAccountName,
                                    ),
                                  ),
                                ],
                              )
                            : Column(
                                children: [
                                  _buildQrCard(qrUrl, order.total),
                                  const SizedBox(height: 20),
                                  _buildDetailsCard(
                                    context,
                                    order: order,
                                    bankBin: bankBin,
                                    bankAccountNo: bankAccountNo,
                                    bankAccountName: bankAccountName,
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

  Widget _buildQrCard(String qrUrl, num total) {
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
              Icon(Icons.qr_code_2, color: AppTheme.primaryColor),
              SizedBox(width: 8),
              Text(
                'Quét mã để thanh toán',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ],
          ),
          const SizedBox(height: 16),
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
            'Hỗ trợ hơn 40 ngân hàng & ứng dụng ví điện tử',
            style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsCard(
    BuildContext context, {
    required dynamic order,
    required String bankBin,
    required String bankAccountNo,
    required String bankAccountName,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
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
            'Nếu không quét được mã QR, bạn có thể chuyển khoản thủ công theo thông tin dưới đây:',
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
            hint: 'Vui lòng điền chính xác nội dung này để hệ thống đối soát',
          ),
          const Divider(height: 28),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton.icon(
              onPressed: () => context.go('/order-success?orderId=${order.id}'),
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('Tôi đã chuyển khoản'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF16A34A),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton(
              onPressed: () => context.go('/order/${order.id}'),
              child: const Text('Xem chi tiết đơn hàng'),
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isHighlight ? const Color(0xFFF8FAFC) : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        border: isHighlight ? Border.all(color: const Color(0xFFE2E8F0)) : null,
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
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: valueColor ?? const Color(0xFF0F172A),
                  ),
                ),
                if (hint != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    hint,
                    style: const TextStyle(fontSize: 11, color: Color(0xFFEA580C)),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            onPressed: () => _copyToClipboard(context, rawToCopy, label),
            icon: const Icon(Icons.copy_rounded, size: 18),
            color: AppTheme.primaryColor,
            tooltip: 'Sao chép',
          ),
        ],
      ),
    );
  }
}
