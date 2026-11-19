// lib/features/cart/order_success_screen.dart
// Màn hình Thông báo Đặt hàng & Thanh toán thành công (Stitch Screen 9 UC-12/13).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/order.dart';
import '../orders/order_providers.dart';
import '../shell/customer_ui.dart';
import '../shell/web_footer.dart';
import 'checkout_screen.dart';

class OrderSuccessScreen extends ConsumerWidget {
  const OrderSuccessScreen({super.key});

  void _copyCode(BuildContext context, String code) {
    Clipboard.setData(ClipboardData(text: code));
    AppFeedback.showSnackBar(
      context,
      'Đã sao chép mã đơn hàng $code vào bộ nhớ tạm',
      duration: const Duration(seconds: 2),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final params = GoRouterState.of(context).uri.queryParameters;
    final orderId = params['orderId'] ?? '';
    final isVietQr = params['method'] == 'vietqr';
    final order =
        orderId.isNotEmpty ? ref.watch(orderStreamProvider(orderId)).value : null;
    final shortCode = order?.shortCode ??
        (orderId.length >= 8
            ? 'DHH${orderId.substring(0, 8).toUpperCase()}'
            : orderId);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isWide = screenWidth >= 900;
    final isMobile = screenWidth < 600;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: isWide
          ? null
          : AppBar(
              title: Text(
                isVietQr ? 'Xác nhận thanh toán' : 'Đặt hàng thành công',
                style: const TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              automaticallyImplyLeading: false,
              backgroundColor: Colors.white,
              foregroundColor: AppColors.onSurface,
              elevation: 0,
            ),
      body: ListView(
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  isMobile ? 12 : 20,
                  isMobile ? 14 : 24,
                  isMobile ? 12 : 20,
                  32,
                ),
                child: Column(
                  children: [
                    CheckoutFlowStepper(
                      activeStep: 3,
                      itemCount: (order?.itemCount ?? 0) > 0
                          ? order!.itemCount
                          : null,
                    ),
                    const SizedBox(height: 20),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 680),
                      child: StitchAccentCard(
                        padding: EdgeInsets.all(isMobile ? 22 : 32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 82,
                              height: 82,
                              decoration: BoxDecoration(
                                color: AppColors.emeraldBg,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.emerald.withValues(alpha: 0.3),
                                  width: 2,
                                ),
                              ),
                              child: const Icon(
                                Icons.check_rounded,
                                size: 46,
                                color: AppColors.emerald,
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
                                color: AppColors.onSurface,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              isVietQr
                                  ? 'Cảm ơn bạn! Thông báo chuyển khoản của bạn đã được ghi nhận. Hệ thống đang tiến hành đối soát và chuẩn bị hàng.'
                                  : 'Cảm ơn bạn đã tin tưởng mua sắm thiết bị và linh kiện chính hãng tại DHHShop.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.onSurfaceVariant,
                                height: 1.45,
                              ),
                            ),
                            const SizedBox(height: 24),
                            _SummaryBox(
                              shortCode: shortCode,
                              order: order,
                              isVietQr: isVietQr,
                              onCopy: () => _copyCode(context, shortCode),
                            ),
                            const SizedBox(height: 18),
                            CustomerBanner(
                              bgColor: AppColors.surfaceLow,
                              borderColor: AppColors.primaryFixed,
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(
                                    Icons.verified_user_outlined,
                                    size: 18,
                                    color: AppColors.navyPrimary,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      isVietQr
                                          ? 'Cửa hàng sẽ đối soát tài khoản và xác nhận đơn trong vòng 5-15 phút. Bạn có thể theo dõi tiến độ cập nhật đơn hàng realtime.'
                                          : 'Nhân viên DHHShop sẽ liên hệ với bạn qua số điện thoại để xác nhận đơn hàng và tiến hành giao hàng nhanh chóng.',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.onPrimaryFixed,
                                        height: 1.45,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Divider(height: 34),
                            if (orderId.isNotEmpty) ...[
                              SizedBox(
                                width: double.infinity,
                                height: 48,
                                child: ElevatedButton.icon(
                                  onPressed: () =>
                                      context.go('/order/$orderId'),
                                  icon: const Icon(Icons.receipt_long_outlined),
                                  label: const Text(
                                    'Xem chi tiết đơn hàng này',
                                    style: TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.navyPrimary,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],
                            SizedBox(
                              width: double.infinity,
                              height: 46,
                              child: OutlinedButton.icon(
                                onPressed: () => context.go('/orders'),
                                icon: const Icon(Icons.list_alt_rounded),
                                label: const Text(
                                  'Quản lý danh sách đơn hàng của tôi',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.navyPrimary,
                                  side: const BorderSide(
                                    color: AppColors.primaryFixed,
                                  ),
                                  backgroundColor: AppColors.surfaceLow,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextButton.icon(
                              onPressed: () => context.go('/'),
                              icon: const Icon(
                                Icons.shopping_bag_outlined,
                                size: 18,
                              ),
                              label: const Text(
                                'Tiếp tục xem các sản phẩm khác',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.onSurfaceVariant,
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
          ),
          const SizedBox(height: 24),
          const WebFooter(),
        ],
      ),
    );
  }
}

class _SummaryBox extends StatelessWidget {
  const _SummaryBox({
    required this.shortCode,
    required this.order,
    required this.isVietQr,
    required this.onCopy,
  });

  final String shortCode;
  final Order? order;
  final bool isVietQr;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    const labelStyle = TextStyle(
      fontSize: 13,
      color: AppColors.onSurfaceVariant,
    );

    return CustomerCard(
      color: AppColors.surfaceLow,
      borderColor: AppColors.surfaceHigh,
      padding: const EdgeInsets.all(18),
      radius: 12,
      boxShadow: const [],
      child: Column(
        children: [
          CustomerKVRow(
            label: 'Mã đơn hàng',
            labelStyle: labelStyle,
            padding: EdgeInsets.zero,
            valueWidget: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SelectableText(
                  shortCode,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navyPrimary,
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  onPressed: onCopy,
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  color: AppColors.navyPrimary,
                  tooltip: 'Sao chép mã đơn',
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(4),
                ),
              ],
            ),
          ),
          const Divider(height: 20),
          CustomerKVRow(
            label: 'Tổng giá trị đơn hàng',
            labelStyle: labelStyle,
            padding: EdgeInsets.zero,
            value: order != null ? formatPrice(order!.total) : '---',
            valueStyle: const TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w900,
              color: AppColors.flame,
            ),
          ),
          const Divider(height: 20),
          CustomerKVRow(
            label: 'Hình thức thanh toán',
            labelStyle: labelStyle,
            padding: EdgeInsets.zero,
            valueWidget: CustomerBadge(
              label: isVietQr
                  ? 'Chuyển khoản VietQR'
                  : (order?.paymentMethod.label ?? 'COD khi nhận hàng'),
              bgColor: isVietQr ? AppColors.primaryFixed : Colors.white,
              borderColor:
                  isVietQr ? AppColors.navyPrimary.withValues(alpha: 0.2) : AppColors.line,
              fgColor:
                  isVietQr ? AppColors.navyPrimary : AppColors.onSurface,
              fontSize: 12,
              radius: 8,
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            ),
          ),
          const Divider(height: 20),
          CustomerKVRow(
            label: 'Trạng thái đơn hàng',
            labelStyle: labelStyle,
            padding: EdgeInsets.zero,
            valueWidget: CustomerBadge(
              label: order?.status.label ?? 'Chờ xác nhận',
              bgColor: AppColors.flameSoft,
              fgColor: AppColors.flame,
              fontSize: 12,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            ),
          ),
        ],
      ),
    );
  }
}
