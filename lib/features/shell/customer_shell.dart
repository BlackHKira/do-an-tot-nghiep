// lib/features/shell/customer_shell.dart
// Khung dùng chung mọi màn khách (ShellRoute). Web >= 900px: topbar + header
// chính + hàng danh mục + nội dung + footer; mobile: header nền xanh đậm có
// menu 3 gạch + nội dung.
//
// `ChatFab` đã bỏ khỏi cả 2 nhánh: `/chat` còn là màn stub nên nút nổi ở mọi
// màn chỉ dẫn khách tới một màn trống. Chatbot là FR-09 thuộc GĐ4
// (phase.md dự kiến 02/11–29/11) — mở lại bằng cách gắn lại `ChatFab` vào
// `floatingActionButton`. Route `/chat` và file `chat_fab.dart` giữ nguyên.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_header.dart';
import '../cart/cart_controller.dart';
import 'category_drawer.dart';
import 'web_top_bar.dart';

class CustomerShell extends ConsumerWidget {
  const CustomerShell({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Kich hoat cart hydrator (nap cart khi dang nhap, xoa khi dang xuat).
    ref.watch(cartHydratorProvider);

    final width = MediaQuery.sizeOf(context).width;
    final isWeb = width >= 900;

    if (isWeb) {
      return SelectionArea(
        child: Scaffold(
          body: Column(
            children: [
              const WebTopBar(),
              const WebHeader(),
              Expanded(child: child),
              // KHÔNG gắn `WebFooter` ở đây. Nó sẽ bị ghim đáy khung nhìn,
              // chiếm mất phần lớn nội dung, và màn nào đã tự có footer ở cuối
              // thì hiện hai cái. Footer thuộc từng màn — xem web_footer.dart.
            ],
          ),
        ),
      );
    }

    return SelectionArea(
      child: Scaffold(
        body: Column(
          children: [
            const MobileAppHeader(),
            Expanded(child: child),
          ],
        ),
        drawer: const CategoryDrawer(),
      ),
    );
  }
}
