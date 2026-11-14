// lib/models/voucher_settings.dart
// Cấu hình Voucher / Mã giảm giá — map doc cố định `settings/vouchers`.

import 'package:cloud_firestore/cloud_firestore.dart';

class VoucherItemConfig {
  final String code;
  final String title;
  final String subtitle;
  final String badge;
  final num discountAmount;
  final num minOrderAmount;
  final bool enabled;

  const VoucherItemConfig({
    required this.code,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.discountAmount,
    required this.minOrderAmount,
    this.enabled = true,
  });

  factory VoucherItemConfig.fromMap(Map<String, dynamic> data) {
    return VoucherItemConfig(
      code: data['code'] is String ? (data['code'] as String).trim() : '',
      title: data['title'] is String ? data['title'] as String : '',
      subtitle: data['subtitle'] is String ? data['subtitle'] as String : '',
      badge: data['badge'] is String ? data['badge'] as String : '',
      discountAmount: (data['discount_amount'] as num?) ?? 0,
      minOrderAmount: (data['min_order_amount'] as num?) ?? 0,
      enabled: data['enabled'] is bool ? data['enabled'] as bool : true,
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'code': code.trim().toUpperCase(),
        'title': title.trim(),
        'subtitle': subtitle.trim(),
        'badge': badge.trim(),
        'discount_amount': discountAmount,
        'min_order_amount': minOrderAmount,
        'enabled': enabled,
      };

  bool isEligible(num subtotal) =>
      enabled && subtotal > 0 && subtotal >= minOrderAmount;

  num remainingToUnlock(num subtotal) =>
      subtotal >= minOrderAmount ? 0 : (minOrderAmount - subtotal);

  num calculateDiscount(num subtotal) {
    if (!isEligible(subtotal)) return 0;
    return discountAmount > subtotal ? subtotal : discountAmount;
  }

  VoucherItemConfig copyWith({
    String? code,
    String? title,
    String? subtitle,
    String? badge,
    num? discountAmount,
    num? minOrderAmount,
    bool? enabled,
  }) {
    return VoucherItemConfig(
      code: code ?? this.code,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      badge: badge ?? this.badge,
      discountAmount: discountAmount ?? this.discountAmount,
      minOrderAmount: minOrderAmount ?? this.minOrderAmount,
      enabled: enabled ?? this.enabled,
    );
  }
}

class VoucherSettings {
  final bool enabled;
  final String? defaultVoucherCode;
  final List<VoucherItemConfig> items;
  final DateTime? updatedAt;

  const VoucherSettings({
    required this.enabled,
    this.defaultVoucherCode,
    required this.items,
    this.updatedAt,
  });

  factory VoucherSettings.defaults() => const VoucherSettings(
        enabled: true,
        defaultVoucherCode: 'DHHFLASH2026',
        items: [
          VoucherItemConfig(
            code: 'DHHFLASH2026',
            title: 'Giảm 100.000₫',
            subtitle: 'Áp dụng cho mọi đơn hàng linh kiện & thiết bị',
            badge: 'Flash Sale',
            discountAmount: 100000,
            minOrderAmount: 0,
          ),
          VoucherItemConfig(
            code: 'DHHTECH250K',
            title: 'Giảm 250.000₫',
            subtitle: 'Đơn hàng tối thiểu từ 10.000.000₫',
            badge: 'Đơn từ 10Tr',
            discountAmount: 250000,
            minOrderAmount: 10000000,
          ),
          VoucherItemConfig(
            code: 'DHHPRO500K',
            title: 'Giảm 500.000₫',
            subtitle: 'Đơn hàng tối thiểu từ 25.000.000₫',
            badge: 'Đơn từ 25Tr',
            discountAmount: 500000,
            minOrderAmount: 25000000,
          ),
          VoucherItemConfig(
            code: 'DHHVIP1TR',
            title: 'Giảm 1.000.000₫',
            subtitle: 'Đơn hàng tối thiểu từ 50.000.000₫',
            badge: 'Siêu ưu đãi',
            discountAmount: 1000000,
            minOrderAmount: 50000000,
          ),
        ],
      );

  factory VoucherSettings.fromFirestore(Map<String, dynamic> data) {
    final fallback = VoucherSettings.defaults();

    List<VoucherItemConfig> parseItems(dynamic raw) {
      if (raw is List) {
        return raw
            .whereType<Map>()
            .map((m) => VoucherItemConfig.fromMap(Map<String, dynamic>.from(m)))
            .where((item) => item.code.isNotEmpty)
            .toList();
      }
      return fallback.items;
    }

    String? parseDefaultCode() {
      if (!data.containsKey('default_voucher_code')) {
        return fallback.defaultVoucherCode;
      }
      final raw = data['default_voucher_code'];
      if (raw is String) {
        final trimmed = raw.trim();
        return trimmed.isEmpty ? null : trimmed;
      }
      return null;
    }

    return VoucherSettings(
      enabled: data['enabled'] is bool ? data['enabled'] as bool : fallback.enabled,
      defaultVoucherCode: parseDefaultCode(),
      items: data.containsKey('items') ? parseItems(data['items']) : fallback.items,
      updatedAt: data['updated_at'] is Timestamp
          ? (data['updated_at'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'enabled': enabled,
        'default_voucher_code': defaultVoucherCode?.trim(),
        'items': items.map((e) => e.toMap()).toList(),
      };

  VoucherSettings copyWith({
    bool? enabled,
    String? defaultVoucherCode,
    bool clearDefaultVoucherCode = false,
    List<VoucherItemConfig>? items,
    DateTime? updatedAt,
  }) {
    return VoucherSettings(
      enabled: enabled ?? this.enabled,
      defaultVoucherCode: clearDefaultVoucherCode
          ? null
          : (defaultVoucherCode ?? this.defaultVoucherCode),
      items: items ?? this.items,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
