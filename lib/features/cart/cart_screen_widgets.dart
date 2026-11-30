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
