// lib/features/shell/category_drawer.dart
// Menu 3 gạch (mobile): tấm phủ toàn màn, hàng tài khoản + danh mục 1 cấp
// (prototype §5.2 đã bỏ thanh điều hướng dưới, mọi điều hướng qua menu này).
// Schema Firestore chỉ có collection `categories` phẳng — menu 2 cấp của
// prototype (11 danh mục → 62 danh mục con) chưa có dữ liệu tương ứng nên
// hiện danh sách 1 cấp.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/firebase_providers.dart';
import '../../features/catalog/catalog_providers.dart';

class CategoryDrawer extends ConsumerWidget {
  const CategoryDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesProvider);
    final user = ref.watch(authStateProvider).value;

    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              color: Theme.of(context).colorScheme.primary,
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  if (user == null) ...[
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Theme.of(context).colorScheme.primary,
                        ),
                        icon: const Icon(Icons.login),
                        label: const Text('Đăng nhập / Đăng ký'),
                        onPressed: () {
                          Navigator.pop(context);
                          context.push('/login');
                        },
                      ),
                    ),
                  ] else ...[
                    const Icon(Icons.account_circle, color: Colors.white, size: 32),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Tài khoản của tôi',
                        style: TextStyle(color: Colors.white, fontSize: 16),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right, color: Colors.white),
                      onPressed: () {
                        Navigator.pop(context);
                        context.push('/account');
                      },
                    ),
                  ],
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'DANH MỤC SẢN PHẨM',
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ...categories.whenOrNull(
                  data: (list) => [
                    for (final category in list)
                      ListTile(
                        dense: true,
                        leading: const Icon(Icons.category_outlined, size: 20),
                        title: Text(category.name),
                        trailing: const Icon(Icons.chevron_right, size: 18),
                        onTap: () {
                          Navigator.pop(context);
                          context.push(
                            '/category?cat=${Uri.encodeComponent(category.id)}',
                          );
                        },
                      ),
                  ],
                ) ??
                const [
                  Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  )
                ],
            const Divider(),
            ListTile(
              leading: const Icon(Icons.smart_toy_outlined),
              title: const Text('Trợ lý mua sắm'),
              onTap: () {
                Navigator.pop(context);
                context.push('/chat');
              },
            ),
            ListTile(
              leading: const Icon(Icons.receipt_long_outlined),
              title: const Text('Đơn hàng của tôi'),
              onTap: () {
                Navigator.pop(context);
                context.push('/orders');
              },
            ),
          ],
        ),
      ),
    );
  }
}
