// lib/features/cart/checkout_screen.dart
// Checkout — địa chỉ giao hàng, ghi chú, chọn COD / QR ngân hàng, tóm tắt đơn.
// (Nội dung đầy đủ ở bước 4.)

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../shell/screen_with_footer.dart';

class CheckoutScreen extends ConsumerWidget {
  const CheckoutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const ScreenWithFooter(child: Text('Checkout — chưa dựng (bước 4)'));
  }
}
