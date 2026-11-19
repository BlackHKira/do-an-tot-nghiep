// lib/features/shell/category_drawer.dart
// Menu 3 gạch (mobile): Stitch Tech Commerce Minimal (#FAF8FF / #00288E / #F2F3FF).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/firebase_providers.dart';
import '../../core/theme.dart';
import '../../features/catalog/catalog_providers.dart';

class CategoryDrawer extends ConsumerWidget {
  const CategoryDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(activeCategoriesProvider);
    final user = ref.watch(authStateProvider).value;

    return Drawer(
      backgroundColor: AppColors.canvas,
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.navyPrimary, AppColors.brand700],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  if (user == null) ...[
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.navyPrimary,
                        ),
                        icon: const Icon(Icons.login_rounded),
                        label: const Text(
                          'Đăng nhập / Đăng ký',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        onPressed: () {
                          Navigator.pop(context);
                          context.push('/login');
                        },
                      ),
                    ),
                  ] else ...[
                    const CircleAvatar(
                      radius: 18,
                      backgroundColor: Colors.white24,
                      child: Icon(
                        Icons.person_outline_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Tài khoản của tôi',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right_rounded,
                          color: Colors.white),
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
                  color: AppColors.flame,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                ),
              ),
            ),
            ...categories.whenOrNull(
                  data: (list) => [
                    for (final category in list)
                      ListTile(
                        dense: true,
                        leading: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceLow,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.category_outlined,
                            size: 16,
                            color: AppColors.navyPrimary,
                          ),
                        ),
                        title: Text(
                          category.name,
                          style: const TextStyle(
                            color: AppColors.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: AppColors.outline,
                        ),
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
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.navyPrimary,
                      ),
                    ),
                  ),
                ],
            const Divider(color: AppColors.line),
            ListTile(
              leading: const Icon(
                Icons.receipt_long_outlined,
                color: AppColors.navyPrimary,
              ),
              title: const Text(
                'Đơn hàng của tôi',
                style: TextStyle(
                  color: AppColors.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () {
                Navigator.pop(context);
                context.push('/orders');
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.smart_toy_rounded,
                color: AppColors.flame,
              ),
              title: const Text(
                'Trợ lý mua sắm AI',
                style: TextStyle(
                  color: AppColors.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () {
                Navigator.pop(context);
                context.push('/chat');
              },
            ),
          ],
        ),
      ),
    );
  }
}
