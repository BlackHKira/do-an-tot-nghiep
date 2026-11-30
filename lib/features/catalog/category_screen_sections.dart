part of 'category_screen.dart';

class _CategoryBreadcrumb extends StatelessWidget {
  const _CategoryBreadcrumb({
    required this.currentCategoryName,
    required this.query,
    required this.showEnginePill,
  });

  final String currentCategoryName;
  final String? query;
  final bool showEnginePill;

  @override
  Widget build(BuildContext context) {
    final hasQuery = query != null && query!.trim().isNotEmpty;
    return Row(
      children: [
        Expanded(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            runSpacing: 4,
            children: [
              InkWell(
                onTap: () => context.go('/'),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.home_outlined, size: 15, color: AppColors.ink3),
                    SizedBox(width: 4),
                    Text(
                      'Trang chủ',
                      style: TextStyle(fontSize: 13, color: AppColors.ink3),
                    ),
                  ],
                ),
              ),
              const Text('›', style: TextStyle(color: AppColors.ink4, fontSize: 13)),
              InkWell(
                onTap: () => context.go('/category'),
                child: const Text(
                  'Danh mục',
                  style: TextStyle(fontSize: 13, color: AppColors.ink3),
                ),
              ),
              const Text('›', style: TextStyle(color: AppColors.ink4, fontSize: 13)),
              Text(
                currentCategoryName,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: hasQuery ? FontWeight.w500 : FontWeight.w700,
                  color: hasQuery ? AppColors.ink3 : AppColors.onSurface,
                ),
              ),
              if (hasQuery) ...[
                const Text('›', style: TextStyle(color: AppColors.ink4, fontSize: 13)),
                Text(
                  'Kết quả “${query!.trim()}”',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (showEnginePill) ...[
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.surfaceLow,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppColors.surfaceHigh),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.circle, size: 7, color: AppColors.flameBright),
                SizedBox(width: 6),
                Text(
                  'UC-06 Catalog Engine · Đồng bộ tồn kho realtime',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navyPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _CategoryHeroCard extends StatelessWidget {
  const _CategoryHeroCard({
    required this.title,
    required this.query,
    required this.cat,
    required this.filteredCount,
    required this.searchController,
    required this.searchFocusNode,
    required this.onSearchChanged,
    required this.onSubmitSearch,
    required this.onQuickSuggestion,
    required this.onlyInStock,
    required this.onlyLowStock,
    required this.includeOutOfStock,
    required this.priceRange,
    required this.sort,
    required this.isGridView,
    required this.hasAnyActiveFilter,
    required this.onClearQuery,
    required this.onClearCat,
    required this.onClearStockFilter,
    required this.onClearPriceFilter,
    required this.onResetAll,
    required this.onSortChanged,
    required this.onViewChanged,
  });

  final String title;
  final String? query;
  final String? cat;
  final int? filteredCount;
  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onSubmitSearch;
  final ValueChanged<String> onQuickSuggestion;
  final bool onlyInStock;
  final bool onlyLowStock;
  final bool includeOutOfStock;
  final _PriceRange priceRange;
  final _CategorySort sort;
  final bool isGridView;
  final bool hasAnyActiveFilter;
  final VoidCallback onClearQuery;
  final VoidCallback onClearCat;
  final VoidCallback onClearStockFilter;
  final VoidCallback onClearPriceFilter;
  final VoidCallback onResetAll;
  final ValueChanged<_CategorySort> onSortChanged;
  final ValueChanged<bool> onViewChanged;

  static const _suggestions = <String>[
    'MacBook',
    'iPhone',
    'SSD',
    'RAM DDR5',
    'Màn hình',
  ];

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isCompact = width < 700;
    final hasQuery = query != null && query!.trim().isNotEmpty;
    final hasCat = cat != null && cat!.trim().isNotEmpty;
    final hasStockFilter = onlyInStock || onlyLowStock || !includeOutOfStock;

    final skuCountBox = Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.surfaceHigh),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: AppColors.line),
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              size: 18,
              color: AppColors.navyPrimary,
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                filteredCount == null ? 'Sẵn sàng lọc' : '$filteredCount sản phẩm',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navyPrimary,
                ),
              ),
              const Text(
                'Phù hợp tiêu chí lọc',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return CustomerCard(
      radius: 16,
      padding: EdgeInsets.all(isCompact ? 12 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isCompact) ...[
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: const [
                CustomerBadge(
                  label: 'TECH AUTHORISED RESELLER',
                  bgColor: AppColors.surfaceContainer,
                  fgColor: AppColors.navyPrimary,
                ),
                CustomerBadge(
                  label: 'Tồn kho thời gian thực',
                  bgColor: AppColors.flameSoft,
                  fgColor: AppColors.flame,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.onSurface,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Hệ thống lọc đa chiều theo danh mục, khoảng giá và tồn kho realtime.',
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            Align(alignment: Alignment.centerLeft, child: skuCountBox),
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          CustomerBadge(
                            label: 'TECH AUTHORISED RESELLER',
                            bgColor: AppColors.surfaceContainer,
                            fgColor: AppColors.navyPrimary,
                          ),
                          CustomerBadge(
                            label: 'Tồn kho thời gian thực',
                            bgColor: AppColors.flameSoft,
                            fgColor: AppColors.flame,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: AppColors.onSurface,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Hệ thống lọc đa chiều theo danh mục, khoảng giá và lượng tồn kho thực thời gian thực.',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                skuCountBox,
              ],
            ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: isCompact ? double.infinity : 540,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: searchController,
                        focusNode: searchFocusNode,
                        textInputAction: TextInputAction.search,
                        onChanged: onSearchChanged,
                        onSubmitted: onSubmitSearch,
                        decoration: InputDecoration(
                          hintText: 'Tìm theo tên, thương hiệu hoặc SKU...',
                          hintStyle: const TextStyle(
                            fontSize: 13.5,
                            color: AppColors.outline,
                          ),
                          filled: true,
                          fillColor: AppColors.surfaceLow,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            size: 20,
                            color: AppColors.navyPrimary,
                          ),
                          suffixIcon: searchController.text.isNotEmpty
                              ? IconButton(
                                  tooltip: 'Xóa từ khóa',
                                  onPressed: onClearQuery,
                                  icon: const Icon(Icons.close_rounded, size: 18),
                                )
                              : null,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(11),
                            borderSide: const BorderSide(
                              color: AppColors.surfaceHigh,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(11),
                            borderSide: const BorderSide(
                              color: AppColors.surfaceHigh,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () => onSubmitSearch(searchController.text),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.navyPrimary,
                        minimumSize: const Size(0, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                      child: const Text(
                        'Tìm kiếm',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.local_fire_department_rounded,
                        size: 16,
                        color: AppColors.flame,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Gợi ý:',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  for (final term in _suggestions)
                    InkWell(
                      onTap: () => onQuickSuggestion(term),
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: query?.toLowerCase() == term.toLowerCase()
                              ? AppColors.navyPrimary
                              : AppColors.surfaceLow,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: query?.toLowerCase() == term.toLowerCase()
                                ? AppColors.navyPrimary
                                : AppColors.line,
                          ),
                        ),
                        child: Text(
                          term,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: query?.toLowerCase() == term.toLowerCase()
                                ? Colors.white
                                : AppColors.onSurface,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.line),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    'Lọc nhanh:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  if (hasQuery)
                    _RemovableFilterTag(
                      label: 'Từ khóa: "${query!.trim()}"',
                      onRemove: onClearQuery,
                    ),
                  if (hasCat)
                    _RemovableFilterTag(
                      label: 'Danh mục: $title',
                      onRemove: onClearCat,
                    ),
                  if (hasStockFilter)
                    _RemovableFilterTag(
                      label: onlyLowStock
                          ? 'Kho: Sắp hết'
                          : (onlyInStock ? 'Kho: Còn hàng' : 'Ẩn hết hàng'),
                      onRemove: onClearStockFilter,
                    ),
                  if (priceRange != _PriceRange.all)
                    _RemovableFilterTag(
                      label: 'Giá: ${priceRange.label}',
                      onRemove: onClearPriceFilter,
                    ),
                  if (!hasAnyActiveFilter)
                    const Text(
                      'Chưa áp dụng bộ lọc phụ',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.outline,
                      ),
                    )
                  else
                    TextButton(
                      onPressed: onResetAll,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.flame,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(0, 28),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text(
                        'Xóa tất cả',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    'Sắp xếp:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  Container(
                    height: 34,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<_CategorySort>(
                        value: sort,
                        isDense: true,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurface,
                        ),
                        onChanged: (val) {
                          if (val != null) onSortChanged(val);
                        },
                        items: [
                          for (final opt in _CategorySort.values)
                            DropdownMenuItem(
                              value: opt,
                              child: Text(opt.label),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    height: 34,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLow,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _ViewToggleBtn(
                          icon: Icons.grid_view_rounded,
                          tooltip: 'Dạng lưới',
                          active: isGridView,
                          onTap: () => onViewChanged(true),
                        ),
                        _ViewToggleBtn(
                          icon: Icons.view_list_rounded,
                          tooltip: 'Dạng danh sách',
                          active: !isGridView,
                          onTap: () => onViewChanged(false),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

