// lib/features/cart/qr_payment_screen.dart
// Màn thanh toán QR — mã QR lớn, thông tin tài khoản nhận, nút
// "Tôi đã chuyển khoản". (Nội dung đầy đủ ở bước 4.)

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../shell/screen_with_footer.dart';

class QrPaymentScreen extends ConsumerWidget {
  const QrPaymentScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const ScreenWithFooter(
      child: Text('Thanh toán QR — chưa dựng (bước 4)'),
    );
  }
}
