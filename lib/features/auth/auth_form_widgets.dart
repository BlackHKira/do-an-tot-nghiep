// lib/features/auth/auth_form_widgets.dart
// Thành phần UI dùng chung cho các màn/form xác thực (login, register, reset, forgot)
// theo phong cách Stitch Tech Commerce Minimal.

import 'package:flutter/material.dart';

import '../../core/theme.dart';

const kAuthBrandBlue = AppColors.navyPrimary;
const kAuthInkMuted = AppColors.onSurfaceVariant;

/// Nhãn trường nhập liệu chuẩn Stitch cho form xác thực.
Widget authFieldLabel(String text) => Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: AppColors.onSurface,
        letterSpacing: 0.1,
      ),
    );

/// Border bo góc 12px chuẩn Stitch cho các ô nhập liệu màn xác thực.
OutlineInputBorder authFieldBorder({bool focused = false}) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppTokens.radiusMedium),
      borderSide: BorderSide(
        color: focused ? kAuthBrandBlue : AppColors.line,
        width: focused ? 1.6 : 1.0,
      ),
    );

/// Decoration chuẩn Stitch (`#F2F3FF` surfaceLow fill) cho form xác thực.
InputDecoration authInputDecoration({
  String hint = '',
  String? labelText,
  Widget? prefixIcon,
  Widget? suffixIcon,
  EdgeInsetsGeometry? contentPadding,
}) {
  final border = authFieldBorder();
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: AppColors.ink4, fontSize: 13.5),
    labelText: labelText,
    labelStyle: const TextStyle(
      color: kAuthInkMuted,
      fontSize: 13.5,
      fontWeight: FontWeight.w600,
    ),
    prefixIcon: prefixIcon,
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: AppColors.surfaceLow,
    contentPadding: contentPadding ??
        const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: border,
    enabledBorder: border,
    focusedBorder: authFieldBorder(focused: true),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppTokens.radiusMedium),
      borderSide: const BorderSide(color: AppColors.crimson, width: 1.2),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppTokens.radiusMedium),
      borderSide: const BorderSide(color: AppColors.crimson, width: 1.6),
    ),
    errorStyle: const TextStyle(fontSize: 11.5, color: AppColors.crimson),
  );
}

/// Nút mắt ẩn/hiện mật khẩu dùng chung.
Widget authPasswordToggle({
  required bool obscure,
  required VoidCallback onPressed,
  double iconSize = 20,
}) =>
    IconButton(
      icon: Icon(
        obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
        size: iconSize,
        color: kAuthInkMuted,
      ),
      onPressed: onPressed,
    );

/// Khung báo lỗi server/validation trong form xác thực.
class AuthErrorBox extends StatelessWidget {
  const AuthErrorBox({
    super.key,
    required this.message,
    this.showIcon = true,
    this.fontSize = 13.5,
    this.padding = 12,
  });

  final String message;
  final bool showIcon;
  final double fontSize;
  final double padding;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      message,
      style: TextStyle(
        color: AppColors.onCrimsonBg,
        fontSize: fontSize,
        fontWeight: FontWeight.w600,
        height: showIcon ? 1.4 : 1.5,
      ),
    );
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: AppColors.crimsonBg,
        borderRadius: BorderRadius.circular(AppTokens.radiusMedium),
        border: Border.all(color: AppColors.crimson.withValues(alpha: 0.28)),
      ),
      child: showIcon
          ? Row(
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: AppColors.crimson,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(child: text),
              ],
            )
          : text,
    );
  }
}

/// Nút submit chính màu Navy `#00288E` có trạng thái loading xoay vòng trắng.
class AuthPrimaryButton extends StatelessWidget {
  const AuthPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.minHeight = 52,
    this.borderRadius = 12,
    this.fontSize = 15.5,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final double minHeight;
  final double borderRadius;
  final double fontSize;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: isLoading ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: kAuthBrandBlue,
        foregroundColor: Colors.white,
        minimumSize: Size.fromHeight(minHeight),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
      child: isLoading
          ? SizedBox(
              height: minHeight > 50 ? 20 : 18,
              width: minHeight > 50 ? 20 : 18,
              child: const CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 18),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: fontSize,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.1,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

/// Dòng liên kết chuyển đổi giữa Đăng nhập <-> Đăng ký.
class AuthSwitchLink extends StatelessWidget {
  const AuthSwitchLink({
    super.key,
    required this.prefix,
    required this.actionLabel,
    required this.onTap,
  });

  final String prefix;
  final String actionLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        style: const TextStyle(fontSize: 13, color: kAuthInkMuted),
        children: [
          TextSpan(text: prefix),
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: onTap,
                child: Text(
                  actionLabel,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: kAuthBrandBlue,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
