// lib/core/widgets/app_ui_components.dart
// Bộ UI components dùng chung cho Admin, Seller và Buyer:
// - AppMetricCard: thẻ KPI / chỉ số thống kê
// - AppFilterChip: chip lọc trạng thái (có tuỳ chọn badge đếm số)
// - AppTabButton: nút tab phân đoạn trong thanh tab
// - AppPaginationBar (+ slice): thanh phân trang responsive
// - AppSearchFilterHeader: thanh tìm kiếm + bộ lọc chuẩn
// - AppLoadingState / AppErrorState / AppEmptyState: trạng thái tải/lỗi/trống
// - AppFeedback: helper showSnackBar & confirmDialog

import 'package:flutter/material.dart';

import '../theme.dart';

/// Thẻ hiển thị chỉ số KPI / thống kê dùng chung cho Dashboard, Admin & Seller.
class AppMetricCard extends StatelessWidget {
  const AppMetricCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.width,
    this.subtitle,
    this.subtitleColor,
    this.tooltip,
    this.iconBgColor,
    this.valueColor,
    this.onTap,
    this.valueFirst = false,
    this.iconOnRight = false,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final double? width;
  final String? subtitle;
  final Color? subtitleColor;
  final String? tooltip;
  final Color? iconBgColor;
  final Color? valueColor;
  final VoidCallback? onTap;
  final bool valueFirst;
  final bool iconOnRight;

  @override
  Widget build(BuildContext context) {
    final bg = iconBgColor ?? color.withValues(alpha: 0.12);
    final resolvedValueColor = valueColor ?? color;

    Widget buildTitleRow() => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: iconOnRight ? 13 : 11.5,
                  fontWeight: iconOnRight ? FontWeight.w600 : FontWeight.w700,
                  color: AppColors.onSurfaceVariant,
                  letterSpacing: iconOnRight ? 0 : 0.3,
                ),
              ),
            ),
            if (tooltip != null && tooltip!.isNotEmpty) ...[
              const SizedBox(width: 4),
              Tooltip(
                message: tooltip!,
                triggerMode: TooltipTriggerMode.tap,
                preferBelow: false,
                padding: const EdgeInsets.all(10),
                margin: const EdgeInsets.symmetric(horizontal: 20),
                child: const Icon(
                  Icons.help_outline_rounded,
                  size: 15,
                  color: AppColors.outline,
                ),
              ),
            ],
          ],
        );

    Widget buildValueText() => FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: TextStyle(
              fontSize: iconOnRight ? 22 : 20,
              fontWeight: FontWeight.w800,
              color: resolvedValueColor,
              letterSpacing: -0.5,
            ),
          ),
        );

    final iconBox = Container(
      padding: EdgeInsets.all(iconOnRight ? 8 : 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: color, size: iconOnRight ? 20 : 22),
    );

    final Widget body = iconOnRight
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: buildTitleRow()),
                  iconBox,
                ],
              ),
              const SizedBox(height: 10),
              buildValueText(),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: subtitleColor ?? AppColors.ink3,
                  ),
                ),
              ],
            ],
          )
        : Row(
            crossAxisAlignment: tooltip != null
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            children: [
              iconBox,
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: valueFirst
                      ? [
                          buildValueText(),
                          buildTitleRow(),
                        ]
                      : [
                          buildTitleRow(),
                          const SizedBox(height: 3),
                          buildValueText(),
                          if (subtitle != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: subtitleColor ?? AppColors.ink3,
                              ),
                            ),
                          ],
                        ],
                ),
              ),
            ],
          );

    Widget buildCard(double? resolvedWidth) {
      final card = Container(
        width: resolvedWidth,
        padding: EdgeInsets.all(iconOnRight ? 18 : 15),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(iconOnRight ? 14 : 12),
          border: Border.all(color: AppColors.line),
          boxShadow: AppTokens.cardShadows,
        ),
        child: body,
      );

      if (onTap == null) return card;
      return Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(iconOnRight ? 14 : 12),
          onTap: onTap,
          child: card,
        ),
      );
    }

    if (width == null) return buildCard(null);
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width!),
      child: buildCard(double.infinity),
    );
  }
}

/// Chip lọc trạng thái (có tuỳ chọn màu nhấn và badge đếm số lượng).
class AppFilterChip extends StatelessWidget {
  const AppFilterChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.count,
    this.selectedColor,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final int? count;
  final Color? selectedColor;

  @override
  Widget build(BuildContext context) {
    final hasAccent = selectedColor != null;
    final bgColor = isSelected
        ? (hasAccent
            ? selectedColor!.withValues(alpha: 0.12)
            : AppColors.navyPrimary)
        : AppColors.surfaceLow;
    final fgColor = isSelected
        ? (hasAccent ? selectedColor! : Colors.white)
        : AppColors.onSurfaceVariant;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: hasAccent
                ? (isSelected ? selectedColor! : AppColors.line)
                : (isSelected ? AppColors.navyPrimary : AppColors.line),
            width: hasAccent && isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                color: fgColor,
              ),
            ),
            if (count != null) ...[
              const SizedBox(width: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isSelected
                      ? (selectedColor ?? Colors.white24)
                      : AppColors.outline,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$count',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Nút tab phân đoạn trong thanh chuyển tab (Break-Glass, Content, Settings...).
class AppTabButton extends StatelessWidget {
  const AppTabButton({
    super.key,
    required this.title,
    required this.icon,
    required this.isSelected,
    required this.onTap,
    this.activeIconColor,
    this.expanded = true,
  });

  final String title;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;
  final Color? activeIconColor;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final child = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          border: isSelected ? Border.all(color: AppColors.line) : null,
          boxShadow: isSelected ? AppTokens.cardShadows : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected
                  ? (activeIconColor ?? AppColors.navyPrimary)
                  : AppColors.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  color: isSelected
                      ? AppColors.onSurface
                      : AppColors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return expanded ? Expanded(child: child) : child;
  }
}

/// Thanh phân trang chuẩn kèm helper [slice] để cắt danh sách theo trang.
class AppPaginationBar extends StatelessWidget {
  const AppPaginationBar({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.totalItems,
    required this.startIndex,
    required this.endIndex,
    required this.onPageChanged,
    this.itemLabel = 'bản ghi',
    this.pageSize = 20,
    this.showPageNumbers = false,
    this.showEdgeButtons = true,
  });

  final int currentPage;
  final int totalPages;
  final int totalItems;
  final int startIndex;
  final int endIndex;
  final ValueChanged<int> onPageChanged;
  final String itemLabel;
  final int pageSize;
  final bool showPageNumbers;
  final bool showEdgeButtons;

  /// Cắt danh sách [source] theo trang hiện tại, tự clamp biên an toàn.
  static ({
    List<T> items,
    int currentPage,
    int totalPages,
    int startIndex,
    int endIndex,
  }) slice<T>(List<T> source, {required int page, int pageSize = 20}) {
    final total = source.length;
    final totalPages = total == 0 ? 1 : ((total - 1) ~/ pageSize) + 1;
    final safePage = page.clamp(1, totalPages);
    final start = (safePage - 1) * pageSize;
    final end = (start + pageSize) > total ? total : (start + pageSize);
    return (
      items: total == 0 ? <T>[] : source.sublist(start, end),
      currentPage: safePage,
      totalPages: totalPages,
      startIndex: start,
      endIndex: end,
    );
  }

  @override
  Widget build(BuildContext context) {
    final infoText = Text(
      'Hiển thị ${totalItems == 0 ? 0 : startIndex + 1}–$endIndex trên $totalItems $itemLabel ($pageSize/trang)',
      style: const TextStyle(
        fontSize: 12.5,
        color: AppColors.ink3,
        fontWeight: FontWeight.w500,
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 520;
        final iconConstraints = isCompact
            ? const BoxConstraints(minWidth: 32, minHeight: 32)
            : null;
        final iconPadding = isCompact ? EdgeInsets.zero : null;

        final controls = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showEdgeButtons)
              IconButton(
                tooltip: 'Trang đầu',
                icon: const Icon(Icons.first_page_rounded, size: 20),
                visualDensity: VisualDensity.compact,
                constraints: iconConstraints,
                padding: iconPadding,
                onPressed: currentPage > 1 ? () => onPageChanged(1) : null,
              ),
            IconButton(
              tooltip: 'Trang trước',
              icon: const Icon(Icons.chevron_left_rounded, size: 20),
              visualDensity: VisualDensity.compact,
              constraints: iconConstraints,
              padding: iconPadding,
              onPressed:
                  currentPage > 1 ? () => onPageChanged(currentPage - 1) : null,
            ),
            if (showPageNumbers) ...[
              const SizedBox(width: 2),
              ..._buildPageNumberButtons(
                maxNeighbors: isCompact ? 1 : 2,
                compact: isCompact,
              ),
              const SizedBox(width: 2),
            ] else
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.line2),
                ),
                child: Text(
                  'Trang $currentPage / $totalPages',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                    color: AppColors.ink1,
                  ),
                ),
              ),
            IconButton(
              tooltip: 'Trang sau',
              icon: const Icon(Icons.chevron_right_rounded, size: 20),
              visualDensity: VisualDensity.compact,
              constraints: iconConstraints,
              padding: iconPadding,
              onPressed: currentPage < totalPages
                  ? () => onPageChanged(currentPage + 1)
                  : null,
            ),
            if (showEdgeButtons)
              IconButton(
                tooltip: 'Trang cuối ($totalPages)',
                icon: const Icon(Icons.last_page_rounded, size: 20),
                visualDensity: VisualDensity.compact,
                constraints: iconConstraints,
                padding: iconPadding,
                onPressed: currentPage < totalPages
                    ? () => onPageChanged(totalPages)
                    : null,
              ),
          ],
        );

        return Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: isCompact ? 12 : 16,
            vertical: 10,
          ),
          decoration: const BoxDecoration(
            color: AppColors.surfaceLow,
            border: Border(top: BorderSide(color: AppColors.line)),
          ),
          child: Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              infoText,
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: controls,
              ),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _buildPageNumberButtons({
    int maxNeighbors = 2,
    bool compact = false,
  }) {
    final pages = <int>{1, totalPages};
    for (int i = currentPage - maxNeighbors;
        i <= currentPage + maxNeighbors;
        i++) {
      if (i >= 1 && i <= totalPages) pages.add(i);
    }
    final sorted = pages.toList()..sort();
    final widgets = <Widget>[];
    int last = 0;

    for (final p in sorted) {
      if (last != 0 && p > last + 1) {
        widgets.add(
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 2),
            child: Text(
              '...',
              style: TextStyle(color: AppColors.ink4, fontSize: 12),
            ),
          ),
        );
      }
      final selected = p == currentPage;
      widgets.add(
        InkWell(
          onTap: () => onPageChanged(p),
          borderRadius: BorderRadius.circular(6),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 2),
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 8 : 9,
              vertical: 5,
            ),
            decoration: BoxDecoration(
              color: selected ? AppColors.navyPrimary : Colors.white,
              borderRadius: BorderRadius.circular(7),
              border: Border.all(
                color: selected ? AppColors.navyPrimary : AppColors.line,
              ),
            ),
            child: Text(
              '$p',
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                color: selected ? Colors.white : AppColors.onSurfaceVariant,
              ),
            ),
          ),
        ),
      );
      last = p;
    }
    return widgets;
  }
}

/// Khung tìm kiếm + hàng chip/bộ lọc dùng chung trên các màn danh sách quản trị.
class AppSearchFilterHeader extends StatelessWidget {
  const AppSearchFilterHeader({
    super.key,
    this.controller,
    required this.hintText,
    this.onSearchChanged,
    this.onSearchSubmitted,
    this.trailing,
    this.filters = const [],
    this.padding = const EdgeInsets.all(14),
  });

  final TextEditingController? controller;
  final String hintText;
  final ValueChanged<String>? onSearchChanged;
  final ValueChanged<String>? onSearchSubmitted;
  final Widget? trailing;
  final List<Widget> filters;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final searchField = TextField(
      controller: controller,
      onChanged: onSearchChanged,
      onSubmitted: onSearchSubmitted,
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle:
            const TextStyle(fontSize: 13.5, color: AppColors.outline),
        prefixIcon: const Icon(
          Icons.search_rounded,
          size: 20,
          color: AppColors.onSurfaceVariant,
        ),
        isDense: true,
        filled: true,
        fillColor: AppColors.surfaceLow,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide:
              const BorderSide(color: AppColors.navyPrimary, width: 1.5),
        ),
      ),
    );

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
        boxShadow: AppTokens.cardShadows,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (trailing != null)
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth < 560) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      searchField,
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerRight,
                        child: trailing!,
                      ),
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: searchField),
                    const SizedBox(width: 12),
                    trailing!,
                  ],
                );
              },
            )
          else
            searchField,
          if (filters.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: filters,
            ),
          ],
        ],
      ),
    );
  }
}

/// Trạng thái đang tải chuẩn.
class AppLoadingState extends StatelessWidget {
  const AppLoadingState({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(color: AppColors.navyPrimary),
          if (message != null && message!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              message!,
              style: const TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 13,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Trạng thái lỗi chuẩn (có tuỳ chọn nút thử lại).
class AppErrorState extends StatelessWidget {
  const AppErrorState({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(
                color: AppColors.crimsonBg,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                size: 32,
                color: AppColors.crimson,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.crimson, fontSize: 13.5),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Thử lại'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Trạng thái danh sách trống chuẩn.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: AppColors.surfaceLow,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 40, color: AppColors.navyPrimary),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
            if (subtitle != null && subtitle!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: 14),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Tiện ích hiển thị SnackBar & hộp thoại xác nhận dùng chung.
abstract final class AppFeedback {
  static void showSnackBar(
    BuildContext context,
    String message, {
    bool isError = false,
    Color? backgroundColor,
    Duration duration = const Duration(seconds: 3),
  }) {
    if (!context.mounted) return;
    final bg =
        backgroundColor ?? (isError ? AppColors.crimson : AppColors.emerald);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: bg,
          duration: duration,
        ),
      );
  }

  static Future<bool> confirmDialog(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Xác nhận',
    String cancelLabel = 'Huỷ',
    bool isDestructive = false,
    IconData? icon,
    Widget? extraContent,
  }) async {
    final isCompact = MediaQuery.sizeOf(context).width < 600;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        insetPadding: isCompact
            ? const EdgeInsets.symmetric(horizontal: 16, vertical: 24)
            : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                color: isDestructive ? AppColors.crimson : AppColors.navyPrimary,
                size: 24,
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
            ),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                if (extraContent != null) ...[
                  const SizedBox(height: 12),
                  extraContent,
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(cancelLabel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  isDestructive ? AppColors.crimson : AppColors.navyPrimary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return confirmed == true;
  }
}
