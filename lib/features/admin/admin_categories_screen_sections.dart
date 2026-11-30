part of 'admin_categories_screen.dart';

class _CategoryStats {
  const _CategoryStats({
    this.totalProducts = 0,
    this.availableProducts = 0,
    this.outOfStockProducts = 0,
    this.totalStockUnits = 0,
    this.stockValue = 0,
    this.representativeImage,
    this.products = const [],
  });

  final int totalProducts;
  final int availableProducts;
  final int outOfStockProducts;
  final int totalStockUnits;
  final num stockValue;
  final String? representativeImage;
  final List<SellerStockItem> products;
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.category,
    required this.stats,
    required this.isCompact,
    required this.isLast,
    required this.onViewProducts,
    required this.onToggleActive,
    required this.onEdit,
    required this.onMigrateOrDelete,
  });

  final Category category;
  final _CategoryStats stats;
  final bool isCompact;
  final bool isLast;
  final VoidCallback onViewProducts;
  final VoidCallback onToggleActive;
  final VoidCallback onEdit;
  final VoidCallback onMigrateOrDelete;

  String? _resolveThumb() {
    if (category.imageData?.trim().isNotEmpty ?? false) {
      return category.imageData!.trim();
    }
    if (isCategoryImageSource(category.icon)) {
      return category.icon!.trim();
    }
    if (stats.representativeImage?.trim().isNotEmpty ?? false) {
      return stats.representativeImage!.trim();
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final activeBadge = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Switch(
          value: category.isActive,
          activeThumbColor: Colors.white,
          activeTrackColor: AppColors.navyPrimary,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          onChanged: (_) => onToggleActive(),
        ),
        const SizedBox(width: 4),
        adminPillBadge(
          category.isActive ? 'Hiển thị' : 'Đang ẩn',
          fg: category.isActive ? AppColors.emerald : AppColors.amberWarn,
          bg: category.isActive ? AppColors.emeraldBg : AppColors.amberBg,
          borderColor: Colors.transparent,
          fontSize: 11,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        ),
      ],
    );

    final thumb = AdminCategoryThumb(
      rawImage: _resolveThumb(),
      emojiIcon: category.icon,
      fallbackIcon: fallbackCategoryIcon(category.id),
      size: 42,
    );

    return Container(
      padding: isCompact
          ? const EdgeInsets.all(14)
          : const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: category.isActive
            ? Colors.transparent
            : AppColors.amberBg.withValues(alpha: 0.45),
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: AppColors.surfaceContainer)),
      ),
      child: isCompact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    thumb,
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            category.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5,
                              color: AppColors.onSurface,
                            ),
                          ),
                          Text(
                            'Thứ tự: #${category.sortOrder} • ${stats.totalProducts} SP • Tồn: ${stats.totalStockUnits} (${formatPrice(stats.stockValue)})',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Switch(
                      value: category.isActive,
                      activeThumbColor: Colors.white,
                      activeTrackColor: AppColors.navyPrimary,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      onChanged: (_) => onToggleActive(),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    OutlinedButton.icon(
                      onPressed: onViewProducts,
                      icon: const Icon(Icons.list_alt_rounded, size: 15),
                      label: Text(
                        'Xem ${stats.totalProducts} SP',
                        style: const TextStyle(fontSize: 12),
                      ),
                      style: adminOutlinedButtonStyle(
                        foregroundColor: AppColors.navyPrimary,
                        backgroundColor: AppColors.surfaceLow,
                        borderColor: AppColors.primaryFixed,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined, size: 15),
                      label: const Text('Sửa', style: TextStyle(fontSize: 12)),
                      style: adminOutlinedButtonStyle(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: onMigrateOrDelete,
                      icon: Icon(
                        stats.totalProducts > 0
                            ? Icons.drive_file_move_outlined
                            : Icons.delete_outline,
                        size: 15,
                        color: AppColors.crimson,
                      ),
                      label: Text(
                        stats.totalProducts > 0 ? 'Chuyển & Xoá' : 'Xoá',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.crimson,
                        ),
                      ),
                      style: adminOutlinedButtonStyle(
                        foregroundColor: AppColors.crimson,
                        borderColor: AppColors.crimsonBg,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            )
          : Row(
              children: [
                SizedBox(
                  width: 68,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLow,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '#${category.sortOrder}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                          color: AppColors.navyPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Row(
                    children: [
                      thumb,
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              category.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: AppColors.onSurface,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              'ID: ${category.id}${category.slug != null && category.slug!.isNotEmpty ? ' • /${category.slug}' : ''}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.outline,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: InkWell(
                    onTap: onViewProducts,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${stats.totalProducts} sản phẩm',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: AppColors.navyPrimary,
                            ),
                          ),
                          Text(
                            '${stats.availableProducts} đang bán${stats.outOfStockProducts > 0 ? ' • ${stats.outOfStockProducts} hết hàng' : ''}',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: stats.outOfStockProducts > 0
                                  ? AppColors.crimson
                                  : AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${stats.totalStockUnits} chiếc',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: AppColors.onSurface,
                        ),
                      ),
                      Text(
                        formatPrice(stats.stockValue),
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.flame,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: activeBadge,
                  ),
                ),
                SizedBox(
                  width: 190,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Tooltip(
                        message: 'Xem danh sách sản phẩm thuộc danh mục',
                        child: IconButton(
                          visualDensity: VisualDensity.compact,
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.surfaceLow,
                          ),
                          onPressed: onViewProducts,
                          icon: const Icon(
                            Icons.list_alt_rounded,
                            size: 18,
                            color: AppColors.navyPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Tooltip(
                        message: 'Chỉnh sửa danh mục',
                        child: IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: onEdit,
                          icon: const Icon(
                            Icons.edit_outlined,
                            size: 18,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ),
                      Tooltip(
                        message: stats.totalProducts > 0
                            ? 'Chuyển sản phẩm & Xoá danh mục'
                            : 'Xoá danh mục trống',
                        child: IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: onMigrateOrDelete,
                          icon: Icon(
                            stats.totalProducts > 0
                                ? Icons.drive_file_move_outlined
                                : Icons.delete_outline_rounded,
                            size: 18,
                            color: AppColors.crimson,
                          ),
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
