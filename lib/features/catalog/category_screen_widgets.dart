// lib/features/catalog/category_screen_widgets.dart
part of 'category_screen.dart';

class _RemovableFilterTag extends StatelessWidget {
  const _RemovableFilterTag({required this.label, required this.onRemove});

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.primaryFixed),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AppColors.navyPrimary,
              ),
            ),
          ),
          const SizedBox(width: 4),
          InkWell(
            onTap: onRemove,
            borderRadius: BorderRadius.circular(999),
            child: const Icon(
              Icons.close_rounded,
              size: 14,
              color: AppColors.navyPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ViewToggleBtn extends StatelessWidget {
  const _ViewToggleBtn({
    required this.icon,
    required this.tooltip,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(7),
        child: Container(
          width: 30,
          height: 28,
          decoration: BoxDecoration(
            color: active ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(7),
            boxShadow: active ? AppTokens.cardShadows : null,
          ),
          child: Icon(
            icon,
            size: 17,
            color: active ? AppColors.navyPrimary : AppColors.outline,
          ),
        ),
      ),
    );
  }
}

class _MobileFilterHeader extends StatelessWidget {
  const _MobileFilterHeader({
    required this.cat,
    required this.query,
    required this.expanded,
    required this.hasLocalFilter,
    required this.onToggleExpanded,
  });

  final String? cat;
  final String? query;
  final bool expanded;
  final bool hasLocalFilter;
  final VoidCallback onToggleExpanded;

  @override
  Widget build(BuildContext context) {
    return CustomerCard(
      radius: 14,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.category_outlined,
                size: 16,
                color: AppColors.navyPrimary,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Danh mục sản phẩm',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: onToggleExpanded,
                style: OutlinedButton.styleFrom(
                  foregroundColor:
                      hasLocalFilter ? AppColors.flame : AppColors.navyPrimary,
                  side: BorderSide(
                    color: hasLocalFilter ? AppColors.flame : AppColors.line2,
                  ),
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: Icon(
                  expanded ? Icons.expand_less_rounded : Icons.tune_rounded,
                  size: 16,
                ),
                label: Text(
                  hasLocalFilter ? 'Bộ lọc • Đang bật' : 'Bộ lọc',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _CategoryChips(selectedCat: cat, query: query),
        ],
      ),
    );
  }
}

class _FilterSidebarCard extends StatelessWidget {
  const _FilterSidebarCard({
    required this.cat,
    required this.query,
    required this.items,
    required this.onlyInStock,
    required this.onlyLowStock,
    required this.includeOutOfStock,
    required this.priceRange,
    required this.showCategorySection,
    required this.onChangedInStock,
    required this.onChangedLowStock,
    required this.onChangedIncludeOos,
    required this.onChangedPriceRange,
    required this.onResetAll,
  });

  final String? cat;
  final String? query;
  final List<CatalogItem> items;
  final bool onlyInStock;
  final bool onlyLowStock;
  final bool includeOutOfStock;
  final _PriceRange priceRange;
  final bool showCategorySection;
  final ValueChanged<bool> onChangedInStock;
  final ValueChanged<bool> onChangedLowStock;
  final ValueChanged<bool> onChangedIncludeOos;
  final ValueChanged<_PriceRange> onChangedPriceRange;
  final VoidCallback onResetAll;

  @override
  Widget build(BuildContext context) {
    final inStockCount = items.where((i) => i.stockAvailable > 0).length;
    final lowStockCount =
        items.where((i) => i.stockAvailable > 0 && i.stockAvailable <= 5).length;
    final oosCount = items.where((i) => i.stockAvailable <= 0).length;

    return CustomerCard(
      radius: 16,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.tune_rounded,
                size: 18,
                color: AppColors.navyPrimary,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Bộ Lọc Đa Chiều',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              InkWell(
                onTap: onResetAll,
                child: const Text(
                  'Đặt lại',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.flame,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.line),
          if (showCategorySection) ...[
            const SizedBox(height: 12),
            const Row(
              children: [
                Icon(
                  Icons.grid_view_rounded,
                  size: 15,
                  color: AppColors.navyPrimary,
                ),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Danh mục sản phẩm',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _CategoryChips(selectedCat: cat, query: query),
            const SizedBox(height: 12),
            const Divider(height: 1, color: AppColors.line),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.warehouse_outlined,
                size: 15,
                color: AppColors.navyPrimary,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Tình trạng kho',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.flameSoft,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'Realtime',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.flame,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _FilterCheckTile(
            label: 'Còn hàng giao ngay',
            count: items.isEmpty ? null : inStockCount,
            value: onlyInStock,
            onChanged: onChangedInStock,
          ),
          _FilterCheckTile(
            label: 'Sắp hết (≤ 5 máy)',
            count: items.isEmpty ? null : lowStockCount,
            value: onlyLowStock,
            onChanged: onChangedLowStock,
          ),
          _FilterCheckTile(
            label: 'Xem cả hàng tạm hết',
            count: items.isEmpty ? null : oosCount,
            value: includeOutOfStock,
            onChanged: onChangedIncludeOos,
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.line),
          const SizedBox(height: 12),
          const Row(
            children: [
              Icon(
                Icons.payments_outlined,
                size: 15,
                color: AppColors.navyPrimary,
              ),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Khoảng giá',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final preset in _PriceRange.values)
                InkWell(
                  onTap: () => onChangedPriceRange(preset),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: priceRange == preset
                          ? AppColors.surfaceContainer
                          : AppColors.surfaceLow,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: priceRange == preset
                            ? AppColors.navyPrimary
                            : AppColors.line,
                      ),
                    ),
                    child: Text(
                      preset.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: priceRange == preset
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: priceRange == preset
                            ? AppColors.navyPrimary
                            : AppColors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FilterCheckTile extends StatelessWidget {
  const _FilterCheckTile({
    required this.label,
    required this.count,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final int? count;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: value ? AppColors.surfaceLow : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: Checkbox(
                value: value,
                activeColor: AppColors.navyPrimary,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                onChanged: (v) => onChanged(v ?? false),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: value ? FontWeight.w700 : FontWeight.w500,
                  color: AppColors.onSurface,
                ),
              ),
            ),
            if (count != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: value ? Colors.white : AppColors.surfaceLow,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: value
                        ? AppColors.navyPrimary
                        : AppColors.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CategoryChips extends ConsumerWidget {
  const _CategoryChips({this.selectedCat, this.query});

  final String? selectedCat;
  final String? query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(activeCategoriesProvider).when(
          loading: () => const SizedBox(
            height: 40,
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          ),
          error: (e, _) => Text(
            'Chưa tải được danh mục: $e',
            style: const TextStyle(fontSize: 12, color: AppColors.crimson),
          ),
          data: (list) {
            if (list.isEmpty) return const SizedBox.shrink();
            final hasSelected = selectedCat != null && selectedCat!.isNotEmpty;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in list)
                  _buildChip(
                    context: context,
                    icon: _kCategoryIcons[c.id] ?? Icons.devices_rounded,
                    label: c.name,
                    isSelected: selectedCat == c.id,
                    targetCat: selectedCat == c.id ? null : c.id,
                  ),
                _buildChip(
                  context: context,
                  icon: Icons.apps_rounded,
                  label: 'Tất cả',
                  isSelected: !hasSelected,
                  targetCat: null,
                ),
              ],
            );
          },
        );
  }

  Widget _buildChip({
    required BuildContext context,
    required IconData icon,
    required String label,
    required bool isSelected,
    required String? targetCat,
  }) {
    return ActionChip(
      avatar: Icon(
        icon,
        size: 17,
        color: isSelected ? AppColors.navyPrimary : AppColors.onSurfaceVariant,
      ),
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
          color: isSelected ? AppColors.navyPrimary : AppColors.onSurface,
        ),
      ),
      backgroundColor: isSelected ? AppColors.surfaceContainer : Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(9),
        side: BorderSide(
          color: isSelected ? AppColors.navyPrimary : AppColors.line,
          width: isSelected ? 1.5 : 1.0,
        ),
      ),
      onPressed: () => context.go(_categoryRoute(cat: targetCat, query: query)),
    );
  }
}

class _ResultsColumn extends ConsumerWidget {
  const _ResultsColumn({
    required this.cat,
    required this.query,
    required this.itemsAsync,
    required this.filteredItems,
    required this.isGridView,
    required this.hasLocalFilter,
    required this.onResetLocalFilters,
  });

  final String? cat;
  final String? query;
  final AsyncValue<List<CatalogItem>> itemsAsync;
  final List<CatalogItem> filteredItems;
  final bool isGridView;
  final bool hasLocalFilter;
  final VoidCallback onResetLocalFilters;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasQuery = query?.trim().isNotEmpty ?? false;
    final hasCat = cat?.trim().isNotEmpty ?? false;

    return itemsAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(36),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => CatalogErrorBox(
        title: 'Không tải được sản phẩm.',
        detail: '$e',
        margin: const EdgeInsets.all(8),
        onRetry: () {
          if (hasQuery || !hasCat) {
            final qKey = hasQuery ? query! : '';
            ref.read(catalogRepositoryProvider).invalidateProductCache();
            ref.invalidate(allCatalogProductsProvider);
            ref.invalidate(productSearchFutureProvider(qKey));
            ref.invalidate(productSearchItemsProvider(qKey));
          }
          if (hasCat) {
            ref.invalidate(categoryProductsStreamProvider(cat!));
            ref.invalidate(categoryProductsProvider(cat!));
          }
        },
      ),
      data: (items) {
        if (items.isEmpty) {
          if (hasCat && hasQuery) {
            return CustomerCard(
              radius: 16,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.search_off_rounded,
                    size: 48,
                    color: AppColors.outline,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Không tìm thấy sản phẩm nào khớp với từ khóa "$query" trong danh mục này.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        icon: const Icon(Icons.search, size: 16),
                        label: Text('Tìm "$query" trên tất cả danh mục'),
                        onPressed: () => context.go(_categoryRoute(query: query)),
                      ),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.navyPrimary,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.category_outlined, size: 16),
                        label: const Text('Xem tất cả trong danh mục này'),
                        onPressed: () => context.go(_categoryRoute(cat: cat)),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }
          return const CustomerCard(
            radius: 16,
            padding: EdgeInsets.all(32),
            child: Center(
              child: Text(
                'Không có sản phẩm nào phù hợp.',
                style: TextStyle(fontSize: 14, color: AppColors.onSurfaceVariant),
              ),
            ),
          );
        }

        if (filteredItems.isEmpty && hasLocalFilter) {
          return CustomerCard(
            radius: 16,
            padding: const EdgeInsets.all(28),
            child: Column(
              children: [
                const Icon(
                  Icons.filter_alt_off_outlined,
                  size: 42,
                  color: AppColors.outline,
                ),
                const SizedBox(height: 10),
                const Text(
                  'Không có sản phẩm nào khớp với bộ lọc đã chọn.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: onResetLocalFilters,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.navyPrimary,
                  ),
                  child: const Text('Xóa bộ lọc'),
                ),
              ],
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppColors.flameSoft,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(
                      Icons.verified_outlined,
                      size: 18,
                      color: AppColors.flame,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Đang hiển thị ${filteredItems.length} sản phẩm chính hãng · Bảo hành 12–24 tháng',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (isGridView)
              LayoutBuilder(
                builder: (_, constraints) {
                  final crossAxisCount = constraints.maxWidth >= 340
                      ? (constraints.maxWidth / 205).floor().clamp(2, 4)
                      : 1;
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 14,
                      mainAxisExtent: 312,
                    ),
                    itemCount: filteredItems.length,
                    itemBuilder: (_, index) {
                      final item = filteredItems[index];
                      return ProductCard(
                        item: item,
                        onTap: () => context.push(
                          '/product/${Uri.encodeComponent(item.product.id)}',
                        ),
                        onAddToCart: () => _addToCart(context, ref, item),
                      );
                    },
                  );
                },
              )
            else
              Column(
                children: [
                  for (var i = 0; i < filteredItems.length; i++) ...[
                    if (i > 0) const SizedBox(height: 10),
                    _ProductListTileCard(
                      item: filteredItems[i],
                      onTap: () => context.push(
                        '/product/${Uri.encodeComponent(filteredItems[i].product.id)}',
                      ),
                      onAddToCart: () =>
                          _addToCart(context, ref, filteredItems[i]),
                    ),
                  ],
                ],
              ),
          ],
        );
      },
    );
  }

  void _addToCart(BuildContext context, WidgetRef ref, CatalogItem item) {
    ref.read(cartProvider.notifier).add(item.product.id);
    AppFeedback.showSnackBar(
      context,
      'Đã thêm ${item.product.name} vào giỏ',
      duration: const Duration(seconds: 2),
    );
  }
}

class _ProductListTileCard extends StatelessWidget {
  const _ProductListTileCard({
    required this.item,
    required this.onTap,
    required this.onAddToCart,
  });

  final CatalogItem item;
  final VoidCallback onTap;
  final VoidCallback onAddToCart;

  @override
  Widget build(BuildContext context) {
    final p = item.product;
    return CustomerCard(
      radius: 14,
      padding: const EdgeInsets.all(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Row(
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: AppColors.surfaceLow,
                borderRadius: BorderRadius.circular(10),
              ),
              clipBehavior: Clip.antiAlias,
              child: ProductImage(product: p, cacheWidth: 240),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      StockChip(stockAvailable: item.stockAvailable),
                      if (p.sku.isNotEmpty)
                        Text(
                          'SKU: ${p.sku}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontFamily: 'monospace',
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    p.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    runSpacing: 6,
                    children: [
                      Text(
                        formatPrice(p.price),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.flame,
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: item.inStock ? onAddToCart : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.surfaceContainer,
                          foregroundColor: AppColors.navyPrimary,
                          disabledBackgroundColor: AppColors.surfaceLow,
                          disabledForegroundColor: AppColors.outline,
                          minimumSize: const Size(0, 34),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(9),
                          ),
                        ),
                        icon: const Icon(
                          Icons.add_shopping_cart_rounded,
                          size: 15,
                        ),
                        label: Text(
                          item.inStock ? 'Thêm vào giỏ' : 'Hết hàng',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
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

class _CategoryCommitmentStrip extends StatelessWidget {
  const _CategoryCommitmentStrip();

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.verified_outlined, 'Chính hãng 100%', 'Hoá đơn VAT đầy đủ'),
      (Icons.local_shipping_outlined, 'Giao nhanh 2H', 'Nội thành HCM & HN'),
      (Icons.sync_rounded, '1 đổi 1 trong 7 ngày', 'Lỗi kỹ thuật NSX'),
      (Icons.qr_code_2_rounded, 'VietQR & COD', 'Thanh toán an toàn'),
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.surfaceHigh),
      ),
      child: LayoutBuilder(
        builder: (_, constraints) {
          final isCompact = constraints.maxWidth < 700;
          final cols = isCompact ? 2 : 4;
          final w = (constraints.maxWidth - 12 * (cols - 1)) / cols;
          return Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              for (final (icon, title, sub) in items)
                SizedBox(
                  width: w,
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(color: AppColors.line),
                        ),
                        child: Icon(icon, size: 18, color: AppColors.navyPrimary),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.onSurface,
                              ),
                            ),
                            Text(
                              sub,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
