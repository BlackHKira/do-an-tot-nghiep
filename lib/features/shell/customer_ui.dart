// lib/features/shell/customer_ui.dart
// Thành phần UI dùng chung cho các màn khách hàng (Storefront, Cart, Account, Orders).

import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// Khung thẻ trắng bo góc + viền chuẩn Stitch Tech Commerce Minimal,
/// hỗ trợ tiêu đề kèm gạch phân cách và bóng đổ tinh tế.
class CustomerCard extends StatelessWidget {
  const CustomerCard({
    super.key,
    this.title,
    this.trailing,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.margin,
    this.radius = AppTokens.radiusMedium,
    this.color = Colors.white,
    this.borderColor = AppColors.line,
    this.boxShadow,
  });

  final String? title;
  final Widget? trailing;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double radius;
  final Color color;
  final Color borderColor;
  final List<BoxShadow>? boxShadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: margin,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor),
        boxShadow: boxShadow ?? AppTokens.cardShadows,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (title != null) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title!,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                  ?trailing,
                ],
              ),
            ),
            const Divider(height: 1, thickness: 0.8, color: AppColors.line),
          ],
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

/// Dòng key-value căn hai đầu dùng cho tóm tắt đơn hàng, giỏ hàng, thanh toán.
class CustomerKVRow extends StatelessWidget {
  const CustomerKVRow({
    super.key,
    required this.label,
    this.value,
    this.valueWidget,
    this.labelStyle =
        const TextStyle(fontSize: 13.5, color: AppColors.onSurfaceVariant),
    this.valueStyle = const TextStyle(
      fontSize: 13.5,
      fontWeight: FontWeight.w700,
      color: AppColors.onSurface,
    ),
    this.padding = const EdgeInsets.symmetric(vertical: 4),
  });

  final String label;
  final String? value;
  final Widget? valueWidget;
  final TextStyle labelStyle;
  final TextStyle valueStyle;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(child: Text(label, style: labelStyle)),
          const SizedBox(width: 12),
          if (valueWidget != null)
            Flexible(
              child: Align(
                alignment: Alignment.centerRight,
                child: valueWidget!,
              ),
            )
          else
            Flexible(
              child: Text(
                value ?? '',
                textAlign: TextAlign.right,
                style: valueStyle,
              ),
            ),
        ],
      ),
    );
  }
}

/// Hộp báo lỗi / trạng thái trống cho Home & Category có nút Thử lại tuỳ chọn.
class CatalogErrorBox extends StatelessWidget {
  const CatalogErrorBox({
    super.key,
    required this.title,
    required this.detail,
    this.onRetry,
    this.margin = EdgeInsets.zero,
  });

  final String title;
  final String detail;
  final VoidCallback? onRetry;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(AppTokens.radiusLarge),
        boxShadow: AppTokens.cardShadows,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.crimson,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            detail,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 10),
            OutlinedButton(onPressed: onRetry, child: const Text('Thử lại')),
          ],
        ],
      ),
    );
  }
}

/// Nhãn/huy hiệu trạng thái gọn dùng chung cho tài khoản, giỏ hàng, thanh toán, đơn hàng.
class CustomerBadge extends StatelessWidget {
  const CustomerBadge({
    super.key,
    required this.label,
    required this.bgColor,
    required this.fgColor,
    this.borderColor,
    this.icon,
    this.fontSize = 11,
    this.radius = 999,
    this.padding = const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    this.fontWeight = FontWeight.w700,
    this.letterSpacing,
  });

  final String label;
  final Color bgColor;
  final Color fgColor;
  final Color? borderColor;
  final IconData? icon;
  final double fontSize;
  final double radius;
  final EdgeInsetsGeometry padding;
  final FontWeight fontWeight;
  final double? letterSpacing;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      label,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: fgColor,
        letterSpacing: letterSpacing,
      ),
    );
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(radius),
        border: borderColor != null ? Border.all(color: borderColor!) : null,
      ),
      child: icon == null
          ? text
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: fontSize + 2, color: fgColor),
                const SizedBox(width: 4),
                Flexible(child: text),
              ],
            ),
    );
  }
}

/// Khối thông báo nền màu có viền + icon dùng chung cho giỏ hàng, thanh toán, thông tin.
class CustomerBanner extends StatelessWidget {
  const CustomerBanner({
    super.key,
    required this.bgColor,
    required this.borderColor,
    required this.child,
    this.icon,
    this.iconColor,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    this.margin,
    this.radius = 10,
  });

  final Color bgColor;
  final Color borderColor;
  final Widget child;
  final IconData? icon;
  final Color? iconColor;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor),
      ),
      child: icon == null
          ? child
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 16, color: iconColor ?? borderColor),
                const SizedBox(width: 8),
                Expanded(child: child),
              ],
            ),
    );
  }
}
