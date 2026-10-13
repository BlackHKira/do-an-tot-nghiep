// lib/features/cart/order_success_screen.dart
// Màn đặt hàng thành công — icon check, mã đơn, "Theo dõi đơn" / "Mua tiếp".
// (Nội dung đầy đủ ở bước 4.)

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../shell/screen_with_footer.dart';

class OrderSuccessScreen extends ConsumerWidget {
  const OrderSuccessScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const ScreenWithFooter(
      child: Text('Đặt hàng thành công — chưa dựng (bước 4)'),
    );
  }
}
