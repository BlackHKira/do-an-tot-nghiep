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
  Color successColor = AppColors.emerald,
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
  Color color = AppColors.card,
  Color borderColor = AppColors.line,
  double radius = AppTokens.radiusLarge,
  bool shadow = true,
}) {
  return BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: borderColor),
    boxShadow: shadow ? AppTokens.cardShadows : null,
  );
}

InputDecoration adminInputDecoration({
  String? label,
  String? hint,
  Widget? prefixIcon,
  Widget? suffixIcon,
  String? suffixText,
  String? helperText,
  Color fillColor = AppColors.surfaceLow,
  EdgeInsetsGeometry contentPadding = const EdgeInsets.symmetric(
    horizontal: 12,
    vertical: 12,
  ),
  bool isDense = false,
}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    hintStyle: const TextStyle(fontSize: 13.5, color: AppColors.outline),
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
      borderSide: const BorderSide(color: AppColors.navyPrimary, width: 1.5),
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
    horizontal: 9,
    vertical: 4,
  ),
  double radius = 999,
}) {
  return Container(
    padding: padding,
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor ?? fg.withValues(alpha: 0.22)),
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

/// Thẻ có viền nhấn bên trái (3px/4px solid) giữ bo góc tròn an toàn trên mọi layout.
class AdminLeftAccentCard extends StatelessWidget {
  const AdminLeftAccentCard({
    super.key,
    required this.accentColor,
    required this.child,
    this.accentWidth = 3,
    this.backgroundColor = AppColors.card,
    this.borderColor = AppColors.line,
    this.radius = AppTokens.radiusLarge,
    this.padding = const EdgeInsets.all(18),
    this.shadow = true,
  });

  final Color accentColor;
  final Widget child;
  final double accentWidth;
  final Color backgroundColor;
  final Color borderColor;
  final double radius;
  final EdgeInsetsGeometry padding;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: adminCardDecoration(
        color: backgroundColor,
        borderColor: borderColor,
        radius: radius,
        shadow: shadow,
      ),
      child: Stack(
        children: [
          Padding(
            padding: EdgeInsets.only(left: accentWidth),
            child: Padding(padding: padding, child: child),
          ),
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: accentWidth,
            child: ColoredBox(color: accentColor),
          ),
        ],
      ),
    );
  }
}

/// Header chuẩn Stitch Tech Commerce Minimal cho các màn Admin (UC-20..UC-26).
class AdminPageHeader extends StatelessWidget {
  const AdminPageHeader({
    super.key,
    required this.breadcrumbs,
    required this.title,
    this.subtitle,
    this.badge,
    this.leadingIcon,
    this.leadingIconColor,
    this.leadingIconBg,
    this.actions = const [],
  });

  final List<String> breadcrumbs;
  final String title;
  final String? subtitle;
  final Widget? badge;
  final IconData? leadingIcon;
  final Color? leadingIconColor;
  final Color? leadingIconBg;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 600;

    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isMobile && breadcrumbs.isNotEmpty) ...[
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (var i = 0; i < breadcrumbs.length; i++) ...[
                if (i > 0)
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 14,
                    color: AppColors.outline,
                  ),
                Text(
                  breadcrumbs[i],
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                    color: i == breadcrumbs.length - 1
                        ? AppColors.navyPrimary
                        : AppColors.outline,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (leadingIcon != null) ...[
              Container(
                padding: EdgeInsets.all(isMobile ? 9 : 11),
                decoration: BoxDecoration(
                  color: leadingIconBg ?? AppColors.surfaceLow,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: (leadingIconColor ?? AppColors.navyPrimary)
                        .withValues(alpha: 0.18),
                  ),
                ),
                child: Icon(
                  leadingIcon,
                  color: leadingIconColor ?? AppColors.navyPrimary,
                  size: isMobile ? 22 : 26,
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Wrap(
                spacing: 10,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: isMobile ? 20 : 25,
                      fontWeight: FontWeight.w800,
                      color: AppColors.onSurface,
                      letterSpacing: -0.5,
                      height: 1.2,
                    ),
                  ),
                  ?badge,
                ],
              ),
            ),
          ],
        ),
        if (subtitle != null && subtitle!.isNotEmpty) ...[
          SizedBox(height: isMobile ? 4 : 6),
          Text(
            subtitle!,
            maxLines: isMobile ? 1 : null,
            overflow: isMobile ? TextOverflow.ellipsis : null,
            style: TextStyle(
              fontSize: isMobile ? 12.5 : 13.5,
              color: AppColors.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ],
      ],
    );

    if (actions.isEmpty) return titleBlock;

    return LayoutBuilder(
      builder: (_, constraints) {
        final stackActions = constraints.maxWidth < 820;
        if (stackActions) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              titleBlock,
              const SizedBox(height: 14),
              Wrap(spacing: 10, runSpacing: 8, children: actions),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: titleBlock),
            const SizedBox(width: 16),
            Wrap(spacing: 10, runSpacing: 8, children: actions),
          ],
        );
      },
    );
  }
}

ButtonStyle adminPrimaryButtonStyle({
  Color backgroundColor = AppColors.navyPrimary,
  Color foregroundColor = Colors.white,
  EdgeInsetsGeometry padding = const EdgeInsets.symmetric(
    horizontal: 16,
    vertical: 12,
  ),
}) {
  return ElevatedButton.styleFrom(
    backgroundColor: backgroundColor,
    foregroundColor: foregroundColor,
    elevation: 0,
    padding: padding,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
  );
}

ButtonStyle adminOutlinedButtonStyle({
  Color foregroundColor = AppColors.onSurface,
  Color borderColor = AppColors.line,
  Color backgroundColor = AppColors.card,
  EdgeInsetsGeometry padding = const EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 12,
  ),
}) {
  return OutlinedButton.styleFrom(
    foregroundColor: foregroundColor,
    backgroundColor: backgroundColor,
    side: BorderSide(color: borderColor),
    padding: padding,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
      Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor, size: iconSize),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: fontSize,
            color: AppColors.onSurface,
          ),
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
