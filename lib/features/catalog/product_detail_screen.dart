// lib/features/catalog/product_detail_screen.dart
// Chi tiết sản phẩm — ảnh, giá, thông số, tồn kho realtime, thêm vào giỏ.
// (Nội dung đầy đủ ở bước 4.)

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ProductDetailScreen extends ConsumerWidget {
  const ProductDetailScreen({required this.productId, super.key});

  final String productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Center(
      child: Text('Chi tiết sản phẩm $productId — chưa dựng (bước 4)'),
    );
  }
}
