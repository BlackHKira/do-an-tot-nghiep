// lib/features/account/account_screen.dart
// Trang cá nhân — avatar, tên, email; menu Đơn hàng / Địa chỉ / Đăng xuất.
// (Nội dung đầy đủ ở bước 4.)

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../shell/screen_with_footer.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const ScreenWithFooter(
      child: Text('Trang cá nhân — chưa dựng (bước 4)'),
    );
  }
}
