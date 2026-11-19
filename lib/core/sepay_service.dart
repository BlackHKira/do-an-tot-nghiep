// lib/core/sepay_service.dart
// Dịch vụ tích hợp SePAY đối soát giao dịch chuyển khoản VietQR tự động.

import 'dart:convert';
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

class SepayService {
  const SepayService._();

  static const String _envApiKey = String.fromEnvironment('SEPAY_API_KEY', defaultValue: '');
  static const String _envProxyUrl = String.fromEnvironment('SEPAY_PROXY_URL', defaultValue: '');

  /// Lấy SePAY API Token từ cấu hình (ưu tiên param -> biến môi trường)
  static String resolveApiKey(String? settingsKey) {
    if (settingsKey != null && settingsKey.trim().isNotEmpty) {
      return settingsKey.trim();
    }
    return _envApiKey.trim();
  }

  /// Gọi SePAY API kiểm tra xem có giao dịch chuyển khoản nào khớp với đơn hàng không
  static Future<SepayTransaction?> checkPaymentForOrder({
    required Order order,
    required String apiKey,
    String? targetAccountNumber,
  }) async {
    final token = apiKey.trim();
    if (token.isEmpty) return null;

    final customProxy = _envProxyUrl.trim();
    final isLocalWeb = kIsWeb &&
        (Uri.base.host == 'localhost' || Uri.base.host == '127.0.0.1');

    final endpoints = <String>[
      if (customProxy.isNotEmpty)
        '$customProxy${customProxy.contains('?') ? '&' : '?'}limit=20',
      if (isLocalWeb) ...[
        'http://localhost:8787/transactions?limit=20',
        'http://127.0.0.1:8787/transactions?limit=20',
      ],
      'https://userapi.sepay.vn/v2/transactions?limit=20',
      'https://my.sepay.vn/userapi/transactions/list?limit=20',
    ];

    for (final url in endpoints) {
      try {
        final response = await http.get(
          Uri.parse(url),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
        ).timeout(const Duration(seconds: 10));

        if (response.statusCode == 200) {
          final data = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
          final listRaw = (data['data'] ?? data['transactions'] ?? data['messages']) as List<dynamic>?;
          if (listRaw != null && listRaw.isNotEmpty) {
            final transactions = listRaw
                .whereType<Map<String, dynamic>>()
                .map(SepayTransaction.fromJson)
                .toList();

            final matched = _findMatching(
              transactions: transactions,
              order: order,
              targetAccountNumber: targetAccountNumber,
            );
            if (matched != null) return matched;
          }
        }
      } catch (_) {
        // Thử endpoint tiếp theo nếu mạng hoặc DNS lỗi
      }
    }

    return null;
  }

  static SepayTransaction? _findMatching({
    required List<SepayTransaction> transactions,
    required Order order,
    String? targetAccountNumber,
  }) {
    final searchCode = order.shortCode.toUpperCase().trim();
    final orderIdPrefix = order.id.length >= 8
        ? order.id.substring(0, 8).toUpperCase()
        : order.id.toUpperCase();
    final expectedTotal = order.total.round();

    for (final t in transactions) {
      if (t.amountIn <= 0) continue;

      // Kiểm tra STK nếu có
      if (targetAccountNumber != null && targetAccountNumber.trim().isNotEmpty) {
        final cleanTarget = targetAccountNumber.trim();
        if (t.accountNumber.isNotEmpty && t.accountNumber != cleanTarget) {
          continue;
        }
      }

      // Kiểm tra số tiền: phải bằng hoặc lớn hơn tổng tiền đơn hàng (cho phép khách chuyển dư)
      if (t.amountIn < expectedTotal) {
        continue;
      }

      // Kiểm tra nội dung chuyển khoản: chứa mã ngắn (vd DHHABC1234) hoặc mã đơn
      final content = t.transactionContent.toUpperCase();
      if (content.contains(searchCode) || content.contains(orderIdPrefix)) {
        return t;
      }
    }

    return null;
  }
}
