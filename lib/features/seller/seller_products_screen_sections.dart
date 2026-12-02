part of 'seller_products_screen.dart';

extension _SellerProductsScreenSections on _SellerProductsScreenState {
  String _formatPriceRange(SellerStockItem item, {bool multiline = false}) {
    final range = item.priceRange;
    if (range.minPrice == range.maxPrice) {
      return '${_moneyFmt.format(range.minPrice)}đ';
    }
    final sep = multiline ? '\n– ' : ' – ';
    return '${_moneyFmt.format(range.minPrice)}đ$sep${_moneyFmt.format(range.maxPrice)}đ';
  }

  Color _stockStateColor(SellerStockItem item) => item.isOutOfStock
      ? AppColors.crimson
      : (item.isLowStock ? AppColors.amberWarn : AppColors.emerald);

  Widget _buildSkuTap(SellerStockItem item, {bool showPrefix = false}) {
    final displaySku = item.sku.isNotEmpty ? item.sku : '—';
    return InkWell(
      onTap: item.sku.isEmpty
          ? null
          : () {
              Clipboard.setData(ClipboardData(text: item.sku));
              AppFeedback.showSnackBar(context, 'Đã sao chép SKU ${item.sku}');
            },
      borderRadius: BorderRadius.circular(4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              showPrefix ? 'SKU: $displaySku' : displaySku,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5, color: Color(0xFF334155)),
            ),
          ),
          if (showPrefix && item.sku.isNotEmpty) ...[
            const SizedBox(width: 4),
            const Icon(Icons.copy_rounded, size: 12, color: Color(0xFF94A3B8)),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusPill(SellerStockItem item) {
    return Tooltip(
      message: item.isAvailable
          ? 'Đang mở bán — Bấm để Tạm ẩn (Ngừng kinh doanh)'
          : 'Đang tạm ẩn — Bấm để Mở bán lại',
      child: InkWell(
        onTap: () => _toggleAvailability(item),
        borderRadius: BorderRadius.circular(6),
        child: SellerStatusPill(
          label: item.isAvailable ? 'Đang bán' : 'Tạm ẩn',
          bgColor: item.isAvailable
              ? AppColors.emeraldBg
              : AppColors.surfaceLow,
          fgColor: item.isAvailable
              ? AppColors.emerald
              : AppColors.onSurfaceVariant,
        ),
      ),
    );
  }

  Widget _buildProductActions(
    SellerStockItem item,
    int soldCount, {
    MainAxisAlignment alignment = MainAxisAlignment.center,
    bool isMobile = false,
  }) {
    final btnSize = isMobile ? 40.0 : 30.0;
    final btnPadding = EdgeInsets.all(isMobile ? 8 : 4);
    final iconSize = isMobile ? 20.0 : 18.0;
    final constraints = BoxConstraints(minWidth: btnSize, minHeight: btnSize);

    return Row(
      mainAxisAlignment: alignment,
      mainAxisSize: alignment == MainAxisAlignment.center
          ? MainAxisSize.max
          : MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Xem chi tiết sản phẩm',
          constraints: constraints,
          padding: btnPadding,
          icon: Icon(Icons.visibility_outlined, size: iconSize, color: AppColors.navyPrimary),
          onPressed: () => showDialog<void>(
            context: context,
            builder: (_) => SellerProductDetailDialog(
              item: item,
              soldCount: soldCount,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Sửa thông tin sản phẩm',
          constraints: constraints,
          padding: btnPadding,
          icon: Icon(Icons.edit_outlined, size: iconSize, color: AppColors.brand600),
          onPressed: () => showDialog<void>(
            context: context,
            barrierDismissible: false,
            builder: (_) => SellerProductFormDialog(item: item),
          ),
        ),
        IconButton(
          tooltip: 'Nhập/Điều chỉnh kho nhanh',
          constraints: constraints,
          padding: btnPadding,
          icon: Icon(Icons.add_shopping_cart, size: iconSize, color: AppColors.emerald),
          onPressed: () => showSellerQuickStockDialog(context, ref, item),
        ),
        IconButton(
          tooltip: 'Xoá vĩnh viễn sản phẩm',
          constraints: constraints,
          padding: btnPadding,
          icon: Icon(Icons.delete_outline_rounded, size: iconSize, color: AppColors.crimson),
          onPressed: () => _deleteSingle(item),
        ),
      ],
    );
  }

  Widget _buildPaginationContainer(
    ({List<SellerStockItem> items, int currentPage, int totalPages, int startIndex, int endIndex}) slice,
    int totalItems,
  ) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAFC),
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: AppPaginationBar(
        currentPage: slice.currentPage,
        totalPages: slice.totalPages,
        totalItems: totalItems,
        startIndex: slice.startIndex,
        endIndex: slice.endIndex,
        itemLabel: 'sản phẩm',
        showPageNumbers: true,
        onPageChanged: (p) => _updateState(() => _currentPage = p),
      ),
    );
  }

  Widget _buildMobileProductList({
    required ({List<SellerStockItem> items, int currentPage, int totalPages, int startIndex, int endIndex}) slice,
    required int totalItems,
    required Set<String> pageIds,
    required bool allPageSelected,
    required Map<String, String> catNames,
    required Map<String, int> salesMap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Checkbox(
                value: allPageSelected,
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                onChanged: (checked) =>
                    _togglePageSelection(pageIds, checked == true),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: InkWell(
                  onTap: () => _togglePageSelection(pageIds, !allPageSelected),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Text(
                      'Chọn tất cả trang này',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                ),
              ),
              if (_selectedIds.isNotEmpty)
                Text(
                  '${_selectedIds.length} đã chọn',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.brand600,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        for (final item in slice.items) ...[
          _buildMobileProductCard(
            item,
            catNames[item.categoryId] ?? item.categoryId,
            salesMap[item.productId] ?? 0,
          ),
          const SizedBox(height: 10),
        ],
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          clipBehavior: Clip.antiAlias,
          child: _buildPaginationContainer(slice, totalItems),
        ),
      ],
    );
  }

  Widget _buildMobileProductCard(
    SellerStockItem item,
    String catName,
    int soldCount,
  ) {
    final isSelected = _selectedIds.contains(item.productId);
    final stockColor = _stockStateColor(item);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isSelected ? AppColors.navyPrimary : AppColors.line,
          width: isSelected ? 1.5 : 1,
        ),
        boxShadow: AppTokens.cardShadows,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                value: isSelected,
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                onChanged: (checked) =>
                    _toggleItemSelection(item.productId, checked == true),
              ),
              const SizedBox(width: 4),
              AppProductImage(
                image: item.imageData,
                width: 52,
                height: 52,
                borderRadius: BorderRadius.circular(10),
                borderColor: AppColors.line,
                backgroundColor: AppColors.surfaceLow,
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
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (catName.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              catName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFF475569),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        _buildSkuTap(item, showPrefix: true),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  _formatPriceRange(item),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: AppColors.flame,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _buildStatusPill(item),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceLow,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Wrap(
              spacing: 14,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Tồn kho: ',
                      style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                    Text(
                      '${item.stockAvailable}',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: stockColor,
                      ),
                    ),
                    if (item.stockReserved > 0)
                      Text(
                        ' (Giữ chỗ: ${item.stockReserved})',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFD97706),
                        ),
                      ),
                  ],
                ),
                Text(
                  'Đã bán: $soldCount',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF475569),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 16, color: Color(0xFFF1F5F9)),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                const Text(
                  'Thao tác:',
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
                _buildProductActions(
                  item,
                  soldCount,
                  alignment: MainAxisAlignment.end,
                  isMobile: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  TableRow _buildProductRow(
    SellerStockItem item,
    String catName,
    int soldCount,
  ) {
    return TableRow(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
      ),
      children: [
        Checkbox(
          value: _selectedIds.contains(item.productId),
          onChanged: (checked) =>
              _toggleItemSelection(item.productId, checked == true),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Row(
            children: [
              AppProductImage(
                image: item.imageData,
                width: 44,
                height: 44,
                borderRadius: BorderRadius.circular(8),
                borderColor: const Color(0xFFE2E8F0),
                backgroundColor: const Color(0xFFF1F5F9),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  item.productName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: _buildSkuTap(item),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Text(
            catName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Text(
            _formatPriceRange(item, multiline: true),
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13,
              color: AppColors.flame,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${item.stockAvailable}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: _stockStateColor(item),
                ),
              ),
              if (item.stockReserved > 0)
                Text(
                  'Giữ chỗ: ${item.stockReserved}',
                  style: const TextStyle(fontSize: 11, color: Color(0xFFD97706)),
                ),
            ],
          ),
        ),
        Center(
          child: Text(
            '$soldCount',
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: _buildStatusPill(item),
        ),
        _buildProductActions(item, soldCount),
      ],
    );
  }
}
