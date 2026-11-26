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

class _TradeInEstimatorDialog extends StatefulWidget {
  const _TradeInEstimatorDialog({
    required this.onApply,
    this.existingQuote,
    this.targetProduct,
    this.targetPrice,
  });

  final TradeInQuote? existingQuote;
  final Product? targetProduct;
  final num? targetPrice;
  final ValueChanged<TradeInQuote> onApply;

  @override
  State<_TradeInEstimatorDialog> createState() => _TradeInEstimatorDialogState();
}

class _TradeInEstimatorDialogState extends State<_TradeInEstimatorDialog> {
  int _step = 0; // 0: Chọn máy, 1: Tình trạng & Phụ kiện, 2: Kết quả định giá
  late TradeInCategory _category;
  late TradeInDeviceModel _device;
  late TradeInStorageOption _storage;
  TradeInConditionGrade _condition = TradeInConditionGrade.gradeA;
  bool _hasBox = true;
  bool _hasCharger = true;
  bool _hasWarranty = false;
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    final prev = widget.existingQuote;
    if (prev != null) {
      _category = prev.device.category;
      _device = prev.device;
      _storage = prev.selectedStorage;
      _condition = prev.condition;
      _hasBox = prev.hasBox;
      _hasCharger = prev.hasCharger;
      _hasWarranty = prev.hasWarranty;
    } else {
      _category = TradeInCategory.phone;
      _device = TradeInCatalog.byCategory(_category).first;
      _storage = _device.storageOptions.first;
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  TradeInQuote get _currentQuote => TradeInCatalog.calculateQuote(
        device: _device,
        storage: _storage,
        condition: _condition,
        hasBox: _hasBox,
        hasCharger: _hasCharger,
        hasWarranty: _hasWarranty,
      );

  void _selectCategory(TradeInCategory cat) {
    final list = TradeInCatalog.byCategory(cat);
    setState(() {
      _category = cat;
      _searchCtrl.clear();
      _searchQuery = '';
      if (list.isNotEmpty) {
        _device = list.first;
        _storage = _device.storageOptions.first;
      }
    });
  }

  void _selectDevice(TradeInDeviceModel model) {
    setState(() {
      _device = model;
      _storage = model.storageOptions.first;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 600;
    final quote = _currentQuote;

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(
        horizontal: isMobile ? 12 : 24,
        vertical: isMobile ? 16 : 24,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 680),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 14),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.navyPrimary, AppColors.brand700],
                ),
                borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.autorenew_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Định giá Thu Cũ Đổi Mới',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Trợ giá lên đời đến 2.500.000₫ · Kiểm tra & thu máy tại nhà',
                          style: TextStyle(
                            color: Color(0xFFE0E7FF),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // 3-step indicator
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: const BoxDecoration(
                color: AppColors.surfaceLow,
                border: Border(bottom: BorderSide(color: AppColors.line)),
              ),
              child: Row(
                children: [
                  _stepPill(0, '1. Chọn máy cũ'),
                  const SizedBox(width: 6),
                  const Icon(Icons.chevron_right, size: 16, color: AppColors.outline),
                  const SizedBox(width: 6),
                  _stepPill(1, '2. Tình trạng'),
                  const SizedBox(width: 6),
                  const Icon(Icons.chevron_right, size: 16, color: AppColors.outline),
                  const SizedBox(width: 6),
                  _stepPill(2, '3. Báo giá'),
                ],
              ),
            ),

            // Body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                child: switch (_step) {
                  0 => _buildStep1DeviceSelector(),
                  1 => _buildStep2ConditionSelector(),
                  _ => _buildStep3Summary(quote),
                },
              ),
            ),

            // Footer actions
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.line)),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(18)),
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 10,
                children: [
                  if (_step > 0)
                    OutlinedButton.icon(
                      onPressed: () => setState(() => _step--),
                      icon: const Icon(Icons.arrow_back_rounded, size: 17),
                      label: const Text('Quay lại'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.navyPrimary,
                        side: const BorderSide(color: AppColors.line2),
                      ),
                    )
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Dự kiến thu + trợ giá',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          formatPrice(quote.totalCredit),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: AppColors.flame,
                          ),
                        ),
                      ],
                    ),
                  if (_step < 2)
                    ElevatedButton.icon(
                      onPressed: () => setState(() => _step++),
                      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                      label: Text(_step == 0 ? 'Đánh giá tình trạng' : 'Xem báo giá ngay'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.navyPrimary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    )
                  else
                    ElevatedButton.icon(
                      onPressed: () {
                        final saved = _currentQuote;
                        final router = GoRouter.maybeOf(context);
                        widget.onApply(saved);
                        AppFeedback.showSnackBar(
                          context,
                          'Đã lưu phiếu Thu Cũ ${saved.quoteCode} (${formatPrice(saved.totalCredit)})! Phiếu sẽ tự động áp dụng khi bạn xem sản phẩm & đặt hàng.',
                          backgroundColor: AppColors.emerald,
                          duration: const Duration(seconds: 4),
                        );
                        Navigator.of(context).pop(saved);
                        if (widget.targetProduct == null) {
                          router?.go(
                            '/category?cat=${saved.device.category.catalogCategoryId}',
                          );
                        }
                      },
                      icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                      label: Text(
                        widget.targetProduct != null
                            ? 'Áp dụng phiếu thu cũ'
                            : 'Lưu phiếu & Chọn máy lên đời',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.flame,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepPill(int index, String label) {
    final active = _step == index;
    final done = _step > index;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _step = index),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: active
                ? AppColors.navyPrimary
                : (done ? AppColors.emeraldBg : Colors.white),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: active
                  ? AppColors.navyPrimary
                  : (done
                      ? AppColors.emerald.withValues(alpha: 0.35)
                      : AppColors.line),
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: active
                  ? Colors.white
                  : (done ? AppColors.emerald : AppColors.onSurfaceVariant),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStep1DeviceSelector() {
    final normQ = normalizeSearch(_searchQuery).trim();
    final filteredDevices = TradeInCatalog.byCategory(_category).where((d) {
      if (normQ.isEmpty) return true;
      return normalizeSearch(d.name).contains(normQ);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Chọn nhóm thiết bị cũ của bạn',
          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final cat in TradeInCategory.values)
              ChoiceChip(
                avatar: Icon(
                  cat.icon,
                  size: 16,
                  color: _category == cat ? Colors.white : AppColors.navyPrimary,
                ),
                label: Text(cat.label),
                selected: _category == cat,
                selectedColor: AppColors.navyPrimary,
                backgroundColor: AppColors.surfaceLow,
                labelStyle: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: _category == cat ? Colors.white : AppColors.onSurface,
                ),
                onSelected: (_) => _selectCategory(cat),
              ),
          ],
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _searchCtrl,
          onChanged: (v) => setState(() => _searchQuery = v),
          decoration: InputDecoration(
            hintText: 'Tìm nhanh dòng máy (VD: iPhone 14, MacBook, RTX)...',
            hintStyle: const TextStyle(fontSize: 13, color: AppColors.outline),
            prefixIcon: const Icon(Icons.search_rounded, size: 19),
            isDense: true,
            filled: true,
            fillColor: AppColors.surfaceLow,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.surfaceHigh),
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Chọn dòng máy cụ thể',
          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        if (filteredDevices.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text(
              'Không tìm thấy dòng máy phù hợp trong nhóm này.',
              style: TextStyle(color: AppColors.outline, fontSize: 13),
            ),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final d in filteredDevices)
                InkWell(
                  onTap: () => _selectDevice(d),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: _device.id == d.id
                          ? AppColors.primaryFixed
                          : AppColors.surfaceLow,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _device.id == d.id
                            ? AppColors.navyPrimary
                            : AppColors.line,
                        width: _device.id == d.id ? 1.5 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          d.name,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: _device.id == d.id
                                ? AppColors.navyPrimary
                                : AppColors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Thu đến ${formatPrice(d.baseTradeInPrice)}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        const SizedBox(height: 16),
        const Text(
          'Chọn dung lượng / cấu hình máy cũ',
          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final opt in _device.storageOptions)
              ChoiceChip(
                label: Text(
                  opt.priceBonus > 0
                      ? '${opt.label} (+${formatPrice(opt.priceBonus)})'
                      : opt.label,
                ),
                selected: _storage.label == opt.label,
                selectedColor: AppColors.flameSoft,
                labelStyle: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: _storage.label == opt.label
                      ? AppColors.flame
                      : AppColors.onSurface,
                ),
                onSelected: (_) => setState(() => _storage = opt),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildStep2ConditionSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tình trạng ngoại hình & chức năng hiện tại',
          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        for (final grade in TradeInConditionGrade.values) ...[
          InkWell(
            onTap: () => setState(() => _condition = grade),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: _condition == grade
                    ? AppColors.surfaceLow
                    : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _condition == grade
                      ? AppColors.navyPrimary
                      : AppColors.line,
                  width: _condition == grade ? 1.5 : 1,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    _condition == grade
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 20,
                    color: _condition == grade
                        ? AppColors.navyPrimary
                        : AppColors.outline,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                grade.title,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.onSurface,
                                ),
                              ),
                            ),
                            CustomerBadge(
                              label: '${(grade.priceMultiplier * 100).round()}% giá thu',
                              bgColor: _condition == grade
                                  ? AppColors.navyPrimary
                                  : AppColors.surfaceLow,
                              fgColor: _condition == grade
                                  ? Colors.white
                                  : AppColors.onSurfaceVariant,
                              fontSize: 10.5,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          grade.description,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.onSurfaceVariant,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 6),
        const Text(
          'Phụ kiện & bảo hành còn giữ (cộng thêm giá thu)',
          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        CheckboxListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          activeColor: AppColors.navyPrimary,
          value: _hasBox,
          onChanged: (v) => setState(() => _hasBox = v ?? false),
          title: const Text(
            'Còn hộp chính hãng (+200.000₫)',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          controlAffinity: ListTileControlAffinity.leading,
        ),
        CheckboxListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          activeColor: AppColors.navyPrimary,
          value: _hasCharger,
          onChanged: (v) => setState(() => _hasCharger = v ?? false),
          title: const Text(
            'Còn bộ sạc / cáp zin theo máy (+300.000₫)',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          controlAffinity: ListTileControlAffinity.leading,
        ),
        CheckboxListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          activeColor: AppColors.navyPrimary,
          value: _hasWarranty,
          onChanged: (v) => setState(() => _hasWarranty = v ?? false),
          title: const Text(
            'Còn hạn bảo hành chính hãng ≥ 1 tháng (+500.000₫)',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          controlAffinity: ListTileControlAffinity.leading,
        ),
      ],
    );
  }

  Widget _buildStep3Summary(TradeInQuote quote) {
    final targetPrice = widget.targetPrice;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.emeraldBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.emerald.withValues(alpha: 0.35),
              width: 1.5,
            ),
          ),
          child: Column(
            children: [
              const Text(
                'TỔNG GIÁ TRỊ THU CŨ & TRỢ GIÁ LÊN ĐỜI',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                  color: AppColors.emerald,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                formatPrice(quote.totalCredit),
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: AppColors.emerald,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${quote.device.name} (${quote.selectedStorage.label}) · ${quote.condition.shortLabel}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        CustomerCard(
          color: AppColors.surfaceLow,
          borderColor: AppColors.surfaceHigh,
          padding: const EdgeInsets.all(14),
          radius: 12,
          boxShadow: const [],
          child: Column(
            children: [
              CustomerKVRow(
                label: 'Giá thu mua máy cũ dự kiến',
                value: formatPrice(quote.estimatedTradeInValue),
                valueStyle: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.onSurface,
                ),
                padding: const EdgeInsets.symmetric(vertical: 4),
              ),
              CustomerKVRow(
                label: 'Trợ giá đặc quyền DHHShop',
                value: '+${formatPrice(quote.subsidyAmount)}',
                valueStyle: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.flame,
                ),
                padding: const EdgeInsets.symmetric(vertical: 4),
              ),
              const Divider(height: 14),
              CustomerKVRow(
                label: 'Tổng trừ trực tiếp khi lên đời',
                value: formatPrice(quote.totalCredit),
                valueStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: AppColors.emerald,
                ),
                padding: const EdgeInsets.symmetric(vertical: 4),
              ),
              if (targetPrice != null && targetPrice > 0) ...[
                const Divider(height: 14),
                CustomerKVRow(
                  label: 'Giá ${widget.targetProduct?.name ?? 'sản phẩm mới'}',
                  value: formatPrice(targetPrice),
                  padding: const EdgeInsets.symmetric(vertical: 3),
                ),
                CustomerKVRow(
                  label: 'Số tiền dự kiến chỉ cần bù thêm',
                  value: formatPrice(quote.netPayableFor(targetPrice)),
                  valueStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: AppColors.navyPrimary,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 3),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        CustomerBanner(
          bgColor: AppColors.surfaceLow,
          borderColor: AppColors.primaryFixed,
          padding: const EdgeInsets.all(12),
          icon: Icons.verified_user_outlined,
          iconColor: AppColors.navyPrimary,
          child: const Text(
            'Khi đặt mua máy mới, kỹ thuật viên DHHShop sẽ mang máy mới đến tận nhà, kiểm tra máy cũ trong 5 phút và trừ thẳng số tiền thu cũ + trợ giá vào đơn hàng.',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.onPrimaryFixed,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}
