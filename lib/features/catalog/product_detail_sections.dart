// lib/features/catalog/product_detail_sections.dart
part of 'product_detail_screen.dart';

class _OptionChoiceCard extends StatelessWidget {
  const _OptionChoiceCard({
    required this.label,
    required this.priceDiff,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final double priceDiff;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppColors.surfaceContainer : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.navyPrimary : AppColors.line,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selected) ...[
              const Icon(
                Icons.check_circle_rounded,
                size: 15,
                color: AppColors.navyPrimary,
              ),
              const SizedBox(width: 5),
            ],
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      color: selected
                          ? AppColors.navyPrimary
                          : AppColors.onSurface,
                    ),
                  ),
                  if (priceDiff > 0)
                    Text(
                      '+${formatPrice(priceDiff)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.flame,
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
}

class _VoucherStrip extends StatelessWidget {
  const _VoucherStrip({required this.vouchers});

  final List<({String code, String title})> vouchers;

  @override
  Widget build(BuildContext context) {
    if (vouchers.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Mã ưu đãi áp dụng khi thanh toán:',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppColors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final v in vouchers)
              InkWell(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: v.code));
                  AppFeedback.showSnackBar(
                    context,
                    'Đã sao chép mã ${v.code}',
                    duration: const Duration(seconds: 2),
                  );
                },
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.flameSoft.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.flame.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.confirmation_number_outlined,
                        size: 13,
                        color: AppColors.flame,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          '${v.code} • ${v.title}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onFlameSoft,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _ProductDetailsSections extends StatelessWidget {
  const _ProductDetailsSections({
    required this.product,
    required this.specs,
    required this.policy,
  });

  final Product product;
  final List<ProductSpec> specs;
  final _StorePolicy policy;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Section(
          title: 'Thông số kỹ thuật',
          trailing: specs.isEmpty
              ? null
              : InkWell(
                  onTap: () => showFullSpecsDialog(
                    context,
                    product: product,
                    specs: specs,
                  ),
                  child: const Text(
                    'Xem tất cả >',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navyPrimary,
                    ),
                  ),
                ),
          child: specs.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    'Sản phẩm chưa có thông số.',
                    style: TextStyle(
                      fontSize: 13.5,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.line),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          for (var i = 0; i < (specs.length > 8 ? 8 : specs.length); i++)
                            Container(
                              color: i.isEven ? AppColors.surfaceLow : Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 38,
                                    child: Text(
                                      specKeyLabels[specs[i].key] ?? specs[i].key,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 62,
                                    child: Text(
                                      specs[i].value,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.onSurface,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (specs.length > 8) ...[
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () => showFullSpecsDialog(
                          context,
                          product: product,
                          specs: specs,
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.navyPrimary,
                          side: const BorderSide(color: AppColors.primaryFixed),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: const Icon(Icons.expand_more_rounded, size: 18),
                        label: Text(
                          'Xem cấu hình chi tiết (${specs.length} thông số)',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
        ),
        if (product.description != null &&
            product.description!.trim().isNotEmpty) ...[
          const SizedBox(height: 12),
          _Section(
            title: 'Mô tả',
            child: MarkdownBody(
              data: sanitizeMarkdown(product.description!),
              softLineBreak: true,
              selectable: true,
              styleSheet:
                  MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
                p: const TextStyle(
                  fontSize: 13.5,
                  height: 1.6,
                  color: AppColors.onSurfaceVariant,
                ),
                tableBorder: TableBorder.all(color: AppColors.line2),
              ),
            ),
          ),
        ],
        if (policy.hasAnyRow) ...[
          const SizedBox(height: 12),
          _Section(
            title: 'Chính sách',
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              children: [
                if (policy.warehouse != null)
                  _KeyValueRow(label: 'Kho', value: policy.warehouse!),
                if (policy.deliveryFee != null)
                  _KeyValueRow(label: 'Phí giao', value: policy.deliveryFee!),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _StorePolicy {
  const _StorePolicy({this.warehouse, this.deliveryFee, this.updatedAt});

  factory _StorePolicy.fromSettings(StoreSettings? store) {
    if (store == null) return const _StorePolicy();
    return _StorePolicy(
      warehouse: store.hasWarehouse ? store.address : null,
      deliveryFee:
          store.deliveryFeeFlat > 0 ? formatPrice(store.deliveryFeeFlat) : null,
      updatedAt:
          store.updatedAt == null ? null : formatDateTime(store.updatedAt!),
    );
  }

  final String? warehouse;
  final String? deliveryFee;
  final String? updatedAt;

  bool get hasAnyRow => warehouse != null || deliveryFee != null;
}

class _QuickCompare extends StatelessWidget {
  const _QuickCompare({
    required this.current,
    required this.currentStock,
    required this.others,
  });

  final Product current;
  final int currentStock;
  final List<CatalogItem> others;

  @override
  Widget build(BuildContext context) {
    final rows = [
      CatalogItem(
        product: current,
        stock: InventoryStock(productId: current.id, stockAvailable: currentStock),
      ),
      ...others,
    ];

    return _Section(
      title: 'So sánh nhanh',
      child: Column(
        children: [
          const _CompareRow(
            name: 'Sản phẩm',
            price: 'Giá',
            isHeader: true,
          ),
          for (var i = 0; i < rows.length; i++)
            _CompareRow(
              name: rows[i].product.name,
              price: formatPrice(rows[i].product.price),
              item: rows[i],
              highlight: i == 0,
            ),
        ],
      ),
    );
  }
}

class _CompareRow extends ConsumerWidget {
  const _CompareRow({
    required this.name,
    required this.price,
    this.item,
    this.isHeader = false,
    this.highlight = false,
  });

  final String name;
  final String price;
  final CatalogItem? item;
  final bool isHeader;
  final bool highlight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    var ram = '';
    var rom = '';
    var stock = '';

    if (!isHeader && item != null) {
      final specs = ref.watch(productSpecsProvider(item!.product.id)).value;
      if (specs != null) {
        for (final spec in specs) {
          if (spec.key == 'ram') ram = spec.value;
          if (spec.key == 'rom') rom = spec.value;
        }
      }
      stock = item!.stockAvailable.toString();
    }

    final style = TextStyle(
      fontSize: 12.5,
      height: 1.4,
      fontWeight: isHeader ? FontWeight.w700 : FontWeight.w500,
      color: isHeader ? AppColors.navyPrimary : AppColors.onSurfaceVariant,
    );

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: isHeader
            ? AppColors.surfaceContainer
            : (highlight ? AppColors.surfaceLow : Colors.transparent),
        border: const Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 34,
            child: Text(
              name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: style.copyWith(
                fontWeight: FontWeight.w700,
                color: isHeader ? AppColors.navyPrimary : AppColors.onSurface,
              ),
            ),
          ),
          Expanded(
            flex: 22,
            child: Text(
              price,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: isHeader
                  ? style
                  : style.copyWith(
                      color: AppColors.flame,
                      fontWeight: FontWeight.w800,
                    ),
            ),
          ),
          for (final (flex, val) in [
            (14, ram),
            (14, rom),
            (16, stock),
          ])
            Expanded(
              flex: flex,
              child: Text(
                val.isEmpty ? '—' : val,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: style,
              ),
            ),
        ],
      ),
    );
  }
}

class _RelatedProducts extends ConsumerStatefulWidget {
  const _RelatedProducts({required this.items});

  final List<CatalogItem> items;

  @override
  ConsumerState<_RelatedProducts> createState() => _RelatedProductsState();
}

class _RelatedProductsState extends ConsumerState<_RelatedProducts> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollBy(double delta) {
    if (!_scrollController.hasClients) return;
    final maxExtent = _scrollController.position.maxScrollExtent;
    final target = (_scrollController.offset + delta).clamp(0.0, maxExtent);
    _scrollController.animateTo(
      target,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    if (items.isEmpty) return const SizedBox.shrink();

    return CustomerCard(
      radius: 16,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 20,
                decoration: BoxDecoration(
                  color: AppColors.flame,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Sản phẩm cùng nhóm',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final isMobile = constraints.maxWidth < 560;
              final columns = isMobile ? 2 : 4;
              final spacing = isMobile ? 10.0 : 13.0;
              final cardWidth =
                  (constraints.maxWidth - spacing * (columns - 1)) / columns;
              final effectiveCardWidth = cardWidth < 160 ? 160.0 : cardWidth;
              final scrollStep = (effectiveCardWidth + spacing) * 2;

              return SizedBox(
                height: isMobile ? 286 : 312,
                child: Stack(
                  children: [
                    ScrollConfiguration(
                      behavior: ScrollConfiguration.of(context).copyWith(
                        dragDevices: const {
                          PointerDeviceKind.touch,
                          PointerDeviceKind.mouse,
                          PointerDeviceKind.trackpad,
                        },
                      ),
                      child: ListView.separated(
                        controller: _scrollController,
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        itemCount: items.length,
                        separatorBuilder: (_, __) => SizedBox(width: spacing),
                        itemBuilder: (_, index) {
                          final item = items[index];
                          return ProductCard(
                            item: item,
                            width: effectiveCardWidth,
                            onTap: () => context.push(
                              '/product/${Uri.encodeComponent(item.product.id)}',
                            ),
                            onAddToCart: () => ref
                                .read(cartProvider.notifier)
                                .add(item.product.id),
                          );
                        },
                      ),
                    ),
                    Positioned(
                      left: 4,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: _DetailCarouselButton(
                          icon: Icons.chevron_left_rounded,
                          tooltip: 'Trước',
                          onPressed: () => _scrollBy(-scrollStep),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 4,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: _DetailCarouselButton(
                          icon: Icons.chevron_right_rounded,
                          tooltip: 'Tiếp',
                          onPressed: () => _scrollBy(scrollStep),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DetailCarouselButton extends StatelessWidget {
  const _DetailCarouselButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.96),
      elevation: 3,
      shadowColor: Colors.black26,
      shape: const CircleBorder(
        side: BorderSide(color: AppColors.line),
      ),
      child: SizedBox(
        width: 36,
        height: 36,
        child: IconButton(
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 36, height: 36),
          tooltip: tooltip,
          onPressed: onPressed,
          icon: Icon(icon, size: 22, color: AppColors.navyPrimary),
        ),
      ),
    );
  }
}

class _QuantityPicker extends ConsumerWidget {
  const _QuantityPicker({required this.productId, required this.max});

  final String productId;
  final int max;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quantity = ref.watch(quantityProvider(productId));
    final capped = max > 0 && quantity > max ? max : quantity;
    void setQty(int next) =>
        ref.read(quantityProvider(productId).notifier).set(next);

    Widget stepBtn(String icon, VoidCallback? onTap) => InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Text(
              icon,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: onTap == null ? AppColors.outline : AppColors.onSurface,
              ),
            ),
          ),
        );

    return Row(
      children: [
        const Text(
          'Số lượng',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: AppColors.onSurfaceVariant,
          ),
        ),
        const Spacer(),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceLow,
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              stepBtn(
                '−',
                max > 0 && capped > 1 ? () => setQty(capped - 1) : null,
              ),
              SizedBox(
                width: 38,
                child: Text(
                  '$capped',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              stepBtn(
                '+',
                max > 0 && capped < max ? () => setQty(capped + 1) : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MobileBuyBar extends ConsumerWidget {
  const _MobileBuyBar({
    required this.product,
    required this.stockAvailable,
    required this.isDesktop,
  });

  final Product product;
  final int stockAvailable;
  final bool isDesktop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (isDesktop) return const SizedBox.shrink();
    final inStock = stockAvailable > 0;

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        decoration: const BoxDecoration(
          color: AppColors.card,
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        child: Row(
          children: [
            Expanded(
              flex: 5,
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
                  side: BorderSide(
                    color: inStock ? AppColors.navyPrimary : AppColors.line,
                  ),
                  minimumSize: const Size(0, 44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  '🛒 Giỏ',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              flex: 7,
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
                  minimumSize: const Size(0, 44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  'Mua ngay',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.child,
    this.title,
    this.trailing,
    this.padding = const EdgeInsets.all(16),
  });

  final String? title;
  final Widget? trailing;
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(14),
        boxShadow: AppTokens.cardShadows,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            Row(
              children: [
                Container(
                  width: 4,
                  height: 18,
                  decoration: BoxDecoration(
                    color: AppColors.navyPrimary,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.onSurface,
                    ),
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 12),
          ],
          child,
        ],
      ),
    );
  }
}

class _KeyValueRow extends StatelessWidget {
  const _KeyValueRow({
    required this.label,
    required this.value,
    this.mono = false,
  });

  final String label;
  final String value;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 38,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            flex: 62,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
                fontFamily: mono ? 'monospace' : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
