// lib/core/settings_providers.dart
// Riverpod StreamProviders dùng chung cho các doc cấu hình `settings/*`.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/chat_daily_usage.dart';
import '../models/chatbot_settings.dart';
import '../models/operations_settings.dart';
import '../models/store_settings.dart';
import '../models/voucher_settings.dart';
import 'firebase_providers.dart';

/// Cấu hình Chatbot AI (`settings/chatbot`), fallback về [ChatbotSettings.defaults].
final chatbotSettingsProvider = StreamProvider<ChatbotSettings>((ref) {
  return ref
      .watch(firestoreProvider)
      .collection('settings')
      .doc('chatbot')
      .snapshots()
      .map((doc) => doc.exists && doc.data() != null
          ? ChatbotSettings.fromFirestore(doc.data()!)
          : ChatbotSettings.defaults());
});

/// Cấu hình Voucher / Mã giảm giá (`settings/vouchers`), fallback về [VoucherSettings.defaults].
final voucherSettingsProvider = StreamProvider<VoucherSettings>((ref) {
  return ref
      .watch(firestoreProvider)
      .collection('settings')
      .doc('vouchers')
      .snapshots()
      .map((doc) => doc.exists && doc.data() != null
          ? VoucherSettings.fromFirestore(doc.data()!)
          : VoucherSettings.defaults());
});

/// Cấu hình vận hành (`settings/operations`), fallback về [OperationsSettings.defaults].
final operationsSettingsProvider = StreamProvider<OperationsSettings>((ref) {
  return ref
      .watch(firestoreProvider)
      .collection('settings')
      .doc('operations')
      .snapshots()
      .map((doc) => doc.exists && doc.data() != null
          ? OperationsSettings.fromFirestore(doc.data()!)
          : OperationsSettings.defaults());
});

/// Cấu hình cửa hàng (settings/store).
final storeSettingsProvider = StreamProvider<StoreSettings?>((ref) {
  return ref
      .watch(firestoreProvider)
      .collection('settings')
      .doc('store')
      .snapshots()
      .map((doc) => doc.exists && doc.data() != null
          ? StoreSettings.fromFirestore(doc.data()!)
          : null);
});

/// Thống kê token Chatbot theo ngày (`chat_usage/{yyyy-MM-dd}`, 60 ngày gần nhất).
final chatDailyUsageProvider = StreamProvider<List<ChatDailyUsage>>((ref) {
  return ref
      .watch(firestoreProvider)
      .collection('chat_usage')
      .limit(60)
      .snapshots()
      .map((snap) {
        final list = snap.docs
            .map((doc) => ChatDailyUsage.fromFirestore(doc.id, doc.data()))
            .toList()
          ..sort((a, b) => b.dateId.compareTo(a.dateId));
        return list;
      });
});
