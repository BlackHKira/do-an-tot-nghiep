// lib/features/shell/chat_fab.dart
// Nút chatbot nổi — góc phải dưới MỌI màn khách (prototype §5.11).
// Bản này mở màn chat riêng (/chat); khung nổi trong màn đưa sang bước
// chat của giai đoạn 4.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';

class ChatFab extends StatelessWidget {
  const ChatFab({super.key});

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      backgroundColor: AppColors.brand600,
      tooltip: 'Trợ lý mua sắm',
      onPressed: () => context.push('/chat'),
      child: const Icon(Icons.smart_toy_outlined, color: Colors.white),
    );
  }
}
