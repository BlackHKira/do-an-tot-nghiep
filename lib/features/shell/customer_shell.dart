// lib/features/shell/customer_shell.dart
// Khung dùng chung mọi màn khách (ShellRoute). Web >= 900px: topbar + header +
// nội dung + footer; mobile: header + nội dung, menu 3 gạch mở drawer,
// chat FAB neo trong màn hình (prototype §3.1, §5.2).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_header.dart';
import 'category_drawer.dart';
import 'chat_fab.dart';
import 'web_footer.dart';

class CustomerShell extends ConsumerWidget {
  const CustomerShell({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.sizeOf(context).width;
    final isWeb = width >= 900;

    if (isWeb) {
      return Scaffold(
        body: Column(
          children: [
            const WebTopBar(),
            const WebHeader(),
            Expanded(child: child),
            const WebFooter(),
          ],
        ),
        floatingActionButton: const ChatFab(),
      );
    }

    return Scaffold(
      body: Column(
        children: [
          const MobileAppHeader(),
          Expanded(child: child),
        ],
      ),
      drawer: const CategoryDrawer(),
      floatingActionButton: const ChatFab(),
    );
  }
}
