// lib/features/cart/cart_screen_widgets.dart
part of 'cart_screen.dart';

extension _CartScreenWidgets on _CartScreenState {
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
