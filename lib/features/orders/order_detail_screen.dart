// lib/features/orders/order_detail_screen.dart
// Chi tiết đơn hàng — timeline trạng thái, sản phẩm, thông tin giao hàng.
// (Nội dung đầy đủ ở bước 4.)

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../shell/screen_with_footer.dart';

class OrderDetailScreen extends ConsumerWidget {
  const OrderDetailScreen({required this.orderId, super.key});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ScreenWithFooter(
      child: Text('Chi tiết đơn $orderId — chưa dựng (bước 4)'),
    );
  }
}
