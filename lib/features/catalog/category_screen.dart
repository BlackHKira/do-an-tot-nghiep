// lib/features/catalog/category_screen.dart
// Danh sách sản phẩm theo danh mục / tìm kiếm.
// Nhận: ?cat=<categoryId>, ?q=<từ khoá>. (Nội dung đầy đủ ở bước 4.)

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class CategoryScreen extends ConsumerWidget {
  const CategoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoryId = GoRouterState.of(context).uri.queryParameters['cat'];
    final query = GoRouterState.of(context).uri.queryParameters['q'];
    return _StubScreen(
      name: 'Danh mục${categoryId != null ? ' · $categoryId' : ''}'
          '${query != null && query.isNotEmpty ? ' · tìm "$query"' : ''}',
    );
  }
}

class _StubScreen extends StatelessWidget {
  const _StubScreen({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text('$name — chưa dựng (bước 4)'),
    );
  }
}
