// lib/features/cart/cart_screen.dart
// Giỏ hàng (Stitch Screen 8 UC-11) — Banner tiêu đề, thanh tiến độ Freeship,
// bố cục Desktop 8:4 / Mobile + Sticky Bottom Bar, gom nhóm sản phẩm cha-biến thể con,
// kiểm soát tồn kho, chọn 2 chiều và Mã khuyến mãi từ `settings/vouchers`.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/customer_tier.dart';
import '../../core/format.dart';
import '../../core/settings_providers.dart';
import '../../core/theme.dart';
import '../../core/widgets/app_product_image.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/operations_settings.dart';
import '../../models/product.dart';
import '../../models/voucher_settings.dart';
import '../catalog/catalog_providers.dart';
import '../catalog/widgets/product_card.dart';
import '../orders/order_providers.dart';
import '../shell/customer_ui.dart';
import '../shell/web_footer.dart';
import 'cart_controller.dart';

/// Mô hình nhóm sản phẩm cha (gom các biến thể/SKU có cùng `productId`).
class CartProductGroup {
  const CartProductGroup({
    required this.productId,
    required this.product,
    required this.lines,
  });

  final String productId;
  final Product? product;
  final List<CartLine> lines;

  List<String> get selectableKeys =>
      lines.where((l) => l.inStock).map((l) => l.cartKey).toList();

  num get groupSubtotal =>
      lines.fold<num>(0, (sum, line) => sum + line.lineTotal);

  int get totalEffectiveQuantity =>
      lines.fold<int>(0, (sum, line) => sum + line.effectiveQuantity);
}

/// Gom danh sách CartLine theo `productId` nhưng giữ nguyên thứ tự xuất hiện.
List<CartProductGroup> groupCartLinesByProduct(List<CartLine> lines) {
  final map = <String, List<CartLine>>{};
  for (final line in lines) {
    map.putIfAbsent(line.productId, () => <CartLine>[]).add(line);
  }
  return map.entries
      .map(
        (e) => CartProductGroup(
          productId: e.key,
          product: e.value.first.product,
          lines: e.value,
        ),
      )
      .toList();
}

/// Provider gộp cart với thông tin sản phẩm + tồn kho.
final cartLinesProvider = Provider<AsyncValue<List<CartLine>>>((ref) {
  final cart = ref.watch(cartProvider);
  if (cart.isEmpty) return const AsyncValue.data(<CartLine>[]);

  final lines = <CartLine>[];
  for (final entry in cart.entries) {
    final cartKey = entry.key;
    final productId = getBaseProductId(cartKey);
    final selectedOptions = getCartKeyOptions(cartKey);

    final product = ref.watch(productProvider(productId));
    final stock = ref.watch(productStockProvider(productId));
    if (product.isLoading || stock.isLoading) {
      return const AsyncValue.loading();
    }
    if (product.hasError || stock.hasError) {
      return AsyncValue.error(
        product.error ?? stock.error!,
        StackTrace.current,
      );
    }

    final p = product.value;
    double priceDiff = 0.0;
    String? customImage;
    if (p != null && selectedOptions.isNotEmpty) {
      for (final opt in p.options) {
        final val = selectedOptions[opt.name];
        if (val != null && opt.choices.isNotEmpty) {
          final choice = opt.choices.firstWhere(
            (c) => c.label == val,
            orElse: () => opt.choices.first,
          );
          priceDiff += choice.priceDiff;
          if (choice.imageData != null && choice.imageData!.isNotEmpty) {
            customImage = choice.imageData;
          }
        }
      }
    }

    lines.add(
      CartLine(
        cartKey: cartKey,
        productId: productId,
        quantity: entry.value,
        product: p,
        stockAvailable: stock.value?.stockAvailable ?? 0,
        selectedOptions: selectedOptions,
        priceDiff: priceDiff,
        customImageData: customImage,
      ),
    );
  }
  return AsyncValue.data(lines);
});

final selectedCartLinesProvider = Provider<List<CartLine>>((ref) {
  final lines = ref.watch(cartLinesProvider).value ?? const <CartLine>[];
  final selection = ref.watch(cartSelectionProvider).value ?? const <String>{};
  return lines
      .where((line) => selection.contains(line.cartKey) && line.inStock)
      .toList();
});

final cartSelectedSubtotalProvider = Provider<num>((ref) {
  return ref
      .watch(selectedCartLinesProvider)
      .fold<num>(0, (sum, line) => sum + line.lineTotal);
});

/// Tạm tính toàn bộ giỏ hàng (chưa trừ voucher / phí ship).
final cartSubtotalProvider = Provider<num>((ref) {
  return ref
          .watch(cartLinesProvider)
          .value
          ?.fold<num>(0, (sum, line) => sum + line.lineTotal) ??
      0;
});

final cartSelectedCountProvider = Provider<int>((ref) {
  final lines = ref.watch(cartLinesProvider).value ?? const <CartLine>[];
  final selection = ref.watch(cartSelectionProvider).value ?? const <String>{};
  return lines
      .where((l) => selection.contains(l.cartKey) && l.inStock)
      .length;
});

VoucherItemConfig? _findVoucherConfig(
  String? code,
  VoucherSettings settings, {
  Set<String> usedCodes = const {},
}) {
  if (!settings.enabled || code == null || code.isEmpty) return null;
  final codeUpper = code.toUpperCase();
  if (usedCodes.contains(codeUpper)) return null;
  for (final v in settings.items) {
    if (v.enabled && v.code.toUpperCase() == codeUpper) return v;
  }
  return null;
}

class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({super.key});

  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends ConsumerState<CartScreen> {
  final _voucherInputCtrl = TextEditingController();

  @override
  void dispose() {
    _voucherInputCtrl.dispose();
    super.dispose();
  }

  void _selectVoucher(VoucherItemConfig voucher, num selectedSubtotal) {
    final usedVouchers = ref.read(usedVoucherCodesProvider);
    if (usedVouchers.contains(voucher.code.toUpperCase())) {
      AppFeedback.showSnackBar(
        context,
        'Bạn đã sử dụng mã "${voucher.code}" rồi (mỗi tài khoản chỉ dùng 1 lần).',
        isError: true,
        duration: const Duration(seconds: 2),
      );
      return;
    }
    final currentCode = ref.read(selectedVoucherCodeProvider);
    if (currentCode == voucher.code) {
      ref.read(selectedVoucherCodeProvider.notifier).select(null);
      return;
    }
    if (!voucher.isEligible(selectedSubtotal)) {
      final needed = voucher.remainingToUnlock(selectedSubtotal);
      AppFeedback.showSnackBar(
        context,
        selectedSubtotal <= 0
            ? 'Vui lòng chọn ít nhất 1 sản phẩm trong giỏ hàng để dùng mã ${voucher.code}.'
            : 'Đơn hàng cần mua thêm ${formatPrice(needed)} để áp dụng mã ${voucher.code} (Tối thiểu ${formatPrice(voucher.minOrderAmount)}).',
        backgroundColor: AppColors.amberWarn,
        duration: const Duration(seconds: 2),
      );
      return;
    }
    ref.read(selectedVoucherCodeProvider.notifier).select(voucher.code);
    AppFeedback.showSnackBar(
      context,
      'Đã chọn mã "${voucher.code}" — ${voucher.title} thành công!',
      backgroundColor: AppColors.emerald,
      duration: const Duration(seconds: 2),
    );
  }

  void _applyTypedVoucher(
    List<VoucherItemConfig> availableVouchers,
    num selectedSubtotal,
  ) {
    final code = _voucherInputCtrl.text.trim().toUpperCase();
    if (code.isEmpty) return;
    final usedVouchers = ref.read(usedVoucherCodesProvider);
    if (usedVouchers.contains(code)) {
      AppFeedback.showSnackBar(
        context,
        'Bạn đã sử dụng mã "$code" rồi (mỗi tài khoản chỉ dùng 1 lần).',
        isError: true,
        duration: const Duration(seconds: 2),
      );
      return;
    }
    final match = availableVouchers.cast<VoucherItemConfig?>().firstWhere(
          (v) => v != null && v.code.toUpperCase() == code,
          orElse: () => null,
        );
    if (match == null) {
      AppFeedback.showSnackBar(
        context,
        'Không tìm thấy mã ưu đãi "$code" khả dụng.',
        isError: true,
        duration: const Duration(seconds: 2),
      );
      return;
    }
    _voucherInputCtrl.clear();
    if (ref.read(selectedVoucherCodeProvider) != match.code) {
      _selectVoucher(match, selectedSubtotal);
    }
  }

  Future<void> _confirmRemoveSelected(List<String> keysToRemove) async {
    if (keysToRemove.isEmpty) return;
    final confirmed = await AppFeedback.confirmDialog(
      context,
      title: 'Xoá sản phẩm đã chọn?',
      message:
          'Bạn có chắc muốn xoá ${keysToRemove.length} sản phẩm đã chọn khỏi giỏ hàng không?',
      confirmLabel: 'Xoá đã chọn',
      cancelLabel: 'Giữ lại',
      isDestructive: true,
    );
    if (confirmed && mounted) {
      ref.read(cartProvider.notifier).removeMultiple(keysToRemove);
      await ref.read(cartSelectionProvider.notifier).prune(keysToRemove);
    }
  }

  void _toggleAllSelection(bool select, List<String> selectableIds) {
    final notifier = ref.read(cartSelectionProvider.notifier);
    if (select) {
      notifier.selectAll(selectableIds);
    } else {
      notifier.clearSelection();
    }
  }

  @override
  Widget build(BuildContext context) {
    final linesAsync = ref.watch(cartLinesProvider);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isWide = screenWidth >= 960;
    final isMobile = screenWidth < 600;

    final loadedLines = linesAsync.value ?? const <CartLine>[];
    final selectedSubtotal = ref.watch(cartSelectedSubtotalProvider);
    final selectedCount = ref.watch(cartSelectedCountProvider);
    final tier = ref.watch(currentCustomerLoyaltyProvider).currentTier;

    final voucherSettings =
        ref.watch(voucherSettingsProvider).value ?? VoucherSettings.defaults();
    final opsSettings =
        ref.watch(operationsSettingsProvider).value ?? OperationsSettings.defaults();
    final storeSettings = ref.watch(storeSettingsProvider).value;

    final usedVouchers = ref.watch(usedVoucherCodesProvider);
    final activeVoucher = _findVoucherConfig(
      ref.watch(selectedVoucherCodeProvider),
      voucherSettings,
      usedCodes: usedVouchers,
    );
    final voucherDiscount = selectedCount > 0 && activeVoucher != null
        ? activeVoucher.calculateDiscount(selectedSubtotal)
        : 0;
    final tierDiscount =
        selectedCount > 0 ? tier.calculateTierDiscount(selectedSubtotal) : 0;
    final discount = (voucherDiscount + tierDiscount) > selectedSubtotal
        ? selectedSubtotal
        : (voucherDiscount + tierDiscount);

    final baseShippingFee = (storeSettings != null &&
            storeSettings.deliveryFeeFlat > 0)
        ? storeSettings.deliveryFeeFlat
        : 35000;
    final estimatedShipping = selectedCount == 0
        ? 0
        : (tier.isFreeShipping(selectedSubtotal) ? 0 : baseShippingFee);
    final rawTotal = selectedSubtotal - discount + estimatedShipping;
    final finalTotal = rawTotal < 0 ? 0 : rawTotal;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      bottomNavigationBar: (!isWide && loadedLines.isNotEmpty)
          ? _MobileCartBottomBar(
              lines: loadedLines,
              selectedCount: selectedCount,
              finalTotal: finalTotal,
              discount: discount,
            )
          : null,
      body: linesAsync.when(
        loading: () => const AppLoadingState(),
        error: (e, _) => AppErrorState(message: 'Không tải được giỏ hàng: $e'),
        data: (lines) {
          if (lines.isEmpty) {
            return ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              children: [
                SizedBox(
                  height: 460,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: CustomerCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 40,
                        ),
                        radius: 16,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                color: AppColors.surfaceLow,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: const Icon(
                                Icons.shopping_cart_outlined,
                                size: 36,
                                color: AppColors.navyPrimary,
                              ),
                            ),
                            const SizedBox(height: 18),
                            const Text(
                              'Giỏ hàng của bạn đang trống',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.onSurface,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Khám phá linh kiện & PC chính hãng để thêm sản phẩm yêu thích.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13.5,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 20),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.navyPrimary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              onPressed: () => context.go('/'),
                              child: const Text(
                                'Mua sắm ngay',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const WebFooter(),
              ],
            );
          }

          final totalUnits = ref.watch(cartCountProvider);
          final itemsColumn = _buildCartItemsColumn(
            lines,
            isWide: isWide,
            isMobile: isMobile,
          );
          final voucherSidebarCard = _buildVoucherCard(
            selectedSubtotal,
            voucherSettings: voucherSettings,
          );
          final summarySidebarCard = _buildSummarySidebar(
            totalItemsInCart: lines.length,
            selectedCount: selectedCount,
            selectedSubtotal: selectedSubtotal,
            voucherDiscount: voucherDiscount,
            tier: tier,
            tierDiscount: tierDiscount,
            discount: discount,
            estimatedShipping: estimatedShipping,
            finalTotal: finalTotal,
            includeCheckoutButton: isWide,
            opsSettings: opsSettings,
          );

          final rightSidebar = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (voucherSettings.enabled) ...[
                voucherSidebarCard,
                const SizedBox(height: 12),
              ],
              summarySidebarCard,
            ],
          );

          final desktopSidebarWidth = screenWidth >= 1120 ? 420.0 : 350.0;

          return ListView(
            padding: EdgeInsets.zero,
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1240),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      isMobile ? 12 : 20,
                      isMobile ? 10 : 12,
                      isMobile ? 12 : 20,
                      24,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildTitleBanner(
                          totalItems: lines.length,
                          totalUnits: totalUnits,
                          isMobile: isMobile,
                        ),
                        SizedBox(height: isMobile ? 8 : 8),
                        _buildShippingProgressCard(
                          selectedSubtotal: selectedSubtotal,
                          selectedCount: selectedCount,
                          tier: tier,
                          baseShippingFee: baseShippingFee,
                          opsSettings: opsSettings,
                          isMobile: isMobile,
                        ),
                        SizedBox(height: isMobile ? 10 : 12),
                        if (isWide)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: itemsColumn),
                              const SizedBox(width: 20),
                              SizedBox(
                                width: desktopSidebarWidth,
                                child: rightSidebar,
                              ),
                            ],
                          )
                        else
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              itemsColumn,
                              const SizedBox(height: 16),
                              rightSidebar,
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const WebFooter(),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTitleBanner({
    required int totalItems,
    required int totalUnits,
    required bool isMobile,
  }) {
    final titleSection = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: isMobile ? 38 : 42,
          height: isMobile ? 38 : 42,
          decoration: BoxDecoration(
            color: AppColors.navyPrimary,
            borderRadius: BorderRadius.circular(11),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1F00288E),
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Icon(
            Icons.shopping_cart_outlined,
            color: Colors.white,
            size: isMobile ? 20 : 22,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Giỏ hàng của bạn',
                style: TextStyle(
                  fontSize: isMobile ? 19 : 21,
                  fontWeight: FontWeight.w800,
                  color: AppColors.onSurface,
                  letterSpacing: -0.4,
                ),
              ),
              Text.rich(
                TextSpan(
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.onSurfaceVariant,
                  ),
                  children: [
                    const TextSpan(text: 'Bạn đang có '),
                    TextSpan(
                      text: '$totalUnits sản phẩm',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.navyPrimary,
                      ),
                    ),
                    TextSpan(text: ' ($totalItems phân loại)'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final trustChip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.line),
        boxShadow: AppTokens.cardShadows,
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.verified_user_rounded,
            size: 16,
            color: AppColors.flame,
          ),
          SizedBox(width: 8),
          Flexible(
            child: Text(
              'Thanh toán bảo mật chuẩn PCI-DSS & VietQR EMVCo',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
          ),
        ],
      ),
    );

    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          titleSection,
          const SizedBox(height: 10),
          trustChip,
        ],
      );
    }

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 16,
      runSpacing: 12,
      children: [
        titleSection,
        trustChip,
      ],
    );
  }

  Widget _buildShippingProgressCard({
    required num selectedSubtotal,
    required int selectedCount,
    required CustomerTier tier,
    required num baseShippingFee,
    required OperationsSettings opsSettings,
    required bool isMobile,
  }) {
    final targetThreshold = tier.freeShipThreshold;
    final bool isUnlocked = selectedCount > 0 && tier.isFreeShipping(selectedSubtotal);
    final double progress = targetThreshold <= 0
        ? (selectedCount > 0 ? 1.0 : 0.0)
        : (selectedSubtotal / targetThreshold).clamp(0.0, 1.0).toDouble();
    final num remaining = targetThreshold <= 0
        ? 0
        : (targetThreshold - selectedSubtotal).clamp(0, targetThreshold);

    final statusPillLabel = isUnlocked
        ? 'Đã Đạt'
        : '${(progress * 100).round()}%';

    final descriptionSpan = targetThreshold <= 0
        ? TextSpan(
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.onSurfaceVariant,
              height: 1.4,
            ),
            children: [
              TextSpan(
                text: 'Đặc quyền ${tier.label}: ',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
              const TextSpan(
                text: 'MIỄN PHÍ VẬN CHUYỂN',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.navyPrimary,
                ),
              ),
              const TextSpan(text: ' toàn quốc cho mọi đơn hàng!'),
            ],
          )
        : isUnlocked
            ? TextSpan(
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.onSurfaceVariant,
                  height: 1.4,
                ),
                children: [
                  const TextSpan(text: 'Đơn hàng của bạn đã đạt điều kiện '),
                  const TextSpan(
                    text: 'MIỄN PHÍ VẬN CHUYỂN',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.navyPrimary,
                    ),
                  ),
                  TextSpan(
                    text:
                        ' toàn quốc (áp dụng từ ${formatPrice(targetThreshold)})!',
                  ),
                ],
              )
            : TextSpan(
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.onSurfaceVariant,
                  height: 1.4,
                ),
                children: [
                  const TextSpan(text: 'Mua thêm '),
                  TextSpan(
                    text: formatPrice(remaining),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.flame,
                    ),
                  ),
                  const TextSpan(text: ' để nhận '),
                  const TextSpan(
                    text: 'MIỄN PHÍ VẬN CHUYỂN',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.navyPrimary,
                    ),
                  ),
                  TextSpan(
                    text:
                        ' (mốc ${formatPrice(targetThreshold)} • VAT ${opsSettings.vatRatePercent.toStringAsFixed(0)}%)',
                  ),
                ],
              );

    return CustomerCard(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 12 : 16,
        vertical: isMobile ? 10 : 11,
      ),
      radius: 14,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.flameSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.local_shipping_outlined,
                  color: AppColors.flame,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          'ƯU ĐÃI VẬN CHUYỂN TOÀN QUỐC',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                            color: AppColors.flame,
                          ),
                        ),
                        CustomerBadge(
                          label: statusPillLabel,
                          bgColor: isUnlocked
                              ? AppColors.flame
                              : AppColors.flameSoft,
                          fgColor: isUnlocked ? Colors.white : AppColors.flame,
                          fontSize: 10,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 1.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text.rich(descriptionSpan),
                  ],
                ),
              ),
              if (!isMobile) ...[
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      isUnlocked ? 'Tiết kiệm:' : 'Phí chuẩn:',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      formatPrice(baseShippingFee),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: isUnlocked
                            ? AppColors.flame
                            : AppColors.onSurface,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: AppColors.flameSoft,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.flame),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCartItemsColumn(
    List<CartLine> lines, {
    required bool isWide,
    required bool isMobile,
  }) {
    final selection =
        ref.watch(cartSelectionProvider).value ?? const <String>{};
    final outOfStockLines = lines.where((l) => !l.inStock).toList();
    final groups = groupCartLinesByProduct(lines);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSelectAllHeader(lines, selection, isWide: MediaQuery.sizeOf(context).width >= 1020),
        const SizedBox(height: 12),
        if (outOfStockLines.isNotEmpty) ...[
          CustomerBanner(
            bgColor: AppColors.crimsonBg,
            borderColor: const Color(0xFFFCA5A5),
            radius: 12,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.error_outline,
                        size: 18, color: AppColors.crimson),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Sản phẩm đã hết hàng, không thể thanh toán',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onCrimsonBg,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${outOfStockLines.map((l) => l.product?.name ?? l.productId).take(2).join(', ')}'
                  '${outOfStockLines.length > 2 ? '…' : ''}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.onCrimsonBg,
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () =>
                      ref.read(cartProvider.notifier).removeAllOutOfStock(lines),
                  icon: const Icon(Icons.delete_sweep_outlined, size: 16),
                  label: const Text('Xoá hết sản phẩm hết hàng'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.crimson,
                    side: const BorderSide(color: Color(0xFFFCA5A5)),
                    backgroundColor: Colors.white,
                    minimumSize: const Size(0, 34),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        for (int i = 0; i < groups.length; i++) ...[
          if (groups[i].lines.length >= 2)
            _CartProductGroupCard(group: groups[i], selection: selection)
          else
            _CartItemCard(
              line: groups[i].lines.single,
              selected: selection.contains(groups[i].lines.single.cartKey),
              isMobile: isMobile,
            ),
          if (i < groups.length - 1) const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildSelectAllHeader(
    List<CartLine> lines,
    Set<String> selection, {
    required bool isWide,
  }) {
    final selectableIds =
        lines.where((l) => l.inStock).map((l) => l.cartKey).toList();
    final allSelected =
        selectableIds.isNotEmpty && selectableIds.every(selection.contains);

    return CustomerCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      radius: 14,
      child: Row(
        children: [
          Checkbox(
            key: const ValueKey('cart-select-all-checkbox'),
            value: allSelected,
            tristate: false,
            activeColor: AppColors.navyPrimary,
            onChanged: selectableIds.isEmpty
                ? null
                : (v) => _toggleAllSelection(v == true, selectableIds),
          ),
          const SizedBox(width: 4),
          Expanded(
            flex: 4,
            child: GestureDetector(
              onTap: selectableIds.isEmpty
                  ? null
                  : () => _toggleAllSelection(!allSelected, selectableIds),
              child: Text(
                'Chọn tất cả (${lines.length} món)',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
            ),
          ),
          if (isWide) ...[
            const SizedBox(
              width: 96,
              child: Text(
                'ĐƠN GIÁ',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(
              width: 110,
              child: Text(
                'SỐ LƯỢNG',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(
              width: 112,
              child: Text(
                'THÀNH TIỀN',
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
          if (selection.isNotEmpty)
            TextButton.icon(
              key: const ValueKey('cart-bulk-delete-button'),
              onPressed: () => _confirmRemoveSelected(selection.toList()),
              icon: const Icon(Icons.delete_outline, size: 17),
              label: Text(
                isWide ? 'Xoá đã chọn' : 'Xoá (${selection.length})',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.crimson,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildVoucherCard(
    num selectedSubtotal, {
    required VoucherSettings voucherSettings,
  }) {
    final enabledVouchers =
        voucherSettings.items.where((v) => v.enabled).toList();
    final usedVouchers = ref.watch(usedVoucherCodesProvider);
    final usableCount = enabledVouchers
        .where((v) => !usedVouchers.contains(v.code.toUpperCase()))
        .length;
    final selectedCode = ref.watch(selectedVoucherCodeProvider);
    final activeVoucher = _findVoucherConfig(
      selectedCode,
      voucherSettings,
      usedCodes: usedVouchers,
    );
    final appliedDiscount = activeVoucher != null
        ? activeVoucher.calculateDiscount(selectedSubtotal)
        : 0;

    return CustomerCard(
      key: const ValueKey('cart-voucher-card'),
      padding: const EdgeInsets.all(14),
      radius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.confirmation_number_outlined,
                size: 18,
                color: AppColors.flame,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Mã Khuyến Mãi Shop',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              CustomerBadge(
                label: '$usableCount mã khả dụng',
                bgColor: AppColors.flameSoft,
                fgColor: AppColors.flame,
                fontSize: 10.5,
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 36,
                  child: TextField(
                    controller: _voucherInputCtrl,
                    textCapitalization: TextCapitalization.characters,
                    style: const TextStyle(fontSize: 12.5),
                    onSubmitted: (_) =>
                        _applyTypedVoucher(enabledVouchers, selectedSubtotal),
                    decoration: InputDecoration(
                      hintText: 'NHẬP MÃ ƯU ĐÃI...',
                      hintStyle: const TextStyle(
                        fontSize: 12,
                        color: AppColors.outline,
                      ),
                      prefixIcon: const Icon(
                        Icons.local_offer_outlined,
                        size: 16,
                        color: AppColors.outline,
                      ),
                      filled: true,
                      fillColor: AppColors.surfaceLow,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(9),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(9),
                        borderSide:
                            const BorderSide(color: AppColors.surfaceHigh),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 36,
                child: ElevatedButton(
                  onPressed: () =>
                      _applyTypedVoucher(enabledVouchers, selectedSubtotal),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.navyPrimary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                  child: const Text(
                    'Áp dụng',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              const spacing = 8.0;
              final twoCols = constraints.maxWidth >= 360;
              final tileWidth = twoCols
                  ? (constraints.maxWidth - spacing) / 2
                  : constraints.maxWidth;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (final voucher in enabledVouchers)
                    SizedBox(
                      width: tileWidth,
                      child: _buildSelectableVoucherTile(
                        voucher: voucher,
                        selectedSubtotal: selectedSubtotal,
                        isSelected: selectedCode?.toUpperCase() ==
                                voucher.code.toUpperCase() &&
                            !usedVouchers.contains(voucher.code.toUpperCase()),
                        isUsed:
                            usedVouchers.contains(voucher.code.toUpperCase()),
                      ),
                    ),
                ],
              );
            },
          ),
          if (activeVoucher != null && appliedDiscount > 0)
            CustomerBanner(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              icon: Icons.check_circle_rounded,
              iconColor: AppColors.emerald,
              bgColor: AppColors.emeraldBg,
              borderColor: const Color(0xFFA7F3D0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Đã áp dụng "${activeVoucher.code}" — Giảm ${formatPrice(appliedDiscount)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.okDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    key: const ValueKey('cart-voucher-clear-btn'),
                    onTap: () => ref
                        .read(selectedVoucherCodeProvider.notifier)
                        .select(null),
                    child: const Text(
                      'Bỏ chọn mã',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.crimson,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else if (activeVoucher != null && selectedSubtotal > 0)
            CustomerBanner(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              icon: Icons.info_outline_rounded,
              iconColor: AppColors.amberWarn,
              bgColor: AppColors.amberBg,
              borderColor: const Color(0xFFFDE68A),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Mã "${activeVoucher.code}" cần tối thiểu ${formatPrice(activeVoucher.minOrderAmount)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.warnDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    key: const ValueKey('cart-voucher-clear-btn'),
                    onTap: () => ref
                        .read(selectedVoucherCodeProvider.notifier)
                        .select(null),
                    child: const Text(
                      'Bỏ chọn mã',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.crimson,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else if (activeVoucher != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Align(
                alignment: Alignment.centerRight,
                child: InkWell(
                  key: const ValueKey('cart-voucher-clear-btn'),
                  onTap: () => ref
                      .read(selectedVoucherCodeProvider.notifier)
                      .select(null),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    child: Text(
                      'Bỏ chọn mã',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.crimson,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSelectableVoucherTile({
    required VoucherItemConfig voucher,
    required num selectedSubtotal,
    required bool isSelected,
    bool isUsed = false,
  }) {
    final eligible = !isUsed && voucher.isEligible(selectedSubtotal);
    final active = !isUsed && isSelected && eligible;
    final remaining = voucher.remainingToUnlock(selectedSubtotal);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: ValueKey('cart-voucher-option-${voucher.code}'),
        borderRadius: BorderRadius.circular(10),
        onTap: isUsed ? null : () => _selectVoucher(voucher, selectedSubtotal),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: active
                ? const Color(0xFFFFF7ED)
                : (eligible ? AppColors.surfaceLow : AppColors.canvas),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: active
                  ? AppColors.flame
                  : (eligible ? AppColors.surfaceHigh : AppColors.line),
              width: active ? 1.5 : 1.0,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      voucher.code,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: eligible
                            ? AppColors.navyPrimary
                            : AppColors.outline,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    active
                        ? Icons.check_circle_rounded
                        : (eligible
                            ? Icons.radio_button_unchecked_rounded
                            : Icons.lock_outline_rounded),
                    size: 15,
                    color: active
                        ? AppColors.flame
                        : (eligible
                            ? AppColors.navyPrimary
                            : AppColors.outline),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                voucher.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: eligible ? AppColors.onSurface : AppColors.outline,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isUsed
                          ? 'Đã sử dụng (1 lần/TK)'
                          : (eligible
                              ? (voucher.minOrderAmount > 0
                                  ? 'Đơn từ ${formatPrice(voucher.minOrderAmount)}'
                                  : 'Mọi đơn hàng')
                              : (selectedSubtotal <= 0
                                  ? 'Chọn SP để dùng'
                                  : 'Thiếu ${formatPrice(remaining)}')),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: eligible
                            ? AppColors.onSurfaceVariant
                            : AppColors.outline,
                      ),
                    ),
                  ),
                  if (active) ...[
                    const SizedBox(width: 4),
                    const CustomerBadge(
                      label: 'Đang dùng',
                      bgColor: AppColors.flame,
                      fgColor: Colors.white,
                      fontSize: 9.5,
                      padding: EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummarySidebar({
    required int totalItemsInCart,
    required int selectedCount,
    required num selectedSubtotal,
    required num voucherDiscount,
    required CustomerTier tier,
    required num tierDiscount,
    required num discount,
    required num estimatedShipping,
    required num finalTotal,
    required bool includeCheckoutButton,
    required OperationsSettings opsSettings,
  }) {
    final canCheckout = selectedCount > 0;
    const labelStyle = TextStyle(
      fontSize: 13.5,
      color: AppColors.onSurfaceVariant,
    );
    TextStyle valStyle(Color color) => TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: color,
        );

    return CustomerCard(
      padding: const EdgeInsets.all(16),
      radius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Tóm tắt đơn hàng',
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Đã chọn $selectedCount / $totalItemsInCart phân loại để thanh toán',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Divider(height: 1, color: AppColors.line),
          ),
          CustomerKVRow(
            label: 'Tạm tính ($selectedCount mục)',
            value: formatPrice(selectedSubtotal),
            labelStyle: labelStyle,
            valueStyle: valStyle(AppColors.onSurface),
            padding: const EdgeInsets.symmetric(vertical: 3),
          ),
          if (tier != CustomerTier.newbie)
            CustomerKVRow(
              label: 'Ưu đãi ${tier.label} (-${tier.formattedDiscountPercent})',
              value: tierDiscount > 0 ? '-${formatPrice(tierDiscount)}' : '0₫',
              labelStyle: labelStyle,
              valueStyle:
                  valStyle(tierDiscount > 0 ? tier.color : AppColors.outline),
              padding: const EdgeInsets.symmetric(vertical: 3),
            ),
          CustomerKVRow(
            label: 'Giảm giá voucher',
            value:
                voucherDiscount > 0 ? '-${formatPrice(voucherDiscount)}' : '0₫',
            labelStyle: labelStyle,
            valueStyle: valStyle(
              voucherDiscount > 0 ? AppColors.emerald : AppColors.outline,
            ),
            padding: const EdgeInsets.symmetric(vertical: 3),
          ),
          CustomerKVRow(
            label: 'Ước tính phí giao hàng',
            value: selectedCount == 0
                ? '0₫'
                : (estimatedShipping == 0
                    ? (tier.freeShipThreshold == 0
                        ? 'Miễn phí (${tier.label})'
                        : 'Miễn phí')
                    : formatPrice(estimatedShipping)),
            labelStyle: labelStyle,
            valueStyle: valStyle(
              estimatedShipping == 0 && selectedCount > 0
                  ? AppColors.emerald
                  : AppColors.onSurface,
            ),
            padding: const EdgeInsets.symmetric(vertical: 3),
          ),
          const Padding(
            padding: EdgeInsets.only(top: 2, bottom: 2),
            child: Text(
              'Miễn phí nội thành HN, TP.HCM, Đà Nẵng (ngoại thành 15k, liên tỉnh 35k)',
              style: TextStyle(
                fontSize: 11,
                color: AppColors.emerald,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Divider(height: 1, color: AppColors.line),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Expanded(
                child: Text(
                  'Tổng thanh toán',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatPrice(finalTotal),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: AppColors.flame,
                        letterSpacing: -0.4,
                      ),
                    ),
                    Text(
                      opsSettings.enableVatInvoice
                          ? '(Hỗ trợ xuất VAT ${opsSettings.vatRatePercent.toStringAsFixed(0)}%)'
                          : '(Đã bao gồm thuế nếu có)',
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppColors.outline,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (discount > 0) ...[
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: CustomerBadge(
                label: 'Tiết kiệm ${formatPrice(discount)}',
                bgColor: AppColors.emeraldBg,
                fgColor: AppColors.emerald,
                fontSize: 11,
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              ),
            ),
          ],
          if (includeCheckoutButton) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 46,
              child: ElevatedButton(
                key: const ValueKey('cart-checkout-button'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.navyPrimary,
                  disabledBackgroundColor: AppColors.line2,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: canCheckout ? () => context.push('/checkout') : null,
                child: Text(
                  canCheckout
                      ? 'TIẾN HÀNH ĐẶT HÀNG ($selectedCount) →'
                      : 'CHỌN SẢN PHẨM ĐỂ ĐẶT HÀNG',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 38,
              child: OutlinedButton(
                onPressed: () => context.go('/'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.navyPrimary,
                  side: const BorderSide(color: AppColors.primaryFixed),
                  backgroundColor: AppColors.surfaceLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  '← Tiếp tục mua thêm linh kiện',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          const CustomerBanner(
            bgColor: AppColors.surfaceLow,
            borderColor: AppColors.surfaceHigh,
            padding: EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cam kết mua sắm tại DHHShop:',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navyPrimary,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  '• Hàng chính hãng 100%, nguyên seal & đầy đủ bảo hành\n'
                  '• Hỗ trợ thanh toán COD và Chuyển khoản VietQR 24/7\n'
                  '• Đổi mới trong 7 ngày đầu nếu lỗi nhà sản xuất',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileCartBottomBar extends ConsumerWidget {
  const _MobileCartBottomBar({
    required this.lines,
    required this.selectedCount,
    required this.finalTotal,
    required this.discount,
  });

  final List<CartLine> lines;
  final int selectedCount;
  final num finalTotal;
  final num discount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selection =
        ref.watch(cartSelectionProvider).value ?? const <String>{};
    final selectableIds =
        lines.where((l) => l.inStock).map((l) => l.cartKey).toList();
    final allSelected =
        selectableIds.isNotEmpty && selectableIds.every(selection.contains);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: AppColors.line)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              Checkbox(
                value: allSelected,
                tristate: false,
                visualDensity: VisualDensity.compact,
                activeColor: AppColors.navyPrimary,
                onChanged: selectableIds.isEmpty
                    ? null
                    : (v) {
                        final notifier =
                            ref.read(cartSelectionProvider.notifier);
                        if (v == true) {
                          notifier.selectAll(selectableIds);
                        } else {
                          notifier.clearSelection();
                        }
                      },
              ),
              const Text(
                'Tất cả',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'Tổng thanh toán',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      formatPrice(finalTotal),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                        color: AppColors.flame,
                      ),
                    ),
                    if (discount > 0)
                      Text(
                        'Tiết kiệm ${formatPrice(discount)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.emerald,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 42,
                child: ElevatedButton(
                  key: const ValueKey('cart-checkout-button'),
                  onPressed:
                      selectedCount > 0 ? () => context.push('/checkout') : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.navyPrimary,
                    disabledBackgroundColor: AppColors.line2,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    'Mua hàng ($selectedCount)',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CartProductGroupCard extends ConsumerWidget {
  const _CartProductGroupCard({
    required this.group,
    required this.selection,
  });

  final CartProductGroup group;
  final Set<String> selection;

  Future<void> _confirmRemoveGroup(BuildContext context, WidgetRef ref) async {
    final keys = group.lines.map((l) => l.cartKey).toList();
    final confirmed = await AppFeedback.confirmDialog(
      context,
      title: 'Xoá toàn bộ phân loại của sản phẩm này?',
      message:
          'Bạn có chắc muốn xoá cả ${keys.length} phân loại của "${group.product?.name ?? group.productId}" khỏi giỏ hàng?',
      confirmLabel: 'Xoá nhóm sản phẩm',
      cancelLabel: 'Giữ lại',
      isDestructive: true,
    );
    if (confirmed && context.mounted) {
      ref.read(cartProvider.notifier).removeMultiple(keys);
      await ref.read(cartSelectionProvider.notifier).prune(keys);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectableKeys = group.selectableKeys;
    final allSelected = selectableKeys.isNotEmpty &&
        selectableKeys.every(selection.contains);
    final product = group.product;
    final isMobile = MediaQuery.sizeOf(context).width < 600;

    return CustomerCard(
      key: ValueKey('cart-group-${group.productId}'),
      padding: EdgeInsets.zero,
      radius: 14,
      borderColor: AppColors.line,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: const BoxDecoration(
              color: AppColors.surfaceLow,
              borderRadius: BorderRadius.vertical(top: Radius.circular(13)),
              border: Border(bottom: BorderSide(color: AppColors.line)),
            ),
            child: Row(
              children: [
                Checkbox(
                  key: ValueKey('cart-group-checkbox-${group.productId}'),
                  value: allSelected,
                  tristate: false,
                  activeColor: AppColors.navyPrimary,
                  onChanged: selectableKeys.isEmpty
                      ? null
                      : (v) => ref
                          .read(cartSelectionProvider.notifier)
                          .toggleGroup(selectableKeys, select: v == true),
                ),
                InkWell(
                  onTap: () => context.push('/product/${group.productId}'),
                  borderRadius: BorderRadius.circular(8),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: 38,
                      height: 38,
                      color: Colors.white,
                      child: product == null
                          ? const AppProductImage(
                              image: null,
                              width: 38,
                              height: 38,
                            )
                          : ProductImage(product: product, cacheWidth: 96),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    onTap: () => context.push('/product/${group.productId}'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CustomerBadge(
                              label: '${group.lines.length} phân loại',
                              bgColor: AppColors.primaryFixed,
                              fgColor: AppColors.navyPrimary,
                              fontSize: 10.5,
                              radius: 6,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                product?.name ?? 'Sản phẩm #${group.productId}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Tổng nhóm (${group.totalEffectiveQuantity} sp): ${formatPrice(group.groupSubtotal)}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  key: ValueKey('cart-group-delete-${group.productId}'),
                  onPressed: () => _confirmRemoveGroup(context, ref),
                  icon: const Icon(Icons.delete_sweep_outlined, size: 20),
                  color: AppColors.outline,
                  tooltip: 'Xoá toàn bộ phân loại của sản phẩm này',
                ),
              ],
            ),
          ),
          for (int i = 0; i < group.lines.length; i++) ...[
            _CartItemCard(
              line: group.lines[i],
              selected: selection.contains(group.lines[i].cartKey),
              isGroupedChild: true,
              isMobile: isMobile,
            ),
            if (i < group.lines.length - 1)
              const Divider(height: 1, color: AppColors.line),
          ],
        ],
      ),
    );
  }
}

class _CartItemCard extends ConsumerWidget {
  const _CartItemCard({
    required this.line,
    required this.selected,
    this.isGroupedChild = false,
    required this.isMobile,
  });

  final CartLine line;
  final bool selected;
  final bool isGroupedChild;
  final bool isMobile;

  void _showStockLimitSnackBar(BuildContext context, int maxStock) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    AppFeedback.showSnackBar(
      context,
      'Mua tối đa $maxStock sản phẩm',
      backgroundColor: AppColors.amberWarn,
      duration: const Duration(seconds: 2),
    );
  }

  Future<void> _confirmRemoveWhenDecreaseFromOne(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final confirmed = await AppFeedback.confirmDialog(
      context,
      title: 'Xoá sản phẩm khỏi giỏ hàng?',
      message:
          'Số lượng tối thiểu là 1. Bạn có muốn xoá "${line.product?.name ?? line.productId}" khỏi giỏ hàng không?',
      confirmLabel: 'Xoá sản phẩm',
      cancelLabel: 'Giữ lại',
      isDestructive: true,
    );
    if (confirmed && context.mounted) {
      ref.read(cartProvider.notifier).remove(line.cartKey);
      await ref.read(cartSelectionProvider.notifier).prune([line.cartKey]);
    }
  }

  Future<void> _showQuantityInputDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    if (!line.inStock) return;
    final result = await showDialog<int>(
      context: context,
      builder: (_) => _QuantityInputDialog(line: line),
    );
    if (result == null || !context.mounted) return;
    if (result < 1) {
      ref.read(cartProvider.notifier).setQuantity(line.cartKey, 1);
      AppFeedback.showSnackBar(
        context,
        'Mua tối thiểu 1 sản phẩm',
        duration: const Duration(seconds: 2),
      );
      return;
    }
    if (result > line.stockAvailable) {
      ref
          .read(cartProvider.notifier)
          .setQuantity(line.cartKey, line.stockAvailable);
      _showStockLimitSnackBar(context, line.stockAvailable);
      return;
    }
    ref.read(cartProvider.notifier).setQuantity(line.cartKey, result);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final product = line.product;
    final outOfStock = !line.inStock;
    final exceedsStock = line.inStock && line.quantity > line.stockAvailable;
    final isWideRow = MediaQuery.sizeOf(context).width >= 1020;
    final thumbSize = isMobile ? 68.0 : 80.0;
    final totalStr = product == null ? '---' : formatPrice(line.lineTotal);
    final unitStr = product == null ? '---' : formatPrice(line.unitPrice);

    final checkbox = Checkbox(
      key: ValueKey('cart-checkbox-${line.cartKey}'),
      value: selected && !outOfStock,
      tristate: false,
      visualDensity: isMobile ? VisualDensity.compact : VisualDensity.standard,
      activeColor: AppColors.navyPrimary,
      onChanged: outOfStock
          ? null
          : (_) => ref.read(cartSelectionProvider.notifier).toggle(line.cartKey),
    );

    final thumbnail = GestureDetector(
      onTap: () => context.push('/product/${line.productId}'),
      child: Container(
        width: thumbSize,
        height: thumbSize,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.surfaceLow,
          border: Border.all(color: AppColors.surfaceHigh),
          borderRadius: BorderRadius.circular(10),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(7),
          child: product == null
              ? AppProductImage(
                  image: line.customImageData,
                  width: thumbSize - 8,
                  height: thumbSize - 8,
                )
              : ProductImage(
                  product: product,
                  customImageData: line.customImageData,
                  cacheWidth: 160,
                ),
        ),
      ),
    );

    final infoColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => context.push('/product/${line.productId}'),
          child: Text(
            product?.name ?? 'Sản phẩm không còn tồn tại',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: isMobile ? 13.5 : 14.5,
              fontWeight: FontWeight.w800,
              color: AppColors.onSurface,
              height: 1.35,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (line.selectedOptions.isNotEmpty)
              for (final entry in line.selectedOptions.entries)
                CustomerBadge(
                  label: '${entry.key}: ${entry.value}',
                  bgColor: AppColors.surfaceLow,
                  borderColor: AppColors.surfaceHigh,
                  fgColor: AppColors.onSurfaceVariant,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  radius: 6,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                )
            else
              const CustomerBadge(
                label: 'Phiên bản Tiêu chuẩn • Chính hãng',
                bgColor: AppColors.surfaceLow,
                borderColor: AppColors.surfaceHigh,
                fgColor: AppColors.onSurfaceVariant,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                radius: 6,
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              ),
            if (product != null && product.sku.isNotEmpty)
              Text(
                'SKU: ${product.sku}',
                style: const TextStyle(fontSize: 11, color: AppColors.outline),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (product != null) _buildStockBadge(line),
            if (!isWideRow)
              Text(
                unitStr,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navyPrimary,
                ),
              ),
          ],
        ),
        if (exceedsStock) ...[
          const SizedBox(height: 6),
          CustomerBanner(
            bgColor: AppColors.amberBg,
            borderColor: const Color(0xFFFDE68A),
            radius: 8,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              children: [
                Text(
                  'Kho chỉ còn ${line.stockAvailable} sp (đang tính ${line.effectiveQuantity} sp)',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.warnDark,
                  ),
                ),
                InkWell(
                  onTap: () => ref
                      .read(cartProvider.notifier)
                      .setQuantity(line.cartKey, line.stockAvailable),
                  child: const Text(
                    'Đồng bộ',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navyPrimary,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );

    final stepper = _Stepper(
      cartKey: line.cartKey,
      quantity: line.effectiveQuantity,
      enabledDecrease: !outOfStock,
      enabledIncrease: line.inStock,
      isAtMaxStock: line.inStock && line.effectiveQuantity >= line.stockAvailable,
      onTapQuantity: () => _showQuantityInputDialog(context, ref),
      onDecrease: () {
        if (line.effectiveQuantity > 1) {
          ref
              .read(cartProvider.notifier)
              .setQuantity(line.cartKey, line.effectiveQuantity - 1);
        } else {
          _confirmRemoveWhenDecreaseFromOne(context, ref);
        }
      },
      onIncrease: () {
        if (line.effectiveQuantity >= line.stockAvailable) {
          _showStockLimitSnackBar(context, line.stockAvailable);
          if (line.quantity > line.stockAvailable) {
            ref
                .read(cartProvider.notifier)
                .setQuantity(line.cartKey, line.stockAvailable);
          }
          return;
        }
        ref
            .read(cartProvider.notifier)
            .setQuantity(line.cartKey, line.effectiveQuantity + 1);
      },
    );

    final deleteBtn = IconButton(
      key: ValueKey('cart-delete-${line.cartKey}'),
      onPressed: () {
        ref.read(cartProvider.notifier).remove(line.cartKey);
        ref.read(cartSelectionProvider.notifier).prune([line.cartKey]);
      },
      icon: const Icon(Icons.delete_outline, size: 20),
      color: AppColors.outline,
      visualDensity: VisualDensity.compact,
      tooltip: 'Xoá khỏi giỏ',
    );

    final mainContentRow = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        checkbox,
        thumbnail,
        SizedBox(width: isMobile ? 10 : 14),
        Expanded(child: infoColumn),
        if (isWideRow) ...[
          SizedBox(
            width: 96,
            child: Text(
              unitStr,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ),
          SizedBox(
            width: 110,
            child: Center(child: stepper),
          ),
          SizedBox(
            width: 112,
            child: Text(
              totalStr,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: AppColors.flame,
              ),
            ),
          ),
          const SizedBox(width: 4),
          deleteBtn,
        ],
      ],
    );

    return Container(
      decoration: BoxDecoration(
        color: outOfStock ? AppColors.surfaceLow : Colors.white,
        border: isGroupedChild ? null : Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(isGroupedChild ? 12 : 14),
        boxShadow: isGroupedChild ? null : AppTokens.cardShadows,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!isGroupedChild)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: const BoxDecoration(
                color: AppColors.surfaceLow,
                borderRadius: BorderRadius.vertical(top: Radius.circular(13)),
                border: Border(bottom: BorderSide(color: AppColors.line)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.devices_outlined,
                    size: 15,
                    color: AppColors.navyPrimary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      product != null && product.categoryId.isNotEmpty
                          ? 'Danh mục: ${product.categoryId}'
                          : 'Sản phẩm công nghệ chính hãng',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                  const CustomerBadge(
                    label: 'Bảo hành chính hãng',
                    bgColor: Colors.white,
                    borderColor: AppColors.line,
                    fgColor: AppColors.onSurfaceVariant,
                    fontSize: 10.5,
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  ),
                ],
              ),
            ),
          Padding(
            padding: EdgeInsets.all(isMobile ? 12 : 14),
            child: isWideRow
                ? mainContentRow
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      mainContentRow,
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceLow,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Thành tiền',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ),
                                  Text(
                                    totalStr,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.flame,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            stepper,
                            const SizedBox(width: 4),
                            deleteBtn,
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildStockBadge(CartLine line) {
    final (Color bg, Color fg, String text) = !line.inStock
        ? (AppColors.crimsonBg, AppColors.crimson, 'Hết hàng')
        : line.stockAvailable <= 5
            ? (
                AppColors.flameSoft,
                AppColors.flame,
                'Còn hàng (Tồn: ${line.stockAvailable})',
              )
            : (
                AppColors.primaryFixed,
                AppColors.navyPrimary,
                'Còn ${line.stockAvailable} sản phẩm',
              );
    return CustomerBadge(
      label: text,
      bgColor: bg,
      fgColor: fg,
      fontWeight: FontWeight.w700,
      radius: 999,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.cartKey,
    required this.quantity,
    required this.enabledDecrease,
    required this.enabledIncrease,
    required this.isAtMaxStock,
    required this.onTapQuantity,
    required this.onDecrease,
    required this.onIncrease,
  });

  final String cartKey;
  final int quantity;
  final bool enabledDecrease;
  final bool enabledIncrease;
  final bool isAtMaxStock;
  final VoidCallback onTapQuantity;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;

  Widget _btn(IconData icon, bool enabled, bool dimmed, VoidCallback onTap) =>
      InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Icon(
            icon,
            size: 15,
            color: (!enabled || dimmed)
                ? AppColors.outlineVariant
                : AppColors.onSurface,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        border: Border.all(color: AppColors.line2),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _btn(Icons.remove, enabledDecrease, quantity <= 1, onDecrease),
          InkWell(
            key: ValueKey('cart-qty-display-$cartKey'),
            onTap: enabledIncrease ? onTapQuantity : null,
            child: Container(
              constraints: const BoxConstraints(minWidth: 32),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border.symmetric(
                  vertical: BorderSide(color: AppColors.line),
                ),
              ),
              child: Text(
                '$quantity',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.onSurface,
                ),
              ),
            ),
          ),
          _btn(Icons.add, enabledIncrease, isAtMaxStock, onIncrease),
        ],
      ),
    );
  }
}

class _QuantityInputDialog extends StatefulWidget {
  const _QuantityInputDialog({required this.line});

  final CartLine line;

  @override
  State<_QuantityInputDialog> createState() => _QuantityInputDialogState();
}

class _QuantityInputDialogState extends State<_QuantityInputDialog> {
  late final TextEditingController _ctrl =
      TextEditingController(text: '${widget.line.effectiveQuantity}');

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final line = widget.line;
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text(
        'Nhập số lượng mua',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              line.product?.name ?? line.productId,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Tồn kho khả dụng: ${line.stockAvailable} sản phẩm',
              style: const TextStyle(fontSize: 12, color: AppColors.outline),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('cart-qty-input-field'),
              controller: _ctrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'Số lượng (1 - ${line.stockAvailable})',
                filled: true,
                fillColor: AppColors.surfaceLow,
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
              onSubmitted: (val) {
                final parsed = int.tryParse(val.trim());
                Navigator.of(context).pop(parsed ?? line.effectiveQuantity);
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Đóng'),
        ),
        ElevatedButton(
          key: const ValueKey('cart-qty-confirm-button'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.navyPrimary,
            foregroundColor: Colors.white,
          ),
          onPressed: () {
            final parsed = int.tryParse(_ctrl.text.trim()) ?? 0;
            Navigator.of(context).pop(parsed);
          },
          child: const Text('Xác nhận'),
        ),
      ],
    );
  }
}
