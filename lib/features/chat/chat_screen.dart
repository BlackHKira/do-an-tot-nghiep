// lib/features/chat/chat_screen.dart
// Màn chatbot tư vấn — bong bóng chat, gợi ý nhanh, card sản phẩm gợi ý.
// (Nội dung đầy đủ ở bước 4.)

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../shell/screen_with_footer.dart';

class ChatScreen extends ConsumerWidget {
  const ChatScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const ScreenWithFooter(
      child: Text('Trợ lý mua sắm — chưa dựng (bước 4)'),
    );
  }
}
