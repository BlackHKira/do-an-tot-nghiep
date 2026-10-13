// lib/features/catalog/category_screen.dart
// Danh sách sản phẩm theo danh mục / tìm kiếm.
// Nhận: ?cat=<categoryId>, ?q=<từ khoá>. (Nội dung đầy đủ ở bước 4.)

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../shell/screen_with_footer.dart';

class CategoryScreen extends ConsumerWidget {
  const CategoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoryId = GoRouterState.of(context).uri.queryParameters['cat'];
    final query = GoRouterState.of(context).uri.queryParameters['q'];
    return ScreenWithFooter(
      child: Text(
        'Danh mục${categoryId != null ? ' · $categoryId' : ''}'
        '${query != null && query.isNotEmpty ? ' · tìm "$query"' : ''}'
        ' — chưa dựng (bước 4)',
      ),
    );
  }
}
