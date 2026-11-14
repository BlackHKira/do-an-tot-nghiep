// lib/features/auth/auth_form_widgets.dart
// Thành phần UI dùng chung cho các màn/form xác thực (login, register, reset, forgot).

import 'package:flutter/material.dart';

import '../../core/theme.dart';

const kAuthBrandBlue = AppColors.brand600;
const kAuthInkMuted = AppColors.ink3;

/// Nhãn trường nhập liệu viết đậm cho form đăng nhập / đăng ký.
Widget authFieldLabel(String text) => Text(
      text,
      style: const TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w800,
        color: kAuthInkMuted,
        letterSpacing: 0.3,
      ),
    );

/// Border chuẩn 11px cho các ô nhập liệu màn xác thực.
OutlineInputBorder authFieldBorder({bool focused = false}) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(11),
      borderSide: BorderSide(
        color: focused ? kAuthBrandBlue : AppColors.line2,
        width: 1.5,
      ),
    );

/// Decoration chuẩn cho form xác thực (hỗ trợ hintText, labelText, prefix/suffix).
InputDecoration authInputDecoration({
  String hint = '',
  String? labelText,
  Widget? prefixIcon,
  Widget? suffixIcon,
}) {
  final border = authFieldBorder();
  return InputDecoration(
    hintText: hint,
    labelText: labelText,
    prefixIcon: prefixIcon,
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
    border: border,
    enabledBorder: border,
    focusedBorder: authFieldBorder(focused: true),
    errorStyle: const TextStyle(fontSize: 12),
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
        obscure ? Icons.visibility_off : Icons.visibility,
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
    this.fontSize = 14,
    this.padding = 11,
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
        color: AppColors.errDark,
        fontSize: fontSize,
        height: showIcon ? null : 1.5,
      ),
    );
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: AppColors.errLight,
        borderRadius: BorderRadius.circular(AppTokens.radiusSmall),
      ),
      child: showIcon
          ? Row(
              children: [
                const Icon(Icons.error_outline,
                    color: AppColors.errDark, size: 20),
                const SizedBox(width: 8),
                Expanded(child: text),
              ],
            )
          : text,
    );
  }
}

/// Nút submit chính có trạng thái loading xoay vòng trắng.
class AuthPrimaryButton extends StatelessWidget {
  const AuthPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.minHeight = 56,
    this.borderRadius = 14,
    this.fontSize = 16.5,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final double minHeight;
  final double borderRadius;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: isLoading ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: kAuthBrandBlue,
        minimumSize: Size.fromHeight(minHeight),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
      child: isLoading
          ? SizedBox(
              height: minHeight > 50 ? 20 : 19,
              width: minHeight > 50 ? 20 : 19,
              child: const CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Text(
              label,
              style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w700),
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
        style: const TextStyle(fontSize: 12.5, color: kAuthInkMuted),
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
                    fontSize: 12.5,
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
