// lib/core/sepay_service.dart
// Dịch vụ tích hợp SePAY đối soát giao dịch chuyển khoản VietQR tự động.

import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import '../models/order.dart';

class SepayTransaction {
  final int id;
  final String bankBrandName;
  final String accountNumber;
  final String transactionDate;
  final num amountIn;
  final String transactionContent;
  final String referenceNumber;

  const SepayTransaction({
    required this.id,
    required this.bankBrandName,
    required this.accountNumber,
    required this.transactionDate,
    required this.amountIn,
    required this.transactionContent,
    required this.referenceNumber,
  });

  factory SepayTransaction.fromJson(Map<String, dynamic> json) {
    num parseAmount(dynamic val) {
      if (val is num) return val;
      if (val is String) {
        return num.tryParse(val.replaceAll(',', '').trim()) ?? 0;
      }
      return 0;
    }

    return SepayTransaction(
      id: json['id'] is int ? json['id'] as int : (int.tryParse(json['id']?.toString() ?? '') ?? 0),
      bankBrandName: json['bank_brand_name']?.toString() ?? '',
      accountNumber: json['account_number']?.toString() ?? '',
      transactionDate: json['transaction_date']?.toString() ?? '',
      amountIn: parseAmount(json['amount_in']),
      transactionContent: json['transaction_content']?.toString() ?? '',
      referenceNumber: json['reference_number']?.toString() ?? '',
    );
  }
}

enum SepayMatchStatus {
  /// Chưa tìm thấy giao dịch nào khớp mã đơn hàng.
  none,

  /// Đã nhận được tiền nhưng tổng số tiền chuyển vào nhỏ hơn tổng đơn hàng.
  underpaid,

  /// Đã nhận đủ hoặc dư so với tổng tiền đơn hàng.
  paid,
}

class SepayPaymentCheckResult {
  const SepayPaymentCheckResult({
    required this.status,
    required this.expectedTotal,
    required this.totalReceived,
    required this.matchedTransactions,
    this.apiReachable = true,
    this.traceId = '',
    this.checkedAt,
  });

  final SepayMatchStatus status;
  final num expectedTotal;
  final num totalReceived;
  final List<SepayTransaction> matchedTransactions;
  final bool apiReachable;
  final String traceId;
  final DateTime? checkedAt;

  num get remainingAmount =>
      expectedTotal > totalReceived ? (expectedTotal - totalReceived) : 0;

  num get overpaidAmount =>
      totalReceived > expectedTotal ? (totalReceived - expectedTotal) : 0;

  bool get isUnderpaid => status == SepayMatchStatus.underpaid;
  bool get isPaid => status == SepayMatchStatus.paid;
  bool get isOverpaid => isPaid && overpaidAmount > 0;

  SepayTransaction? get latestTransaction =>
      matchedTransactions.isNotEmpty ? matchedTransactions.first : null;
}

class SepayService {
  const SepayService._();

  static const String _envApiKey = String.fromEnvironment('SEPAY_API_KEY', defaultValue: '');
  static const String _envProxyUrl = String.fromEnvironment('SEPAY_PROXY_URL', defaultValue: '');

  static String normalizeProxyUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    return 'https://$trimmed';
  }

  /// Kiểm tra xem hệ thống đã cấu hình Proxy trung gian (SEPAY_PROXY_URL hoặc
  /// proxy local trên Web) để giữ `SEPAY_API_KEY` ở phía máy chủ hay chưa.
  static bool get hasProxyConfigured {
    if (normalizeProxyUrl(_envProxyUrl).isNotEmpty) return true;
    if (kIsWeb) return true;
    return false;
  }

  /// Lấy SePAY API Token từ cấu hình (ưu tiên param -> biến môi trường)
  static String resolveApiKey(String? settingsKey) {
    if (settingsKey != null && settingsKey.trim().isNotEmpty) {
      return settingsKey.trim();
    }
    return _envApiKey.trim();
  }

  static String generateTraceId(Order order, {DateTime? now}) {
    final ts = now ?? DateTime.now();
    final hh = ts.hour.toString().padLeft(2, '0');
    final mm = ts.minute.toString().padLeft(2, '0');
    final ss = ts.second.toString().padLeft(2, '0');
    return 'TRC-${order.shortCode}-$hh$mm$ss';
  }

  /// Đối soát chi tiết tất cả giao dịch khớp mã đơn hàng (hỗ trợ chưa thanh toán,
  /// thanh toán thiếu + cộng dồn nhiều lần chuyển, thanh toán đủ và thanh toán thừa).
  static Future<SepayPaymentCheckResult> verifyOrderPayment({
    required Order order,
    required String apiKey,
    String? targetAccountNumber,
  }) async {
    final now = DateTime.now();
    final traceId = generateTraceId(order, now: now);
    final expectedTotal = order.total.round();
    final token = apiKey.trim();
    final proxyConfigured = hasProxyConfigured;
    if (token.isEmpty && !proxyConfigured) {
      return SepayPaymentCheckResult(
        status: SepayMatchStatus.none,
        expectedTotal: expectedTotal,
        totalReceived: 0,
        matchedTransactions: const [],
        apiReachable: false,
        traceId: traceId,
        checkedAt: now,
      );
    }

    final customProxy = normalizeProxyUrl(_envProxyUrl);
    final proxyQuery =
        'limit=50&orderCode=${Uri.encodeQueryComponent(order.shortCode)}&expected=$expectedTotal';

    final endpoints = <String>[
      if (customProxy.isNotEmpty)
        '$customProxy${customProxy.contains('?') ? '&' : '?'}$proxyQuery',
      if (kIsWeb) ...[
        'http://localhost:8787/transactions?$proxyQuery',
        'http://127.0.0.1:8787/transactions?$proxyQuery',
      ],
      if (token.isNotEmpty) ...[
        'https://my.sepay.vn/userapi/transactions/list?limit=50',
        'https://userapi.sepay.vn/v2/transactions?limit=50',
      ],
    ];

    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (token.isNotEmpty) 'Authorization': 'Bearer $token',
    };

    for (final url in endpoints) {
      try {
        final response = await http.get(
          Uri.parse(url),
          headers: headers,
        ).timeout(const Duration(seconds: 6));

        if (response.statusCode == 200) {
          final data =
              jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
          final listRaw =
              (data['data'] ?? data['transactions'] ?? data['messages'])
                  as List<dynamic>?;
          final transactions = listRaw == null
              ? const <SepayTransaction>[]
              : listRaw
                  .whereType<Map<String, dynamic>>()
                  .map(SepayTransaction.fromJson)
                  .toList();

          return evaluateTransactions(
            transactions: transactions,
            order: order,
            targetAccountNumber: targetAccountNumber,
            traceId: traceId,
            checkedAt: now,
          );
        }
      } catch (_) {
        // Thử endpoint tiếp theo nếu mạng hoặc CORS bị chặn
      }
    }

    // Fallback không dính CORS cho Staging / Production / iPhone Safari:
    // đọc danh sách giao dịch đã đồng bộ tại `settings/sepay_feed`.
    if (Firebase.apps.isNotEmpty) {
      try {
        final feedDoc = await FirebaseFirestore.instance
            .collection('settings')
            .doc('sepay_feed')
            .get()
            .timeout(const Duration(seconds: 6));
        if (feedDoc.exists) {
          final feedData = feedDoc.data() ?? const <String, dynamic>{};
          final listRaw = feedData['transactions'] as List<dynamic>?;
          if (listRaw != null) {
            final transactions = listRaw
                .whereType<Map<String, dynamic>>()
                .map(SepayTransaction.fromJson)
                .toList();
            final evalResult = evaluateTransactions(
              transactions: transactions,
              order: order,
              targetAccountNumber: targetAccountNumber,
              traceId: traceId,
              checkedAt: now,
            );
            if (evalResult.status != SepayMatchStatus.none) {
              return evalResult;
            }
            final updatedAt = feedData['updated_at'];
            final isFresh = updatedAt is Timestamp &&
                now.difference(updatedAt.toDate()).inMinutes < 2;
            if (isFresh) {
              return evalResult;
            }
            return SepayPaymentCheckResult(
              status: SepayMatchStatus.none,
              expectedTotal: expectedTotal,
              totalReceived: 0,
              matchedTransactions: const [],
              apiReachable: false,
              traceId: traceId,
              checkedAt: now,
            );
          }
        }
      } catch (_) {
        // Bỏ qua nếu không đọc được Firestore feed
      }
    }

    return SepayPaymentCheckResult(
      status: SepayMatchStatus.none,
      expectedTotal: expectedTotal,
      totalReceived: 0,
      matchedTransactions: const [],
      apiReachable: false,
      traceId: traceId,
      checkedAt: now,
    );
  }

  /// Kiểm tra số tài khoản giao dịch (hỗ trợ số đã che dấu `******3866` từ `settings/sepay_feed`).
  static bool matchesAccountNumber(String txAccount, String targetAccount) {
    final tx = txAccount.trim();
    final target = targetAccount.trim();
    if (target.isEmpty || tx.isEmpty) return true;
    if (tx == target) return true;
    if (tx.contains('*')) {
      final suffix = tx.replaceAll('*', '');
      if (suffix.length >= 4 && target.endsWith(suffix)) {
        return true;
      }
    }
    return false;
  }

  /// Hàm thuần logic dùng để đối soát danh sách giao dịch SePay với đơn hàng.
  static SepayPaymentCheckResult evaluateTransactions({
    required List<SepayTransaction> transactions,
    required Order order,
    String? targetAccountNumber,
    String? traceId,
    DateTime? checkedAt,
  }) {
    final ts = checkedAt ?? DateTime.now();
    final resolvedTraceId =
        (traceId != null && traceId.isNotEmpty) ? traceId : generateTraceId(order, now: ts);
    final searchCode = order.shortCode.toUpperCase().trim();
    final orderIdPrefix = order.id.length >= 8
        ? order.id.substring(0, 8).toUpperCase()
        : order.id.toUpperCase();
    final expectedTotal = order.total.round();
    final cleanTarget = targetAccountNumber?.trim() ?? '';

    final matched = <SepayTransaction>[];
    final seenIds = <int>{};
    num totalReceived = 0;

    for (final t in transactions) {
      if (t.amountIn <= 0) continue;
      if (t.id != 0 && !seenIds.add(t.id)) continue;

      if (!matchesAccountNumber(t.accountNumber, cleanTarget)) {
        continue;
      }

      final content = t.transactionContent.toUpperCase();
      if (content.contains(searchCode) || content.contains(orderIdPrefix)) {
        matched.add(t);
        totalReceived += t.amountIn;
      }
    }

    final SepayMatchStatus status;
    if (totalReceived <= 0) {
      status = SepayMatchStatus.none;
    } else if (totalReceived < expectedTotal) {
      status = SepayMatchStatus.underpaid;
    } else {
      status = SepayMatchStatus.paid;
    }

    return SepayPaymentCheckResult(
      status: status,
      expectedTotal: expectedTotal,
      totalReceived: totalReceived,
      matchedTransactions: matched,
      traceId: resolvedTraceId,
      checkedAt: ts,
    );
  }

  /// Tương thích ngược: trả về giao dịch đại diện khi đơn hàng đã nhận đủ tiền.
  static Future<SepayTransaction?> checkPaymentForOrder({
    required Order order,
    required String apiKey,
    String? targetAccountNumber,
  }) async {
    final result = await verifyOrderPayment(
      order: order,
      apiKey: apiKey,
      targetAccountNumber: targetAccountNumber,
    );
    if (!result.isPaid) return null;
    final latest = result.latestTransaction;
    if (latest == null) return null;
    return SepayTransaction(
      id: latest.id,
      bankBrandName: latest.bankBrandName,
      accountNumber: latest.accountNumber,
      transactionDate: latest.transactionDate,
      amountIn: result.totalReceived,
      transactionContent: latest.transactionContent,
      referenceNumber: latest.referenceNumber,
    );
  }
}
