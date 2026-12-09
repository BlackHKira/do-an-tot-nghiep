// lib/models/chat_daily_usage.dart
// Thống kê lượng token Gemini sử dụng theo ngày — map doc `chat_usage/{yyyy-MM-dd}`.

import 'package:cloud_firestore/cloud_firestore.dart';

class ChatDailyUsage {
  final String dateId;
  final int promptTokens;
  final int candidatesTokens;
  final int totalTokens;
  final int requestCount;
  final DateTime? updatedAt;

  const ChatDailyUsage({
    required this.dateId,
    this.promptTokens = 0,
    this.candidatesTokens = 0,
    this.totalTokens = 0,
    this.requestCount = 0,
    this.updatedAt,
  });

  factory ChatDailyUsage.fromFirestore(
    String id,
    Map<String, dynamic> data,
  ) {
    int readInt(String key) {
      final v = data[key];
      if (v is int) return v < 0 ? 0 : v;
      if (v is num) return v.toInt() < 0 ? 0 : v.toInt();
      return 0;
    }

    return ChatDailyUsage(
      dateId: (data['date'] is String && (data['date'] as String).isNotEmpty)
          ? data['date'] as String
          : id,
      promptTokens: readInt('prompt_tokens'),
      candidatesTokens: readInt('candidates_tokens'),
      totalTokens: readInt('total_tokens'),
      requestCount: readInt('request_count'),
      updatedAt: data['updated_at'] is Timestamp
          ? (data['updated_at'] as Timestamp).toDate()
          : null,
    );
  }
}
