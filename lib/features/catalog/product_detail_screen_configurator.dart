part of 'product_detail_screen.dart';

class _ProductConfigurator extends ConsumerWidget {
  const _ProductConfigurator({
    required this.product,
    required this.categoryName,
    required this.stockAvailable,
    required this.effectivePrice,
    required this.resolvedOptions,
    required this.policy,
    required this.isDesktop,
    required this.onSelectOption,
  });

  final Product product;
  final String? categoryName;
  final int stockAvailable;
  final double effectivePrice;
  final Map<String, String> resolvedOptions;
  final _StorePolicy policy;
  final bool isDesktop;
  final void Function(String optionName, String choiceLabel) onSelectOption;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inStock = stockAvailable > 0;
    final authUser = ref.watch(authStateProvider).value;
    final loyalty =
        authUser != null ? ref.watch(currentCustomerLoyaltyProvider) : null;
    final reviews =
        ref.watch(productReviewsProvider(product.id)).value ??
            const <ProductReview>[];
    final reviewCount = reviews.length;
    final avgRating = reviewCount == 0
        ? 0.0
        : reviews.fold<int>(0, (s, r) => s + r.rating) / reviewCount;
    final vouchers =
        ref.watch(voucherSettingsProvider).value?.items.where((v) => v.enabled).take(3).toList() ??
            const [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const CustomerBadge(
              label: 'CHÍNH HÃNG DHHSHOP',
              bgColor: AppColors.surfaceContainer,
              fgColor: AppColors.navyPrimary,
            ),
            if (product.sku.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.surfaceLow,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.line),
                ),
                child: SelectableText(
                  'SKU: ${product.sku}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SelectableText(
                product.name,
                style: TextStyle(
                  fontSize: isDesktop ? 26 : 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.onSurface,
                  letterSpacing: -0.5,
                  height: 1.25,
                ),
              ),
            ),
            const SizedBox(width: 6),
            IconButton(
              key: const ValueKey('copy_product_name_btn'),
              icon: const Icon(Icons.copy_rounded, size: 18),
              color: AppColors.onSurfaceVariant,
              tooltip: 'Sao chép tên sản phẩm',
              visualDensity: VisualDensity.compact,
              onPressed: () {
                Clipboard.setData(ClipboardData(text: product.name));
                AppFeedback.showSnackBar(
                  context,
                  'Đã sao chép tên sản phẩm',
                  duration: const Duration(seconds: 2),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var s = 1; s <= 5; s++)
                  Icon(
                    s <= avgRating.round() && reviewCount > 0
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    size: 17,
                    color: AppColors.warn,
                  ),
                const SizedBox(width: 5),
                Text(
                  reviewCount == 0
                      ? 'Chưa có đánh giá'
                      : '${avgRating.toStringAsFixed(1)} / 5.0 ($reviewCount)',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
              ],
            ),
            const Text('•', style: TextStyle(color: AppColors.outlineVariant)),
            StockChip(stockAvailable: stockAvailable),
            Text(
              '$stockAvailable sản phẩm',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.surfaceHigh),
            boxShadow: AppTokens.cardShadows,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                formatPrice(effectivePrice),
                style: TextStyle(
                  fontSize: isDesktop ? 32 : 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.flame,
                  letterSpacing: -0.9,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: AppColors.surfaceLow,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.surfaceHigh),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      decoration: const BoxDecoration(
                        color: AppColors.flame,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.workspace_premium_rounded,
                        size: 14,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        loyalty != null && loyalty.currentTier.discountPercent > 0
                            ? 'Ưu đãi độc quyền ${loyalty.currentTier.label}: giảm thêm ${loyalty.currentTier.formattedDiscountPercent} khi thanh toán.'
                            : 'Thành viên VIP DHHShop được giảm thêm đến 3% & miễn phí vận chuyển.',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Consumer(
                builder: (ctx, ref, _) {
                  final quote = ref.watch(activeTradeInQuoteProvider);
                  if (quote == null) {
                    return InkWell(
                      onTap: () => showTradeInEstimatorDialog(
                        ctx,
                        ref,
                        targetProduct: product,
                        targetPrice: effectivePrice,
                      ),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.flameSoft,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppColors.flame.withValues(alpha: 0.3),
                          ),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.autorenew_rounded,
                              size: 18,
                              color: AppColors.flame,
                            ),
                            SizedBox(width: 9),
                            Expanded(
                              child: Text(
                                'Thu cũ lên đời sản phẩm này — Trợ giá đến 2.500.000₫',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.onFlameSoft,
                                ),
                              ),
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Định giá →',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppColors.flame,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  final netPay = quote.netPayableFor(effectivePrice);
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.emeraldBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.emerald.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.autorenew_rounded,
                              size: 17,
                              color: AppColors.emerald,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Thu cũ: ${quote.device.name} (${quote.selectedStorage.label})',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.emerald,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () => showTradeInEstimatorDialog(
                                ctx,
                                ref,
                                targetProduct: product,
                                targetPrice: effectivePrice,
                              ),
                              child: const Text(
                                'Đổi máy',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.navyPrimary,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            InkWell(
                              onTap: () => ref
                                  .read(activeTradeInQuoteProvider.notifier)
                                  .clearQuote(),
                              child: const Icon(
                                Icons.close_rounded,
                                size: 16,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Dự kiến thu cũ + trợ giá: -${formatPrice(quote.totalCredit)}  •  Chỉ cần bù thêm: ${formatPrice(netPay)}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        if (product.options.isNotEmpty) ...[
          const SizedBox(height: 14),
          for (final opt in product.options)
            if (opt.choices.isNotEmpty) ...[
              Text(
                'Chọn ${opt.name}:',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final choice in opt.choices)
                    _OptionChoiceCard(
                      label: choice.label,
                      priceDiff: choice.priceDiff,
                      selected: resolvedOptions[opt.name] == choice.label,
                      onTap: () => onSelectOption(opt.name, choice.label),
                    ),
                ],
              ),
              const SizedBox(height: 12),
            ],
        ] else
          const SizedBox(height: 14),
        CustomerCard(
          radius: 14,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _KeyValueRow(label: 'SKU', value: product.sku, mono: true),
              _KeyValueRow(label: 'Danh mục', value: categoryName ?? '—'),
              if (policy.warehouse != null)
                _KeyValueRow(label: 'Kho', value: policy.warehouse!),
              if (policy.updatedAt != null)
                _KeyValueRow(label: 'Cập nhật', value: policy.updatedAt!),
              const SizedBox(height: 10),
              _QuantityPicker(productId: product.id, max: stockAvailable),
              if (isDesktop) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: inStock
                            ? () => _addSelectedToCart(
                                  context,
                                  ref,
                                  product: product,
                                  stockAvailable: stockAvailable,
                                )
                            : null,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.navyPrimary,
                          backgroundColor: AppColors.surfaceContainer,
                          disabledBackgroundColor: AppColors.surfaceLow,
                          disabledForegroundColor: AppColors.outline,
                          minimumSize: const Size(0, 48),
                          side: BorderSide(
                            color: inStock
                                ? AppColors.navyPrimary
                                : AppColors.line,
                            width: 1.4,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                        child: const Text(
                          '🛒 Thêm giỏ',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: inStock
                            ? () => _buyNow(
                                  context,
                                  ref,
                                  product: product,
                                  stockAvailable: stockAvailable,
                                )
                            : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.flame,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                        child: const Text(
                          'Mua ngay',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              _VoucherStrip(
                vouchers: vouchers.isNotEmpty
                    ? [
                        for (final v in vouchers)
                          (code: v.code, title: v.title),
                      ]
                    : [
                        for (final v in kAvailableShopVouchers.take(3))
                          (code: v.code, title: v.title),
                      ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

