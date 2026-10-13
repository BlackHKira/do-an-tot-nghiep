// lib/features/cart/cart_screen.dart
// Giỏ hàng — danh sách sản phẩm, bộ đếm số lượng, tổng tiền tạm tính.
// (Nội dung đầy đủ ở bước 4.)

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../shell/screen_with_footer.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const ScreenWithFooter(child: Text('Giỏ hàng — chưa dựng (bước 4)'));
  }
}
