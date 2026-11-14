import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme.dart';
import '../../../core/widgets/app_ui_components.dart';
import '../../../repositories/admin_repository.dart';

Future<T?> runAdminActorAction<T>({
  required WidgetRef ref,
  required BuildContext context,
  required Future<T> Function(String uid, String email) action,
  String? successMessage,
  Color successColor = AppColors.ok,
  String errorPrefix = 'Lỗi',
  Duration snackDuration = const Duration(seconds: 3),
}) async {
  try {
    final (uid, email) = await AdminRepository.readAdminActorFromRef(ref);
    final result = await action(uid, email);
    if (context.mounted &&
        successMessage != null &&
        successMessage.isNotEmpty) {
      AppFeedback.showSnackBar(
        context,
        successMessage,
        backgroundColor: successColor,
        duration: snackDuration,
      );
    }
    return result;
  } catch (e) {
    if (context.mounted) {
      AppFeedback.showSnackBar(
        context,
        '$errorPrefix: $e',
        isError: true,
      );
    }
    return null;
  }
}

BoxDecoration adminCardDecoration({
  Color color = Colors.white,
  Color borderColor = AppColors.line,
  double radius = AppTokens.radiusLarge,
  bool shadow = false,
}) {
  return BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: borderColor),
    boxShadow: shadow
        ? [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ]
        : null,
  );
}

InputDecoration adminInputDecoration({
  String? label,
  String? hint,
  Widget? prefixIcon,
  Widget? suffixIcon,
  String? suffixText,
  String? helperText,
  Color fillColor = Colors.white,
  EdgeInsetsGeometry contentPadding = const EdgeInsets.symmetric(
    horizontal: 12,
    vertical: 12,
  ),
  bool isDense = false,
}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon: prefixIcon,
    suffixIcon: suffixIcon,
    suffixText: suffixText,
    helperText: helperText,
    isDense: isDense,
    filled: true,
    fillColor: fillColor,
    contentPadding: contentPadding,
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
      borderSide: const BorderSide(color: AppColors.brand600, width: 1.5),
    ),
  );
}

Widget adminPillBadge(
  String text, {
  required Color fg,
  required Color bg,
  Color? borderColor,
  IconData? icon,
  double fontSize = 11.5,
  FontWeight fontWeight = FontWeight.w700,
  EdgeInsetsGeometry padding = const EdgeInsets.symmetric(
    horizontal: 8,
    vertical: 3,
  ),
  double radius = 999,
}) {
  return Container(
    padding: padding,
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor ?? fg.withValues(alpha: 0.25)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: fontSize + 2, color: fg),
          const SizedBox(width: 4),
        ],
        Flexible(
          child: Text(
            text,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: fontWeight,
              color: fg,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    ),
  );
}

Widget adminResponsiveRow({
  required bool isCompact,
  required List<Widget> children,
  double spacing = 12,
  List<int>? flexes,
}) {
  if (isCompact) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < children.length; i++) ...[
          if (i > 0) SizedBox(height: spacing),
          children[i],
        ],
      ],
    );
  }
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (int i = 0; i < children.length; i++) ...[
        if (i > 0) SizedBox(width: spacing),
        Expanded(
          flex: flexes != null && i < flexes.length ? flexes[i] : 1,
          child: children[i],
        ),
      ],
    ],
  );
}

EdgeInsets adminDialogInsetPadding(
  BuildContext context, {
  double desktopHorizontal = 40,
  double desktopVertical = 24,
}) {
  final isMobile = MediaQuery.sizeOf(context).width < 640;
  return EdgeInsets.symmetric(
    horizontal: isMobile ? 12 : desktopHorizontal,
    vertical: isMobile ? 16 : desktopVertical,
  );
}

Widget adminDialogTitle(
  IconData icon,
  Color iconColor,
  String title, {
  double iconSize = 24,
  double fontSize = 17,
  Widget? trailing,
}) {
  return Row(
    children: [
      Icon(icon, color: iconColor, size: iconSize),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          title,
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: fontSize),
        ),
      ),
      ?trailing,
    ],
  );
}

Widget adminDialogBody({
  required double maxWidth,
  required Widget child,
  double? maxHeight,
}) {
  return ConstrainedBox(
    constraints: BoxConstraints(
      maxWidth: maxWidth,
      maxHeight: maxHeight ?? double.infinity,
    ),
    child: SingleChildScrollView(child: child),
  );
}
