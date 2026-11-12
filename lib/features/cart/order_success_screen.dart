// lib/features/cart/order_success_screen.dart
// Màn hình Thông báo Đặt hàng & Thanh toán thành công — xác nhận đơn,
// hiển thị chi tiết giao dịch, mã đơn có nút copy, nút xem chi tiết và tiếp tục mua sắm.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../orders/order_providers.dart';
import '../shell/web_footer.dart';

class OrderSuccessScreen extends ConsumerWidget {
  const OrderSuccessScreen({super.key});

  void _copyCode(BuildContext context, String code) {
    Clipboard.setData(ClipboardData(text: code));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Đã sao chép mã đơn hàng $code vào bộ nhớ tạm'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = GoRouterState.of(context);
    final orderId = state.uri.queryParameters['orderId'] ?? '';
    final method = state.uri.queryParameters['method'] ?? '';
    final isVietQr = method == 'vietqr';

    final orderAsync = orderId.isNotEmpty
        ? ref.watch(orderStreamProvider(orderId))
        : null;

    final order = orderAsync?.value;
    final shortCode = order?.shortCode ??
        (orderId.length >= 8 ? 'DHH${orderId.substring(0, 8).toUpperCase()}' : orderId);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(isVietQr ? 'Xác nhận thanh toán' : 'Đặt hàng thành công'),
        automaticallyImplyLeading: false,
        elevation: 0.5,
      ),
      body: ListView(
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 36),
                child: Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x06000000),
                        blurRadius: 16,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Icon thành công
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFF86EFAC), width: 2),
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          size: 48,
                          color: Color(0xFF16A34A),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        isVietQr
                            ? 'Đã ghi nhận thanh toán VietQR!'
                            : 'Đặt hàng thành công!',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isVietQr
                            ? 'Cảm ơn bạn! Thông báo chuyển khoản của bạn đã được ghi nhận. Hệ thống đang tiến hành đối soát và chuẩn bị hàng.'
                            : 'Cảm ơn bạn đã tin tưởng mua sắm thiết bị và linh kiện tại DHHShop.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 14, color: Color(0xFF64748B)),
                      ),
                      const SizedBox(height: 24),

                      // Card tóm tắt giao dịch chi tiết
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Column(
                          children: [
                            // Mã đơn hàng + nút copy
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Mã đơn hàng',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                                Row(
                                  children: [
                                    SelectableText(
                                      shortCode,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.brand600,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    IconButton(
                                      onPressed: () => _copyCode(context, shortCode),
                                      icon: const Icon(Icons.copy_rounded, size: 16),
                                      color: AppColors.brand600,
                                      tooltip: 'Sao chép mã đơn',
                                      constraints: const BoxConstraints(),
                                      padding: const EdgeInsets.all(4),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const Divider(height: 20),
                            // Tổng tiền
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Tổng giá trị đơn hàng',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                                Text(
                                  order != null ? formatPrice(order.total) : '---',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFFB91C1C),
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 20),
                            // Hình thức thanh toán
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Hình thức thanh toán',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isVietQr
                                        ? const Color(0xFFEFF6FF)
                                        : const Color(0xFFF1F5F9),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: isVietQr
                                          ? const Color(0xFFBFDBFE)
                                          : const Color(0xFFCBD5E1),
                                    ),
                                  ),
                                  child: Text(
                                    isVietQr
                                        ? 'Chuyển khoản VietQR'
                                        : (order?.paymentMethod.label ?? 'COD khi nhận hàng'),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: isVietQr
                                          ? AppColors.brand600
                                          : const Color(0xFF334155),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 20),
                            // Trạng thái đơn hàng
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Trạng thái đơn hàng',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                                Row(
                                  children: [
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: const BoxDecoration(
                                        color: Color(0xFFEAB308),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      order?.status.label ?? 'Chờ xác nhận',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFFB45309),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),
                      // Lời dặn dò
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFBFDBFE)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.verified_user_outlined,
                              size: 18,
                              color: AppColors.brand600,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                isVietQr
                                    ? 'Cửa hàng sẽ đối soát tài khoản và xác nhận đơn trong vòng 5-15 phút. Bạn có thể theo dõi tiến độ cập nhật đơn hàng realtime.'
                                    : 'Nhân viên DHHShop sẽ liên hệ với bạn qua số điện thoại để xác nhận đơn hàng và tiến hành giao hàng nhanh chóng.',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: Color(0xFF1E3A8A),
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 36),

                      // Các nút điều hướng
                      if (orderId.isNotEmpty) ...[
                        SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: ElevatedButton.icon(
                            onPressed: () => context.go('/order/$orderId'),
                            icon: const Icon(Icons.receipt_long_outlined),
                            label: const Text('Xem chi tiết đơn hàng này'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.brand600,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      SizedBox(
                        width: double.infinity,
                        height: 44,
                        child: OutlinedButton.icon(
                          onPressed: () => context.go('/orders'),
                          icon: const Icon(Icons.list_alt_rounded),
                          label: const Text('Quản lý danh sách đơn hàng của tôi'),
                          style: OutlinedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextButton.icon(
                        onPressed: () => context.go('/'),
                        icon: const Icon(Icons.shopping_bag_outlined, size: 18),
                        label: const Text('Tiếp tục xem các sản phẩm khác'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 40),
          const WebFooter(),
        ],
      ),
    );
  }
}
