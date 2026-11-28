// lib/features/cart/checkout_screen_sections.dart
part of 'checkout_screen.dart';

/// Card trắng chuẩn Stitch có vạch accent gradient `#00288E -> #A73A00` ở cạnh trên.
class StitchAccentCard extends StatelessWidget {
  const StitchAccentCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(22),
    this.radius = 16,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: AppColors.line),
        boxShadow: AppTokens.cardShadows,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 3.5,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.navyPrimary, AppColors.flameBright],
              ),
            ),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

/// Thanh tiến trình 3 bước dùng chung cho Checkout, VietQR Payment và Order Success.
class CheckoutFlowStepper extends StatelessWidget {
  const CheckoutFlowStepper({
    super.key,
    required this.activeStep,
    this.itemCount,
    this.isQrPayment = false,
  });

  /// 1: Giỏ hàng, 2: Giao hàng & Thanh toán, 3: Hoàn tất đơn hàng.
  final int activeStep;
  final int? itemCount;
  final bool isQrPayment;

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.sizeOf(context).width < 560;
    final step1Sub = itemCount != null
        ? 'Đã xác nhận $itemCount món'
        : 'Đã kiểm tra giỏ hàng';
    final step2Sub = activeStep > 2
        ? 'Đã xác nhận'
        : (isQrPayment ? '• Chờ quét mã VietQR' : '• Đang xử lý');
    final step3Sub = activeStep >= 3 ? 'Đã hoàn tất' : 'Biên nhận & Bảo hành';

    Widget stepNode({
      required int step,
      required String title,
      required String subtitle,
      required IconData activeIcon,
    }) {
      final isDone = activeStep > step || (step == 3 && activeStep == 3);
      final isActive = activeStep == step && step != 3;

      final Color ringBg = isDone
          ? AppColors.navyPrimary.withValues(alpha: 0.1)
          : (isActive ? AppColors.flameSoft : Colors.transparent);
      final Color circleBg = isDone
          ? (step == 3 ? AppColors.emerald : AppColors.navyPrimary)
          : (isActive ? AppColors.flame : AppColors.surfaceLow);
      final Color iconColor =
          (isDone || isActive) ? Colors.white : AppColors.outline;
      final Color titleColor = isDone
          ? (step == 3 ? AppColors.emerald : AppColors.navyPrimary)
          : (isActive ? AppColors.flame : AppColors.onSurfaceVariant);

      return Expanded(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: isCompact ? 38 : 44,
              height: isCompact ? 38 : 44,
              decoration: BoxDecoration(
                color: ringBg,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Container(
                width: isCompact ? 30 : 34,
                height: isCompact ? 30 : 34,
                decoration: BoxDecoration(
                  color: circleBg,
                  shape: BoxShape.circle,
                  border: (!isDone && !isActive)
                      ? Border.all(color: AppColors.surfaceHigh)
                      : null,
                ),
                child: Icon(
                  isDone ? Icons.check_rounded : activeIcon,
                  size: isCompact ? 16 : 18,
                  color: iconColor,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: isCompact ? 11.5 : 13,
                fontWeight: FontWeight.w800,
                color: titleColor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: isCompact ? 10 : 11.5,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: isActive ? AppColors.flame : AppColors.outline,
              ),
            ),
          ],
        ),
      );
    }

    Widget connector(bool reached) => SizedBox(
          width: isCompact ? 20 : 68,
          child: Padding(
            padding: EdgeInsets.only(bottom: isCompact ? 34 : 38),
            child: Container(
              height: 3,
              decoration: BoxDecoration(
                color: reached ? AppColors.navyPrimary : AppColors.surfaceHigh,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
        );

    return CustomerCard(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 10 : 28,
        vertical: isCompact ? 14 : 18,
      ),
      radius: 16,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          stepNode(
            step: 1,
            title: '1. Giỏ hàng',
            subtitle: step1Sub,
            activeIcon: Icons.shopping_cart_outlined,
          ),
          connector(activeStep >= 2),
          stepNode(
            step: 2,
            title: isCompact
                ? '2. Giao & TT'
                : '2. Giao hàng & Thanh toán',
            subtitle: step2Sub,
            activeIcon: isQrPayment
                ? Icons.qr_code_2_rounded
                : Icons.local_shipping_outlined,
          ),
          connector(activeStep >= 3),
          stepNode(
            step: 3,
            title: isCompact ? '3. Hoàn tất' : '3. Hoàn tất đơn hàng',
            subtitle: step3Sub,
            activeIcon: Icons.verified_outlined,
          ),
        ],
      ),
    );
  }
}

extension _CheckoutScreenSections on _CheckoutScreenState {
  Widget _cardHeader({
    required IconData icon,
    required String title,
    Widget? trailing,
    bool wrapTrailing = false,
  }) {
    final iconBox = Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: 19, color: AppColors.navyPrimary),
    );
    final titleText = Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: AppColors.onSurface,
      ),
    );

    if (wrapTrailing && trailing != null) {
      return SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                iconBox,
                const SizedBox(width: 12),
                Flexible(child: titleText),
              ],
            ),
            trailing,
          ],
        ),
      );
    }

    return Row(
      children: [
        iconBox,
        const SizedBox(width: 12),
        Expanded(child: titleText),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          trailing,
        ],
      ],
    );
  }

  InputDecoration _stitchInputDecoration({
    required String label,
    String? hint,
    IconData? icon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: icon != null
          ? Icon(icon, size: 19, color: AppColors.navyPrimary)
          : null,
      filled: true,
      fillColor: AppColors.surfaceLow,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.surfaceHigh),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.surfaceHigh),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.navyPrimary, width: 1.5),
      ),
    );
  }

  Widget _vatField({
    required TextEditingController controller,
    required String label,
    String? hint,
    TextInputType? keyboardType,
    required String emptyMessage,
    String? Function(String trimmed)? extraCheck,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: _stitchInputDecoration(label: label, hint: hint),
      validator: (v) {
        if (!_requireInvoice) return null;
        final trimmed = v?.trim() ?? '';
        if (trimmed.isEmpty) return emptyMessage;
        return extraCheck?.call(trimmed);
      },
    );
  }

  Widget _buildSavedAddressRadioCard({
    required SavedAddress addr,
    required CustomerTier tier,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.surfaceLow : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.navyPrimary : AppColors.line,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                isSelected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 20,
                color: isSelected ? AppColors.navyPrimary : AppColors.outline,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              addr.receiverName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                                color: AppColors.onSurface,
                              ),
                            ),
                            Text(
                              '• ${addr.phone}',
                              style: const TextStyle(
                                color: AppColors.navyPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            if (tier != CustomerTier.newbie)
                              CustomerBadge(
                                label: tier.label,
                                bgColor: AppColors.flameSoft,
                                fgColor: AppColors.flame,
                                fontSize: 10.5,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (addr.isDefault)
                        const CustomerBadge(
                          label: 'MẶC ĐỊNH',
                          bgColor: AppColors.navyPrimary,
                          fgColor: Colors.white,
                          fontSize: 10,
                          radius: 6,
                          padding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    addr.fullAddress,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.onSurfaceVariant,
                      height: 1.4,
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

  Widget _buildVietQrInlinePreviewCard({
    required num total,
    required StoreSettings? storeSettings,
  }) {
    final bankBin = (storeSettings?.bankBin.isNotEmpty ?? false)
        ? storeSettings!.bankBin
        : '970436';
    final bankAccountNo = (storeSettings?.bankAccountNo.isNotEmpty ?? false)
        ? storeSettings!.bankAccountNo
        : '0000000000';
    final bankAccountName = (storeSettings?.bankAccountName.isNotEmpty ?? false)
        ? storeSettings!.bankAccountName
        : 'DHHSHOP SMART ELECTRONICS';

    final qrUrl = VietQrHelper.buildQuickLink(
      bankBin: bankBin,
      bankAccountNo: bankAccountNo,
      amount: total,
      content: 'DHHTHANHTOAN',
      accountName: bankAccountName,
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primaryFixed),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.qr_code_2_rounded,
                size: 20,
                color: AppColors.navyPrimary,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Mã thanh toán VietQR (Napas 247)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navyPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const CustomerBadge(
                label: 'MIỄN PHÍ GD',
                bgColor: AppColors.emeraldBg,
                fgColor: AppColors.emerald,
                fontSize: 10.5,
                padding: EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final isCompact = constraints.maxWidth < 420;
              final qrWidget = Container(
                width: isCompact ? 140 : 160,
                height: isCompact ? 170 : 190,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.line),
                  boxShadow: AppTokens.cardShadows,
                ),
                child: Image.network(
                  qrUrl,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Center(
                    child: Icon(Icons.qr_code_2_rounded, size: 48, color: AppColors.outline),
                  ),
                ),
              );

              final infoWidget = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 4,
                    runSpacing: 2,
                    children: [
                      const Text(
                        'Số tiền: ',
                        style: TextStyle(fontSize: 12.5, color: AppColors.onSurfaceVariant),
                      ),
                      Text(
                        formatPrice(total),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: AppColors.flame,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Chủ TK: $bankAccountName',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          'STK: $bankAccountNo',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.navyPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      InkWell(
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: bankAccountNo));
                          AppFeedback.showSnackBar(context, 'Đã sao chép STK: $bankAccountNo');
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainer,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.copy_rounded, size: 12, color: AppColors.navyPrimary),
                              SizedBox(width: 3),
                              Text('Copy', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.navyPrimary)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Quý khách có thể quét mã QR bằng app ngân hàng bất kỳ. Sau khi bấm "Đặt hàng", mã thanh toán kèm mã đơn hàng chính thức sẽ được kích hoạt.',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.outline,
                      height: 1.35,
                    ),
                  ),
                ],
              );

              if (isCompact) {
                return Column(
                  children: [
                    Center(child: qrWidget),
                    const SizedBox(height: 12),
                    infoWidget,
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  qrWidget,
                  const SizedBox(width: 14),
                  Expanded(child: infoWidget),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard({
    required List<CartLine> items,
    required num subtotal,
    required CustomerTier tier,
    required num tierDiscount,
    required String? voucherCode,
    required num voucherDiscount,
    required num totalDiscount,
    required num deliveryFee,
    required num total,
    required String storeBankAccountNo,
    required String storeBankAccountName,
    bool showSubmitButton = true,
  }) {
    return StitchAccentCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.qr_code_2_rounded,
                size: 20,
                color: AppColors.flame,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Tóm tắt đơn hàng',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              CustomerBadge(
                label: '${items.length} mặt hàng',
                bgColor: AppColors.primaryFixed,
                fgColor: AppColors.navyPrimary,
                fontSize: 11.5,
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              ),
            ],
          ),
          const Divider(height: 22),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 260),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(height: 16),
              itemBuilder: (context, idx) {
                final line = items[idx];
                final p = line.product;
                return Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLow,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.surfaceHigh),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: p != null
                            ? ProductImage(
                                product: p,
                                customImageData: line.customImageData,
                              )
                            : AppProductImage(
                                image: line.customImageData,
                                width: 44,
                                height: 44,
                              ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p?.name ?? line.productId,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onSurface,
                            ),
                          ),
                          if (line.selectedOptions.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              line.selectedOptionsSummary,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.navyPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          const SizedBox(height: 2),
                          Text(
                            'SL: ${line.effectiveQuantity} × ${formatPrice(line.unitPrice)}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      formatPrice(line.lineTotal),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const Divider(height: 22),
          CustomerKVRow(
            label: 'Tiền hàng',
            value: formatPrice(subtotal),
            labelStyle: const TextStyle(color: AppColors.onSurfaceVariant),
            valueStyle: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
          if (tier != CustomerTier.newbie)
            CustomerKVRow(
              label: 'Ưu đãi ${tier.label} (-${tier.formattedDiscountPercent})',
              value: tierDiscount > 0 ? '-${formatPrice(tierDiscount)}' : '0₫',
              labelStyle: TextStyle(
                color: tier.color,
                fontWeight: FontWeight.w600,
              ),
              valueStyle: TextStyle(
                color: tier.color,
                fontWeight: FontWeight.w700,
              ),
            ),
          if (voucherDiscount > 0 && voucherCode != null)
            CustomerKVRow(
              label: 'Voucher ($voucherCode)',
              value: '-${formatPrice(voucherDiscount)}',
              labelStyle: const TextStyle(
                color: AppColors.emerald,
                fontWeight: FontWeight.w600,
              ),
              valueStyle: const TextStyle(
                color: AppColors.emerald,
                fontWeight: FontWeight.w700,
              ),
            ),
          CustomerKVRow(
            label: 'Phí vận chuyển',
            value: deliveryFee == 0
                ? (tier.freeShipThreshold == 0
                    ? 'Miễn phí (${tier.label})'
                    : 'Miễn phí')
                : formatPrice(deliveryFee),
            labelStyle: const TextStyle(color: AppColors.onSurfaceVariant),
            valueStyle: TextStyle(
              fontWeight: FontWeight.w700,
              color: deliveryFee == 0
                  ? AppColors.emerald
                  : AppColors.onSurface,
            ),
          ),
          const Divider(height: 22),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Tổng thanh toán',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                formatPrice(total),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: AppColors.flame,
                ),
              ),
            ],
          ),
          if (_selectedPayment == PaymentMethod.bankTransfer) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.flameSoft.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.flame.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.qr_code_scanner_rounded,
                    size: 18,
                    color: AppColors.flame,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      storeBankAccountNo.isNotEmpty
                          ? 'Cổng VietQR EMVCo (${storeBankAccountName.isNotEmpty ? storeBankAccountName : 'DHHShop'} • STK $storeBankAccountNo) sẽ sinh mã QR động ngay ở bước tiếp theo.'
                          : 'Hệ thống sẽ tự động sinh mã VietQR EMVCo kèm nội dung chuyển khoản chuẩn ở bước tiếp theo.',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.onFlameSoft,
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (showSubmitButton) ...[
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: _buildPlaceOrderButton(
                items: items,
                deliveryFee: deliveryFee,
                totalDiscount: totalDiscount,
                voucherCode: voucherCode,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPlaceOrderButton({
    required List<CartLine> items,
    required num deliveryFee,
    required num totalDiscount,
    String? voucherCode,
  }) {
    return ElevatedButton(
      onPressed: _isSubmitting || !_agreeTerms
          ? null
          : () => _handlePlaceOrder(
                items: items,
                deliveryFee: deliveryFee,
                tierDiscount: totalDiscount,
                voucherCode: voucherCode,
                defaultCity: _selectedZone?.city ?? 'Hà Nội',
                defaultDistrict: _selectedZone?.district ?? 'Địa chỉ khách',
              ),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.flame,
        disabledBackgroundColor: AppColors.line2,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      child: _isSubmitting
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Text(
              _selectedPayment == PaymentMethod.bankTransfer
                  ? 'Xác nhận & Thanh toán VietQR →'
                  : 'Xác nhận đặt hàng (COD) →',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
              ),
            ),
    );
  }

  Widget _buildMobileBottomBar({
    required List<CartLine> items,
    required num deliveryFee,
    required num totalDiscount,
    String? voucherCode,
    required num total,
  }) {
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
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Expanded(
                flex: 4,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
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
                      formatPrice(total),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w900,
                        color: AppColors.flame,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 6,
                child: SizedBox(
                  height: 44,
                  child: _buildPlaceOrderButton(
                    items: items,
                    deliveryFee: deliveryFee,
                    totalDiscount: totalDiscount,
                    voucherCode: voucherCode,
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
