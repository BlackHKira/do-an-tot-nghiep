part of 'cart_screen.dart';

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
