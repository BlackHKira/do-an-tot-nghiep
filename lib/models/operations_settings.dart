// lib/models/operations_settings.dart
// Cấu hình vận hành — map doc cố định `settings/operations`.

import 'package:cloud_firestore/cloud_firestore.dart';

class OperationsSettings {
  final int lowStockThreshold;
  final bool allowCod;
  final bool allowBankTransfer;
  final bool enableVatInvoice;
  final double vatRatePercent;
  final int autoCancelUnpaidHours;
  final int maxCartQuantityPerItem;
  final DateTime? updatedAt;

  const OperationsSettings({
    required this.lowStockThreshold,
    required this.allowCod,
    required this.allowBankTransfer,
    required this.enableVatInvoice,
    required this.vatRatePercent,
    required this.autoCancelUnpaidHours,
    required this.maxCartQuantityPerItem,
    this.updatedAt,
  });

  factory OperationsSettings.defaults() => const OperationsSettings(
        lowStockThreshold: 5,
        allowCod: true,
        allowBankTransfer: true,
        enableVatInvoice: true,
        vatRatePercent: 10.0,
        autoCancelUnpaidHours: 24,
        maxCartQuantityPerItem: 10,
      );

  factory OperationsSettings.fromFirestore(Map<String, dynamic> data) {
    final fallback = OperationsSettings.defaults();
    return OperationsSettings(
      lowStockThreshold: data['low_stock_threshold'] is num
          ? (data['low_stock_threshold'] as num).toInt().clamp(1, 1000)
          : fallback.lowStockThreshold,
      allowCod: data['allow_cod'] is bool
          ? data['allow_cod'] as bool
          : fallback.allowCod,
      allowBankTransfer: data['allow_bank_transfer'] is bool
          ? data['allow_bank_transfer'] as bool
          : fallback.allowBankTransfer,
      enableVatInvoice: data['enable_vat_invoice'] is bool
          ? data['enable_vat_invoice'] as bool
          : fallback.enableVatInvoice,
      vatRatePercent: data['vat_rate_percent'] is num
          ? (data['vat_rate_percent'] as num).toDouble().clamp(0.0, 100.0)
          : fallback.vatRatePercent,
      autoCancelUnpaidHours: data['auto_cancel_unpaid_hours'] is num
          ? (data['auto_cancel_unpaid_hours'] as num).toInt().clamp(1, 720)
          : fallback.autoCancelUnpaidHours,
      maxCartQuantityPerItem: data['max_cart_quantity_per_item'] is num
          ? (data['max_cart_quantity_per_item'] as num).toInt().clamp(1, 999)
          : fallback.maxCartQuantityPerItem,
      updatedAt: data['updated_at'] is Timestamp
          ? (data['updated_at'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'low_stock_threshold': lowStockThreshold,
        'allow_cod': allowCod,
        'allow_bank_transfer': allowBankTransfer,
        'enable_vat_invoice': enableVatInvoice,
        'vat_rate_percent': vatRatePercent,
        'auto_cancel_unpaid_hours': autoCancelUnpaidHours,
        'max_cart_quantity_per_item': maxCartQuantityPerItem,
      };

  OperationsSettings copyWith({
    int? lowStockThreshold,
    bool? allowCod,
    bool? allowBankTransfer,
    bool? enableVatInvoice,
    double? vatRatePercent,
    int? autoCancelUnpaidHours,
    int? maxCartQuantityPerItem,
    DateTime? updatedAt,
  }) {
    return OperationsSettings(
      lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
      allowCod: allowCod ?? this.allowCod,
      allowBankTransfer: allowBankTransfer ?? this.allowBankTransfer,
      enableVatInvoice: enableVatInvoice ?? this.enableVatInvoice,
      vatRatePercent: vatRatePercent ?? this.vatRatePercent,
      autoCancelUnpaidHours:
          autoCancelUnpaidHours ?? this.autoCancelUnpaidHours,
      maxCartQuantityPerItem:
          maxCartQuantityPerItem ?? this.maxCartQuantityPerItem,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
