// lib/features/shell/screen_with_footer.dart
// Khung màn khách: nội dung ở trên, footer ở cuối — cả hai cùng cuộn.
//
// Footer thuộc **màn**, không thuộc `CustomerShell`. Gắn nó vào shell thì nó
// bị ghim ở đáy khung nhìn: chiếm mất phần lớn nội dung, và màn nào đã tự có
// footer ở cuối thì hiện hai cái. Màn nào không bọc trong khung này (hoặc không
// tự thêm `WebFooter` vào cuối `ListView`) thì màn đó không có footer.
//
// Dùng cho màn nội dung ngắn. Màn có nội dung dài (`HomeScreen`,
// `ProductDetailScreen`) gắn thẳng `WebFooter` là con cuối của `ListView`.

import 'package:flutter/material.dart';

import 'web_footer.dart';

/// Khung nhìn web — khớp ngưỡng của `CustomerShell` và prototype.
const _kDesktopWidth = 900.0;

class ScreenWithFooter extends StatelessWidget {
  const ScreenWithFooter({
    required this.child,
    this.contentHeight = 320,
    super.key,
  });

  /// Nội dung chính của màn.
  final Widget child;

  /// Chiều cao vùng nội dung. Vùng này nằm trong scroll nên không ép chiều
  /// cao cho màn — chỉ để màn ngắn không bị dồn sát lên trên.
  final double contentHeight;

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width >= _kDesktopWidth;

    // Mobile không vẽ footer — các màn `CM.*` của prototype cũng vậy.
    if (!isDesktop) return _content;

    return SingleChildScrollView(
      child: Column(
        children: [
          _content,
          const WebFooter(),
        ],
      ),
    );
  }

  Widget get _content =>
      SizedBox(height: contentHeight, child: Center(child: child));
}