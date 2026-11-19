// lib/features/seller/widgets/seller_shared.dart
// Thành phần UI đặc thù dùng chung trong Phân hệ Người bán (Seller).

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme.dart';
import '../../../core/widgets/app_product_image.dart';
import '../../../models/order.dart';

/// Các mốc lọc nhanh thời gian dùng chung giữa Đơn hàng & Doanh thu.
enum SellerTimePreset { allTime, today, thisWeek, last30Days, custom }

/// Tính khoảng thời gian `(start, end)` từ preset lọc nhanh.
({DateTime? start, DateTime? end}) resolvePresetDateRange(SellerTimePreset preset) {
  final now = DateTime.now();
  final todayStart = DateTime(now.year, now.month, now.day);
  final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);
  return switch (preset) {
    SellerTimePreset.today => (start: todayStart, end: todayEnd),
    SellerTimePreset.thisWeek => (
        start: todayStart.subtract(const Duration(days: 7)),
        end: todayEnd,
      ),
    SellerTimePreset.last30Days => (
        start: todayStart.subtract(const Duration(days: 30)),
        end: todayEnd,
      ),
    SellerTimePreset.allTime || SellerTimePreset.custom => (start: null, end: null),
  };
}

/// Mở DateRangePicker chọn khoảng ngày tùy chỉnh cho Seller.
Future<({DateTime start, DateTime end})?> pickSellerDateRange(
  BuildContext context, {
  DateTime? initialStart,
  DateTime? initialEnd,
  required String helpText,
}) async {
  final now = DateTime.now();
  final initStart = initialStart ?? now.subtract(const Duration(days: 30));
  final initEnd = initialEnd ?? now;
  final picked = await showDateRangePicker(
    context: context,
    firstDate: DateTime(2023, 1, 1),
    lastDate: DateTime(now.year + 1, 12, 31),
    initialDateRange: DateTimeRange(
      start: initStart.isAfter(initEnd) ? initEnd : initStart,
      end: initEnd,
    ),
    helpText: helpText,
    cancelText: 'Hủy',
    confirmText: 'Chọn',
  );
  if (picked == null) return null;
  return (
    start: DateTime(picked.start.year, picked.start.month, picked.start.day),
    end: DateTime(picked.end.year, picked.end.month, picked.end.day, 23, 59, 59),
  );
}

/// Định dạng địa chỉ giao hàng đầy đủ từ [ShippingInfo].
String formatShippingAddress(ShippingInfo s) => [
      s.addressLine.trim(),
      s.district.trim(),
      s.city.trim(),
    ].where((e) => e.isNotEmpty).join(', ');

/// Dòng chọn nhanh mốc thời gian + nút chọn khoảng ngày tùy chỉnh.
class SellerTimePresetRow extends StatelessWidget {
  const SellerTimePresetRow({
    super.key,
    required this.presets,
    required this.selectedPreset,
    required this.startDate,
    required this.endDate,
    required this.onSelectPreset,
    required this.onPickCustomRange,
  });

  final List<({SellerTimePreset preset, String label})> presets;
  final SellerTimePreset selectedPreset;
  final DateTime? startDate;
  final DateTime? endDate;
  final ValueChanged<SellerTimePreset> onSelectPreset;
  final VoidCallback onPickCustomRange;

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('dd/MM/yyyy');
    final rangeLabel = (startDate != null && endDate != null)
        ? '${dateFmt.format(startDate!)} - ${dateFmt.format(endDate!)}'
        : 'Toàn thời gian';
    final isCustom = selectedPreset == SellerTimePreset.custom;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.calendar_month_rounded, size: 18, color: AppColors.navyPrimary),
            SizedBox(width: 6),
            Text(
              'Thời gian:',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
          ],
        ),
        for (final entry in presets)
          ChoiceChip(
            label: Text(entry.label),
            selected: selectedPreset == entry.preset,
            onSelected: (_) => onSelectPreset(entry.preset),
            showCheckmark: false,
            backgroundColor: AppColors.surfaceLow,
            selectedColor: AppColors.navyPrimary,
            side: BorderSide(
              color: selectedPreset == entry.preset
                  ? AppColors.navyPrimary
                  : AppColors.line,
            ),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
            labelStyle: TextStyle(
              fontSize: 12.5,
              fontWeight:
                  selectedPreset == entry.preset ? FontWeight.w700 : FontWeight.w600,
              color: selectedPreset == entry.preset
                  ? Colors.white
                  : AppColors.onSurfaceVariant,
            ),
          ),
        OutlinedButton.icon(
          onPressed: onPickCustomRange,
          icon: const Icon(Icons.date_range_rounded, size: 16),
          label: Text(
            rangeLabel,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
          style: OutlinedButton.styleFrom(
            backgroundColor: isCustom ? AppColors.primaryFixed : Colors.white,
            foregroundColor: isCustom ? AppColors.navyPrimary : AppColors.onSurfaceVariant,
            side: BorderSide(
              color: isCustom ? AppColors.navyPrimary : AppColors.line2,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
          ),
        ),
      ],
    );
  }
}

/// Hàng ô tìm kiếm + nút "Áp dụng" & "Đặt lại" đáp ứng responsive.
class SellerSearchFilterRow extends StatelessWidget {
  const SellerSearchFilterRow({
    super.key,
    required this.controller,
    required this.hintText,
    required this.isMobile,
    required this.onApply,
    required this.onReset,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String hintText;
  final bool isMobile;
  final VoidCallback onApply;
  final VoidCallback onReset;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final searchField = TextField(
      controller: controller,
      onSubmitted: (_) => onApply(),
      onChanged: (_) => onChanged(),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(color: AppColors.outline, fontSize: 13.5),
        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.navyPrimary),
        suffixIcon: controller.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear_rounded, size: 18),
                onPressed: () {
                  controller.clear();
                  onChanged();
                },
              )
            : null,
        isDense: true,
        filled: true,
        fillColor: AppColors.surfaceLow,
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
          borderSide: const BorderSide(color: AppColors.navyPrimary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      style: const TextStyle(fontSize: 14, color: AppColors.onSurface),
    );

    final applyBtn = ElevatedButton.icon(
      onPressed: onApply,
      icon: const Icon(Icons.filter_alt_rounded, size: 18),
      label: const Text(
        'Áp dụng',
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.navyPrimary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        elevation: 0,
      ),
    );

    final resetBtn = OutlinedButton.icon(
      onPressed: onReset,
      icon: const Icon(Icons.refresh_rounded, size: 18),
      label: const Text('Đặt lại'),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.onSurfaceVariant,
        side: const BorderSide(color: AppColors.line2),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = isMobile || constraints.maxWidth < 520;
        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              searchField,
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: applyBtn),
                  const SizedBox(width: 8),
                  resetBtn,
                ],
              ),
            ],
          );
        }

        return Row(
          children: [
            Expanded(child: searchField),
            const SizedBox(width: 12),
            applyBtn,
            const SizedBox(width: 8),
            resetBtn,
          ],
        );
      },
    );
  }
}

/// Khung bảng có hỗ trợ cuộn ngang khi màn hình hẹp.
class SellerResponsiveTable extends StatelessWidget {
  const SellerResponsiveTable({
    super.key,
    required this.minWidth,
    required this.columnWidths,
    required this.rows,
    this.border,
  });

  final double minWidth;
  final Map<int, TableColumnWidth> columnWidths;
  final List<TableRow> rows;
  final TableBorder? border;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isScrollable = constraints.maxWidth < minWidth;
        final table = SizedBox(
          width: isScrollable ? minWidth : constraints.maxWidth,
          child: Table(
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            columnWidths: columnWidths,
            border: border,
            children: rows,
          ),
        );
        return isScrollable
            ? SingleChildScrollView(scrollDirection: Axis.horizontal, child: table)
            : table;
      },
    );
  }
}

/// Ô tiêu đề bảng chuẩn Seller.
Widget sellerTableHeaderCell(
  String title, {
  String? subtitle,
  bool alignCenter = false,
  EdgeInsets padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
}) {
  return Padding(
    padding: padding,
    child: subtitle == null
        ? Text(
            title,
            textAlign: alignCenter ? TextAlign.center : TextAlign.left,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 12,
              color: AppColors.onSurfaceVariant,
              letterSpacing: 0.2,
            ),
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                  color: AppColors.onSurfaceVariant,
                  letterSpacing: 0.2,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 11, color: AppColors.outline),
              ),
            ],
          ),
  );
}

/// Nhãn trạng thái dạng pill.
class SellerStatusPill extends StatelessWidget {
  const SellerStatusPill({
    super.key,
    required this.label,
    required this.bgColor,
    required this.fgColor,
    this.borderColor,
    this.icon,
    this.borderRadius = 6,
    this.padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    this.fontSize = 11.5,
  });

  final String label;
  final Color bgColor;
  final Color fgColor;
  final Color? borderColor;
  final IconData? icon;
  final double borderRadius;
  final EdgeInsets padding;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(borderRadius),
        border: borderColor != null ? Border.all(color: borderColor!) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fgColor),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.bold,
                color: fgColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Khung Dialog dùng chung cho các modal xem chi tiết đơn hàng / doanh thu.
class SellerDetailDialogFrame extends StatelessWidget {
  const SellerDetailDialogFrame({
    super.key,
    required this.title,
    this.subtitle,
    required this.body,
    this.maxWidth = 640,
    this.maxHeight = 720,
    this.actions,
  });

  final String title;
  final String? subtitle;
  final Widget body;
  final double maxWidth;
  final double maxHeight;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.sizeOf(context).width < 600;
    return Dialog(
      insetPadding: isCompact
          ? const EdgeInsets.symmetric(horizontal: 14, vertical: 20)
          : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: maxHeight),
        child: Padding(
          padding: EdgeInsets.all(isCompact ? 16 : 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLow,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.receipt_long_rounded,
                      color: AppColors.navyPrimary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: isCompact ? 15.5 : 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.onSurface,
                          ),
                        ),
                        if (subtitle != null)
                          Text(
                            subtitle!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const Divider(height: 20, color: AppColors.line),
              Flexible(child: SingleChildScrollView(child: body)),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: actions ??
                      [
                        ElevatedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.navyPrimary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text('Đóng'),
                        ),
                      ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dòng Key-Value trong modal chi tiết đơn hàng / doanh thu.
class SellerKeyValueRow extends StatelessWidget {
  const SellerKeyValueRow(
    this.label,
    this.value, {
    super.key,
    this.labelWidth = 170,
    this.isItalic = false,
    this.isBold = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final double labelWidth;
  final bool isItalic;
  final bool isBold;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    const labelStyle = TextStyle(
      fontSize: 12.5,
      color: Color(0xFF64748B),
      fontWeight: FontWeight.w500,
    );
    final valueStyle = TextStyle(
      fontSize: 13,
      fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
      fontStyle: isItalic ? FontStyle.italic : FontStyle.normal,
      color: valueColor ?? const Color(0xFF0F172A),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 360) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: labelStyle),
                const SizedBox(height: 2),
                Text(value, style: valueStyle),
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: labelWidth,
                child: Text(label, style: labelStyle),
              ),
              Expanded(child: Text(value, style: valueStyle)),
            ],
          );
        },
      ),
    );
  }
}

/// Danh sách sản phẩm trong đơn hàng dùng trong Modal chi tiết đơn & doanh thu.
class SellerOrderItemsFutureList extends StatelessWidget {
  const SellerOrderItemsFutureList({
    super.key,
    required this.db,
    required this.order,
    required this.formatMoney,
    this.productImages,
  });

  final FirebaseFirestore db;
  final Order order;
  final String Function(num amount) formatMoney;
  final Map<String, String?>? productImages;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
      future: db.collection('orders').doc(order.id).collection('items').get(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(14),
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) {
          return Text(
            '${order.firstItemName} (${order.itemCount} sản phẩm)',
            style: const TextStyle(fontSize: 13),
          );
        }
        final items =
            docs.map((d) => OrderItem.fromFirestore(d.id, d.data())).toList();

        return Container(
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFE2E8F0)),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            children: [
              for (int i = 0; i < items.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: Color(0xFFF1F5F9)),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isCompact = constraints.maxWidth < 360;
                      if (isCompact) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (productImages != null) ...[
                              AppProductImage(
                                image: productImages![items[i].productId],
                                width: 42,
                                height: 42,
                                borderRadius: BorderRadius.circular(6),
                                backgroundColor: const Color(0xFFF1F5F9),
                              ),
                              const SizedBox(width: 10),
                            ],
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    items[i].productName,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${formatMoney(items[i].unitPrice)} x${items[i].quantity}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Color(0xFF64748B),
                                          ),
                                        ),
                                      ),
                                      Text(
                                        formatMoney(items[i].lineTotal),
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF0F172A),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      }

                      return Row(
                        children: [
                          if (productImages != null) ...[
                            AppProductImage(
                              image: productImages![items[i].productId],
                              width: 44,
                              height: 44,
                              borderRadius: BorderRadius.circular(6),
                              backgroundColor: const Color(0xFFF1F5F9),
                            ),
                            const SizedBox(width: 12),
                          ],
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  items[i].productName,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Đơn giá: ${formatMoney(items[i].unitPrice)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            'x${items[i].quantity}',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Text(
                            formatMoney(items[i].lineTotal),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
