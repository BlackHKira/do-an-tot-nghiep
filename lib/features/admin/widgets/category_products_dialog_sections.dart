part of 'category_products_dialog.dart';

extension _CategoryProductsDialogSections on _CategoryProductsManagerDialogState {
  Widget _buildSkuPill(SellerStockItem item) {
    return InkWell(
      onTap: () => _copyText(
        item.sku.isNotEmpty ? item.sku : item.productId,
        'mã SKU',
      ),
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: adminCardDecoration(
          color: AppColors.surfaceLow,
          radius: 6,
          shadow: false,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                item.sku.isNotEmpty ? item.sku : '---',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.copy_rounded, size: 12, color: AppColors.outline),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceTrigger(SellerStockItem item) {
    final range = item.priceRange;
    final hasRange = range.minPrice != range.maxPrice;
    return InkWell(
      onTap: () => _openQuickPriceDialog(item),
      borderRadius: BorderRadius.circular(6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasRange
                      ? '${formatPrice(range.minPrice)} - ${formatPrice(range.maxPrice)}'
                      : formatPrice(item.price),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: AppColors.flame,
                  ),
                ),
                if (hasRange)
                  Text(
                    '${item.options.length} nhóm phân loại',
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.navyPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          const Tooltip(
            message: 'Bấm để thay đổi giá nhanh',
            child: Icon(
              Icons.edit_outlined,
              size: 14,
              color: AppColors.navyPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStockInfo(SellerStockItem item) {
    final stockFg = item.isOutOfStock
        ? AppColors.crimson
        : (item.isLowStock ? AppColors.amberWarn : AppColors.emerald);
    final stockBg = item.isOutOfStock
        ? AppColors.crimsonBg
        : (item.isLowStock ? AppColors.amberBg : AppColors.emeraldBg);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 5,
      runSpacing: 4,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: stockBg,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            '${item.stockAvailable}',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 12.5,
              color: stockFg,
            ),
          ),
        ),
        Text(
          '(Kho: ${item.stockOnHand} | Đặt: ${item.stockReserved})',
          style: const TextStyle(fontSize: 11, color: AppColors.outline),
        ),
      ],
    );
  }

  Widget _buildSoldBadge(int soldCount) => adminPillBadge(
        '$soldCount sp',
        fg: soldCount > 0 ? AppColors.emerald : AppColors.outline,
        bg: soldCount > 0 ? AppColors.emeraldBg : AppColors.surfaceLow,
        borderColor: soldCount > 0
            ? AppColors.emerald.withValues(alpha: 0.25)
            : AppColors.line,
        radius: 6,
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      );

  Widget _buildAvailabilityPill(SellerStockItem item) => InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => _toggleAvailability(item),
        child: adminPillBadge(
          item.isAvailable ? 'Đang bán' : 'Tạm ẩn',
          icon: item.isAvailable
              ? Icons.check_circle_outline_rounded
              : Icons.visibility_off_outlined,
          fg: item.isAvailable ? AppColors.emerald : AppColors.onSurfaceVariant,
          bg: item.isAvailable ? AppColors.emeraldBg : AppColors.surfaceLow,
          borderColor: item.isAvailable
              ? AppColors.emerald.withValues(alpha: 0.25)
              : AppColors.line,
          radius: 999,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        ),
      );

  List<Widget> _buildActionButtons({
    required SellerStockItem item,
    required int soldCount,
    required List<Category> allCategories,
  }) {
    return [
      for (final (tooltip, icon, color, onTap) in [
        (
          'Xem chi tiết sản phẩm',
          Icons.visibility_outlined,
          AppColors.navyPrimary,
          () => showDialog<void>(
                context: context,
                builder: (_) => SellerProductDetailDialog(
                  item: item,
                  soldCount: soldCount,
                ),
              ),
        ),
        (
          'Sửa đầy đủ thông tin, giá, ảnh, biến thể',
          Icons.edit_outlined,
          AppColors.tertiaryContainer,
          () => showDialog<void>(
                context: context,
                barrierDismissible: false,
                builder: (_) => SellerProductFormDialog(item: item),
              ),
        ),
        (
          'Điều chỉnh kho nhanh (+/-)',
          Icons.add_shopping_cart_rounded,
          AppColors.emerald,
          () => showSellerQuickStockDialog(context, ref, item),
        ),
        (
          'Chuyển sang danh mục khác',
          Icons.drive_file_move_outlined,
          AppColors.amberWarn,
          () => _openMoveCategoryDialog(
                productIds: [item.productId],
                allCategories: allCategories,
                singleProductName: item.productName,
              ),
        ),
        (
          'Xoá sản phẩm',
          Icons.delete_outline_rounded,
          AppColors.crimson,
          () => _confirmDeleteProduct(item),
        ),
      ])
        IconButton(
          tooltip: tooltip,
          visualDensity: VisualDensity.compact,
          icon: Icon(icon, size: 18, color: color),
          onPressed: onTap,
        ),
    ];
  }

  Widget _buildTable({
    required List<SellerStockItem> paged,
    required Map<String, int> salesMap,
    required List<Category> allCategories,
    required bool isAllPageSelected,
  }) {
    const headerLabels = [
      'Sản phẩm',
      'Mã SKU',
      'Đơn giá niêm yết',
      'Tồn kho khả dụng',
      'Đã bán',
      'Trạng thái',
      'Thao tác',
    ];
    return LayoutBuilder(
      builder: (_, constraints) {
        if (constraints.maxWidth < 760) {
          return _buildMobileProductList(
            paged: paged,
            salesMap: salesMap,
            allCategories: allCategories,
            isAllPageSelected: isAllPageSelected,
          );
        }
        const minTableW = 1100.0;
        final scrollable = constraints.maxWidth < minTableW;
        final table = SizedBox(
          width: scrollable ? minTableW : constraints.maxWidth,
          child: Table(
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            columnWidths: const {
              0: FixedColumnWidth(44),
              1: FlexColumnWidth(3.1),
              2: FlexColumnWidth(1.3),
              3: FlexColumnWidth(1.8),
              4: FlexColumnWidth(1.9),
              5: FixedColumnWidth(92),
              6: FixedColumnWidth(154),
              7: FixedColumnWidth(214),
            },
            border: const TableBorder(
              horizontalInside: BorderSide(color: AppColors.line, width: 1),
              verticalInside: BorderSide(color: AppColors.surfaceLow, width: 1),
            ),
            children: [
              TableRow(
                decoration: const BoxDecoration(color: AppColors.canvas),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                    child: Checkbox(
                      value: isAllPageSelected,
                      tristate: !isAllPageSelected &&
                          paged.any((p) => _selectedIds.contains(p.productId)),
                      activeColor: AppColors.navyPrimary,
                      onChanged: (checked) => _togglePageSelection(paged, checked),
                    ),
                  ),
                  for (var i = 0; i < headerLabels.length; i++)
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: i == 0 ? 12 : 10,
                        vertical: 12,
                      ),
                      child: Text(
                        headerLabels[i],
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
              ...paged.map((item) => _buildRow(
                    item: item,
                    soldCount: salesMap[item.productId] ?? 0,
                    allCategories: allCategories,
                  )),
            ],
          ),
        );
        return scrollable
            ? SingleChildScrollView(scrollDirection: Axis.horizontal, child: table)
            : table;
      },
    );
  }

  Widget _buildMobileProductList({
    required List<SellerStockItem> paged,
    required Map<String, int> salesMap,
    required List<Category> allCategories,
    required bool isAllPageSelected,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: const BoxDecoration(
            color: AppColors.surfaceLow,
            border: Border(bottom: BorderSide(color: AppColors.line)),
          ),
          child: Row(
            children: [
              Checkbox(
                value: isAllPageSelected,
                tristate: !isAllPageSelected &&
                    paged.any((p) => _selectedIds.contains(p.productId)),
                activeColor: AppColors.navyPrimary,
                onChanged: (checked) => _togglePageSelection(paged, checked),
              ),
              const Expanded(
                child: Text(
                  'Chọn tất cả trang này',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              if (_selectedIds.isNotEmpty)
                Text(
                  'Đã chọn ${_selectedIds.length}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: AppColors.navyPrimary,
                  ),
                ),
            ],
          ),
        ),
        for (int i = 0; i < paged.length; i++)
          _buildMobileProductCard(
            item: paged[i],
            soldCount: salesMap[paged[i].productId] ?? 0,
            allCategories: allCategories,
            isLast: i == paged.length - 1,
          ),
      ],
    );
  }

  Widget _buildMobileProductCard({
    required SellerStockItem item,
    required int soldCount,
    required List<Category> allCategories,
    required bool isLast,
  }) {
    final isSelected = _selectedIds.contains(item.productId);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isSelected ? AppColors.surfaceLow : Colors.transparent,
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                visualDensity: VisualDensity.compact,
                value: isSelected,
                activeColor: AppColors.navyPrimary,
                onChanged: (c) => _toggleItemSelection(item.productId, c),
              ),
              AdminCategoryThumb(
                rawImage: _productThumbUrl(item),
                fallbackIcon: fallbackCategoryIcon(widget.category.id),
                size: 44,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: InkWell(
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (_) => SellerProductDetailDialog(
                      item: item,
                      soldCount: soldCount,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.productName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _buildSkuPill(item),
                          _buildAvailabilityPill(item),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _buildPriceTrigger(item),
              _buildStockInfo(item),
              _buildSoldBadge(soldCount),
            ],
          ),
          const SizedBox(height: 6),
          const Divider(height: 1, color: AppColors.surfaceContainer),
          const SizedBox(height: 2),
          Wrap(
            spacing: 2,
            runSpacing: 2,
            alignment: WrapAlignment.end,
            children: _buildActionButtons(
              item: item,
              soldCount: soldCount,
              allCategories: allCategories,
            ),
          ),
        ],
      ),
    );
  }

  TableRow _buildRow({
    required SellerStockItem item,
    required int soldCount,
    required List<Category> allCategories,
  }) {
    final isSelected = _selectedIds.contains(item.productId);
    final prodImg = _productThumbUrl(item);

    return TableRow(
      decoration: BoxDecoration(
        color: isSelected ? AppColors.surfaceLow : Colors.transparent,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Checkbox(
            value: isSelected,
            activeColor: AppColors.navyPrimary,
            onChanged: (checked) => _toggleItemSelection(item.productId, checked),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: InkWell(
            onTap: () => showDialog<void>(
              context: context,
              builder: (_) => SellerProductDetailDialog(
                item: item,
                soldCount: soldCount,
              ),
            ),
            child: Row(
              children: [
                AdminCategoryThumb(
                  rawImage: prodImg,
                  fallbackIcon: fallbackCategoryIcon(widget.category.id),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.productName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'ID: ${item.productId}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.outline,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Align(
            alignment: Alignment.centerLeft,
            child: _buildSkuPill(item),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: _buildPriceTrigger(item),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: _buildStockInfo(item),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: _buildSoldBadge(soldCount),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: _buildAvailabilityPill(item),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: _buildActionButtons(
              item: item,
              soldCount: soldCount,
              allCategories: allCategories,
            ),
          ),
        ),
      ],
    );
  }
}
