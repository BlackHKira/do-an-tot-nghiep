// lib/features/chat/chat_screen.dart
// Màn chatbot toàn trang (/chat) — dùng chung khung `ChatPanel`.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'chat_panel.dart';

class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ChatPanel(
          onClose: () => context.canPop() ? context.pop() : context.go('/'),
        ),
      ),
    );
  }
}
