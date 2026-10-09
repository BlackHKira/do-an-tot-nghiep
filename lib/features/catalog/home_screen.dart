// lib/features/catalog/home_screen.dart
// Màn Trang chủ — header 3 gạch · logo · đăng nhập · giỏ, ô tìm kiếm pill,
// 11 hàng carousel theo danh mục. (Nội dung đầy đủ ở bước 4.)

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const _StubScreen(name: 'Trang chủ');
  }
}

class _StubScreen extends StatelessWidget {
  const _StubScreen({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.construction, size: 48, color: Colors.grey[600]),
          const SizedBox(height: 12),
          Text('$name — chưa dựng (bước 4)'),
        ],
      ),
    );
  }
}
