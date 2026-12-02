// lib/features/catalog/trade_in_estimator.dart
// Bộ công cụ Định giá Thu Cũ Đổi Mới (Trade-In Estimator) 3 bước tương tác
// dùng chung cho Trang chủ, Trang Chi tiết Sản phẩm và Màn hình Đặt hàng.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/product.dart';
import '../shell/customer_ui.dart';

part 'trade_in_estimator_dialog.dart';

enum TradeInCategory {
  phone('Điện thoại', Icons.smartphone_rounded, 'dien-thoai'),
  laptop('Laptop & MacBook', Icons.laptop_mac_rounded, 'laptop'),
  tablet('Máy tính bảng', Icons.tablet_mac_rounded, 'may-tinh-bang'),
  pcComponent('Linh kiện PC & Màn hình', Icons.memory_rounded, 'linh-kien-pc');

  const TradeInCategory(this.label, this.icon, this.catalogCategoryId);
  final String label;
  final IconData icon;
  final String catalogCategoryId;
}

enum TradeInConditionGrade {
  gradeA(
    shortLabel: 'Loại A · Đẹp 99%',
    title: 'Loại A — Đẹp như mới (99%)',
    description:
        'Hoạt động hoàn hảo, màn hình không trầy xước hay ám ố, pin tốt (≥ 85%).',
    priceMultiplier: 1.0,
    subsidyMultiplier: 1.0,
  ),
  gradeB(
    shortLabel: 'Loại B · Khá 95%',
    title: 'Loại B — Trầy xước nhẹ (95%)',
    description:
        'Viền/vỏ có xước dăm nhẹ theo thời gian, màn đẹp, đủ chức năng, pin 78%–84%.',
    priceMultiplier: 0.85,
    subsidyMultiplier: 0.80,
  ),
  gradeC(
    shortLabel: 'Loại C · Cấn móp / Pin yếu',
    title: 'Loại C — Trầy cấn rõ / Pin dưới 78%',
    description:
        'Ngoại hình cấn móp hoặc pin báo bảo trì, nhưng máy vẫn lên nguồn và dùng bình thường.',
    priceMultiplier: 0.68,
    subsidyMultiplier: 0.50,
  );

  const TradeInConditionGrade({
    required this.shortLabel,
    required this.title,
    required this.description,
    required this.priceMultiplier,
    required this.subsidyMultiplier,
  });

  final String shortLabel;
  final String title;
  final String description;
  final double priceMultiplier;
  final double subsidyMultiplier;
}

class TradeInStorageOption {
  const TradeInStorageOption({
    required this.label,
    required this.priceBonus,
  });

  final String label;
  final num priceBonus;
}

class TradeInDeviceModel {
  const TradeInDeviceModel({
    required this.id,
    required this.name,
    required this.category,
    required this.baseTradeInPrice,
    required this.maxSubsidy,
    required this.storageOptions,
  });

  final String id;
  final String name;
  final TradeInCategory category;
  final num baseTradeInPrice;
  final num maxSubsidy;
  final List<TradeInStorageOption> storageOptions;
}

class TradeInQuote {
  const TradeInQuote({
    required this.quoteCode,
    required this.device,
    required this.selectedStorage,
    required this.condition,
    required this.hasBox,
    required this.hasCharger,
    required this.hasWarranty,
    required this.estimatedTradeInValue,
    required this.subsidyAmount,
    required this.createdAt,
  });

  final String quoteCode;
  final TradeInDeviceModel device;
  final TradeInStorageOption selectedStorage;
  final TradeInConditionGrade condition;
  final bool hasBox;
  final bool hasCharger;
  final bool hasWarranty;
  final num estimatedTradeInValue;
  final num subsidyAmount;
  final DateTime createdAt;

  /// Tổng giá trị thu cũ + trợ giá DHHShop (trừ vào máy mới).
  num get totalCredit => estimatedTradeInValue + subsidyAmount;

  /// Số tiền khách dự kiến chỉ cần bù thêm khi lên đời sản phẩm có giá [newProductPrice].
  num netPayableFor(num newProductPrice) {
    final diff = newProductPrice - totalCredit;
    return diff > 0 ? diff : 0;
  }

  /// Tóm tắt gọn (≤ 180 ký tự) để tự động đính kèm vào ghi chú đơn hàng tại Checkout.
  String toOrderNoteSummary() {
    final accs = <String>[
      if (hasBox) 'Hộp',
      if (hasCharger) 'Sạc zin',
      if (hasWarranty) 'Còn BH',
    ];
    final accText = accs.isEmpty ? 'Chỉ thân máy' : accs.join('+');
    return '[THU CŨ ĐỔI MỚI $quoteCode] ${device.name} (${selectedStorage.label}, ${condition.shortLabel}, $accText) — Dự kiến thu+trợ giá: ${formatPrice(totalCredit)}. KTV kiểm tra & thu máy tại nhà.';
  }
}

class TradeInCatalog {
  const TradeInCatalog._();

  static const num maxSubsidyCap = 2500000;
  static const num boxBonus = 200000;
  static const num chargerBonus = 300000;
  static const num warrantyBonus = 500000;

  static const _phoneStorage = [
    TradeInStorageOption(label: '128GB', priceBonus: 0),
    TradeInStorageOption(label: '256GB', priceBonus: 1200000),
    TradeInStorageOption(label: '512GB / 1TB', priceBonus: 2400000),
  ];

  static const _laptopStorage = [
    TradeInStorageOption(label: '8GB / 256GB SSD', priceBonus: 0),
    TradeInStorageOption(label: '16GB / 512GB SSD', priceBonus: 1800000),
    TradeInStorageOption(label: '32GB / 1TB SSD', priceBonus: 3200000),
  ];

  static const _tabletStorage = [
    TradeInStorageOption(label: '64GB / 128GB Wi-Fi', priceBonus: 0),
    TradeInStorageOption(label: '256GB Wi-Fi / 5G', priceBonus: 1200000),
    TradeInStorageOption(label: '512GB+ Cellular', priceBonus: 2200000),
  ];

  static const _pcTierStorage = [
    TradeInStorageOption(label: 'Bản Tiêu chuẩn', priceBonus: 0),
    TradeInStorageOption(label: 'Bản OC / Custom Fan', priceBonus: 600000),
    TradeInStorageOption(label: 'Bản Flagship / Fullbox', priceBonus: 1200000),
  ];

  static const List<TradeInDeviceModel> devices = [
    // Điện thoại
    TradeInDeviceModel(
      id: 'ip_15_pm',
      name: 'iPhone 15 Pro Max',
      category: TradeInCategory.phone,
      baseTradeInPrice: 21500000,
      maxSubsidy: 2500000,
      storageOptions: _phoneStorage,
    ),
    TradeInDeviceModel(
      id: 'ip_15_pro',
      name: 'iPhone 15 Pro',
      category: TradeInCategory.phone,
      baseTradeInPrice: 18000000,
      maxSubsidy: 2200000,
      storageOptions: _phoneStorage,
    ),
    TradeInDeviceModel(
      id: 'ip_14_pm',
      name: 'iPhone 14 Pro Max',
      category: TradeInCategory.phone,
      baseTradeInPrice: 15500000,
      maxSubsidy: 2000000,
      storageOptions: _phoneStorage,
    ),
    TradeInDeviceModel(
      id: 'ip_14_pro',
      name: 'iPhone 14 Pro',
      category: TradeInCategory.phone,
      baseTradeInPrice: 13200000,
      maxSubsidy: 1800000,
      storageOptions: _phoneStorage,
    ),
    TradeInDeviceModel(
      id: 'ip_13_pm',
      name: 'iPhone 13 Pro Max',
      category: TradeInCategory.phone,
      baseTradeInPrice: 11800000,
      maxSubsidy: 1500000,
      storageOptions: _phoneStorage,
    ),
    TradeInDeviceModel(
      id: 'ip_13',
      name: 'iPhone 13',
      category: TradeInCategory.phone,
      baseTradeInPrice: 8800000,
      maxSubsidy: 1200000,
      storageOptions: _phoneStorage,
    ),
    TradeInDeviceModel(
      id: 's24_ultra',
      name: 'Samsung Galaxy S24 Ultra',
      category: TradeInCategory.phone,
      baseTradeInPrice: 17500000,
      maxSubsidy: 2500000,
      storageOptions: _phoneStorage,
    ),
    TradeInDeviceModel(
      id: 's23_ultra',
      name: 'Samsung Galaxy S23 Ultra',
      category: TradeInCategory.phone,
      baseTradeInPrice: 12800000,
      maxSubsidy: 2000000,
      storageOptions: _phoneStorage,
    ),
    TradeInDeviceModel(
      id: 'z_fold_5',
      name: 'Samsung Galaxy Z Fold5',
      category: TradeInCategory.phone,
      baseTradeInPrice: 15000000,
      maxSubsidy: 2500000,
      storageOptions: _phoneStorage,
    ),

    // Laptop & MacBook
    TradeInDeviceModel(
      id: 'mbp_14_m3',
      name: 'MacBook Pro 14" M3',
      category: TradeInCategory.laptop,
      baseTradeInPrice: 26000000,
      maxSubsidy: 2500000,
      storageOptions: _laptopStorage,
    ),
    TradeInDeviceModel(
      id: 'mbp_14_m2',
      name: 'MacBook Pro 14" M2',
      category: TradeInCategory.laptop,
      baseTradeInPrice: 22000000,
      maxSubsidy: 2500000,
      storageOptions: _laptopStorage,
    ),
    TradeInDeviceModel(
      id: 'mba_m2',
      name: 'MacBook Air M2 13"',
      category: TradeInCategory.laptop,
      baseTradeInPrice: 14500000,
      maxSubsidy: 2000000,
      storageOptions: _laptopStorage,
    ),
    TradeInDeviceModel(
      id: 'mba_m1',
      name: 'MacBook Air M1 13"',
      category: TradeInCategory.laptop,
      baseTradeInPrice: 10500000,
      maxSubsidy: 1500000,
      storageOptions: _laptopStorage,
    ),
    TradeInDeviceModel(
      id: 'rog_strix',
      name: 'ASUS ROG Strix G16 / G15',
      category: TradeInCategory.laptop,
      baseTradeInPrice: 15500000,
      maxSubsidy: 2000000,
      storageOptions: _laptopStorage,
    ),
    TradeInDeviceModel(
      id: 'legion_5',
      name: 'Lenovo Legion 5 / Slim 5',
      category: TradeInCategory.laptop,
      baseTradeInPrice: 13500000,
      maxSubsidy: 1800000,
      storageOptions: _laptopStorage,
    ),
    TradeInDeviceModel(
      id: 'dell_xps_13',
      name: 'Dell XPS 13 / XPS 15',
      category: TradeInCategory.laptop,
      baseTradeInPrice: 14000000,
      maxSubsidy: 1800000,
      storageOptions: _laptopStorage,
    ),

    // Máy tính bảng
    TradeInDeviceModel(
      id: 'ipad_pro_m2',
      name: 'iPad Pro 11" / 12.9" M2',
      category: TradeInCategory.tablet,
      baseTradeInPrice: 15500000,
      maxSubsidy: 1800000,
      storageOptions: _tabletStorage,
    ),
    TradeInDeviceModel(
      id: 'ipad_air_5',
      name: 'iPad Air 5 M1',
      category: TradeInCategory.tablet,
      baseTradeInPrice: 9200000,
      maxSubsidy: 1200000,
      storageOptions: _tabletStorage,
    ),
    TradeInDeviceModel(
      id: 'tab_s9',
      name: 'Samsung Galaxy Tab S9',
      category: TradeInCategory.tablet,
      baseTradeInPrice: 10800000,
      maxSubsidy: 1500000,
      storageOptions: _tabletStorage,
    ),

    // Linh kiện PC & Màn hình
    TradeInDeviceModel(
      id: 'rtx_4070',
      name: 'VGA NVIDIA RTX 4070 / Super',
      category: TradeInCategory.pcComponent,
      baseTradeInPrice: 11500000,
      maxSubsidy: 1500000,
      storageOptions: _pcTierStorage,
    ),
    TradeInDeviceModel(
      id: 'rtx_3080',
      name: 'VGA NVIDIA RTX 3080 10GB',
      category: TradeInCategory.pcComponent,
      baseTradeInPrice: 8200000,
      maxSubsidy: 1200000,
      storageOptions: _pcTierStorage,
    ),
    TradeInDeviceModel(
      id: 'rtx_3060',
      name: 'VGA NVIDIA RTX 3060 12GB',
      category: TradeInCategory.pcComponent,
      baseTradeInPrice: 4600000,
      maxSubsidy: 800000,
      storageOptions: _pcTierStorage,
    ),
    TradeInDeviceModel(
      id: 'cpu_i7_13700k',
      name: 'CPU Intel Core i7-13700K / Ryzen 7 7800X3D',
      category: TradeInCategory.pcComponent,
      baseTradeInPrice: 6500000,
      maxSubsidy: 1000000,
      storageOptions: _pcTierStorage,
    ),
    TradeInDeviceModel(
      id: 'monitor_27_2k',
      name: 'Màn hình LG UltraGear / Dell UltraSharp 27" 2K',
      category: TradeInCategory.pcComponent,
      baseTradeInPrice: 4200000,
      maxSubsidy: 700000,
      storageOptions: _pcTierStorage,
    ),
  ];

  static List<TradeInDeviceModel> byCategory(TradeInCategory category) =>
      devices.where((d) => d.category == category).toList();

  static num _roundTo50k(num value) => (value / 50000).round() * 50000;

  /// Tính phiếu định giá máy cũ + trợ giá lên đời chuẩn xác.
  static TradeInQuote calculateQuote({
    required TradeInDeviceModel device,
    required TradeInStorageOption storage,
    required TradeInConditionGrade condition,
    bool hasBox = false,
    bool hasCharger = false,
    bool hasWarranty = false,
    DateTime? now,
  }) {
    final ts = now ?? DateTime.now();
    final baseWithStorage = device.baseTradeInPrice + storage.priceBonus;
    final conditionedPrice = _roundTo50k(
      baseWithStorage * condition.priceMultiplier,
    );
    final accessoryBonus = (hasBox ? boxBonus : 0) +
        (hasCharger ? chargerBonus : 0) +
        (hasWarranty ? warrantyBonus : 0);
    final estimatedTradeIn = conditionedPrice + accessoryBonus;

    final rawSubsidy = _roundTo50k(
      device.maxSubsidy * condition.subsidyMultiplier,
    );
    final cappedSubsidy =
        rawSubsidy > maxSubsidyCap ? maxSubsidyCap : rawSubsidy;

    final codeSuffix =
        (ts.millisecondsSinceEpoch % 1000000).toString().padLeft(6, '0');

    return TradeInQuote(
      quoteCode: 'TI-$codeSuffix',
      device: device,
      selectedStorage: storage,
      condition: condition,
      hasBox: hasBox,
      hasCharger: hasCharger,
      hasWarranty: hasWarranty,
      estimatedTradeInValue: estimatedTradeIn,
      subsidyAmount: cappedSubsidy,
      createdAt: ts,
    );
  }
}

class TradeInQuoteNotifier extends Notifier<TradeInQuote?> {
  @override
  TradeInQuote? build() => null;

  void saveQuote(TradeInQuote quote) => state = quote;

  void clearQuote() => state = null;
}

final activeTradeInQuoteProvider =
    NotifierProvider<TradeInQuoteNotifier, TradeInQuote?>(
  TradeInQuoteNotifier.new,
);

/// Mở hộp thoại Định giá Thu Cũ Đổi Mới 3 bước.
Future<TradeInQuote?> showTradeInEstimatorDialog(
  BuildContext context,
  WidgetRef ref, {
  Product? targetProduct,
  num? targetPrice,
}) {
  return showDialog<TradeInQuote>(
    context: context,
    builder: (_) => _TradeInEstimatorDialog(
      existingQuote: ref.read(activeTradeInQuoteProvider),
      targetProduct: targetProduct,
      targetPrice: targetPrice ?? targetProduct?.price,
      onApply: (quote) {
        ref.read(activeTradeInQuoteProvider.notifier).saveQuote(quote);
      },
    ),
  );
}

