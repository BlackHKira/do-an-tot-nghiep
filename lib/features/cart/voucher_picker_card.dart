// lib/features/cart/voucher_picker_card.dart
// Thẻ chọn / nhập Mã Khuyến Mãi Shop dùng chung giữa Giỏ hàng và Thanh toán.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/voucher_settings.dart';
import '../orders/order_providers.dart';
import '../shell/customer_ui.dart';
import 'cart_controller.dart';

/// Tìm voucher khả dụng khớp với [code] (bỏ qua voucher đã dùng hoặc tắt).
VoucherItemConfig? findActiveVoucherConfig(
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

/// Thẻ chọn và nhập mã khuyến mãi của Shop.
///
/// Dùng chung ở cả `CartScreen` (`keyPrefix: 'cart'`) và `CheckoutScreen`
/// (`keyPrefix: 'checkout'`) để khách mua ngay (`mode=buy_now`) vẫn chọn,
/// nhập hoặc bỏ chọn voucher trực tiếp tại màn thanh toán.
class ShopVoucherPickerCard extends ConsumerStatefulWidget {
  const ShopVoucherPickerCard({
    super.key,
    required this.selectedSubtotal,
    required this.voucherSettings,
    this.keyPrefix = 'cart',
    this.emptySelectionHint = 'Chọn SP để dùng',
    this.emptySelectionSnackbar,
  });

  final num selectedSubtotal;
  final VoucherSettings voucherSettings;
  final String keyPrefix;
  final String emptySelectionHint;
  final String? emptySelectionSnackbar;

  @override
  ConsumerState<ShopVoucherPickerCard> createState() =>
      _ShopVoucherPickerCardState();
}

class _ShopVoucherPickerCardState extends ConsumerState<ShopVoucherPickerCard> {
  final _voucherInputCtrl = TextEditingController();

  @override
  void dispose() {
    _voucherInputCtrl.dispose();
    super.dispose();
  }

  void _selectVoucher(VoucherItemConfig voucher) {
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
    if (!voucher.isEligible(widget.selectedSubtotal)) {
      final needed = voucher.remainingToUnlock(widget.selectedSubtotal);
      AppFeedback.showSnackBar(
        context,
        widget.selectedSubtotal <= 0
            ? (widget.emptySelectionSnackbar ??
                'Vui lòng chọn ít nhất 1 sản phẩm để dùng mã ${voucher.code}.')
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

  void _applyTypedVoucher(List<VoucherItemConfig> availableVouchers) {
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
      _selectVoucher(match);
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabledVouchers =
        widget.voucherSettings.items.where((v) => v.enabled).toList();
    final usedVouchers = ref.watch(usedVoucherCodesProvider);
    final usableCount = enabledVouchers
        .where((v) => !usedVouchers.contains(v.code.toUpperCase()))
        .length;
    final selectedCode = ref.watch(selectedVoucherCodeProvider);
    final activeVoucher = findActiveVoucherConfig(
      selectedCode,
      widget.voucherSettings,
      usedCodes: usedVouchers,
    );
    final appliedDiscount = activeVoucher != null
        ? activeVoucher.calculateDiscount(widget.selectedSubtotal)
        : 0;
    final prefix = widget.keyPrefix;

    return CustomerCard(
      key: ValueKey('$prefix-voucher-card'),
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
                    onSubmitted: (_) => _applyTypedVoucher(enabledVouchers),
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
                  onPressed: () => _applyTypedVoucher(enabledVouchers),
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
                    key: ValueKey('$prefix-voucher-clear-btn'),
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
          else if (activeVoucher != null && widget.selectedSubtotal > 0)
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
                    key: ValueKey('$prefix-voucher-clear-btn'),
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
                  key: ValueKey('$prefix-voucher-clear-btn'),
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
    required bool isSelected,
    bool isUsed = false,
  }) {
    final eligible = !isUsed && voucher.isEligible(widget.selectedSubtotal);
    final active = !isUsed && isSelected && eligible;
    final remaining = voucher.remainingToUnlock(widget.selectedSubtotal);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: ValueKey('${widget.keyPrefix}-voucher-option-${voucher.code}'),
        borderRadius: BorderRadius.circular(10),
        onTap: isUsed ? null : () => _selectVoucher(voucher),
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
                              : (widget.selectedSubtotal <= 0
                                  ? widget.emptySelectionHint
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
}
