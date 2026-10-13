// lib/features/orders/orders_screen.dart
// Danh sách đơn hàng của tôi — card đơn, tab lọc trạng thái.
// (Nội dung đầy đủ ở bước 4.)

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../shell/screen_with_footer.dart';

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const ScreenWithFooter(
      child: Text('Đơn hàng của tôi — chưa dựng (bước 4)'),
    );
  }
}
