// lib/core/theme.dart
// Design tokens: legacy prototype tokens (preserved for compatibility & tests)
// + Stitch "Tech Commerce Minimal" design system tokens.

import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

/// Màu ngữ nghĩa & bảng màu Stitch "Tech Commerce Minimal".
abstract final class AppColors {
  // Brand ramp (legacy + blue interactive)
  static const brand50 = Color(0xFFEFF6FF);
  static const brand100 = Color(0xFFDBEAFE);
  static const brand200 = Color(0xFFBFDBFE);
  static const brand500 = Color(0xFF3B82F6);
  static const brand600 = Color(0xFF1D4ED8);
  static const brand700 = Color(0xFF1E40AF);
  static const brand800 = Color(0xFF1E3A8A);

  // OK — hoàn thành, còn hàng
  static const okLight = Color(0xFFDCFCE7);
  static const okDark = Color(0xFF15803D);
  static const ok = Color(0xFF16A34A);

  // WARN — chờ xử lý, sắp hết hàng
  static const warnLight = Color(0xFFFEF3C7);
  static const warnDark = Color(0xFFA16207);
  static const warn = Color(0xFFF59E0B);

  // ERR — lỗi, hết hàng, đã huỷ tiền
  static const errLight = Color(0xFFFEE2E2);
  static const errDark = Color(0xFFB91C1C);
  static const err = Color(0xFFDC2626);

  // INFO — đang xử lý
  static const infoLight = Color(0xFFDBEAFE);
  static const infoDark = Color(0xFF1D4ED8);

  // Ink — thang chữ
  static const ink1 = Color(0xFF0F172A);
  static const ink2 = Color(0xFF334155);
  static const ink3 = Color(0xFF64748B);
  static const ink4 = Color(0xFF94A3B8);

  // Line & nền
  static const line = Color(0xFFE2E8F0);
  static const line2 = Color(0xFFCBD5E1);
  static const bg = Color(0xFFFAF8FF);
  static const card = Color(0xFFFFFFFF);

  // Màu chip trạng thái đơn hàng (fulfillment)
  static const statusCanceledBg = Color(0xFFF1F5F9);
  static const statusCanceledFg = Color(0xFF64748B);

  // ── Stitch "Tech Commerce Minimal" Tokens ──────────────────────────────────
  // Surface hierarchy
  static const canvas = Color(0xFFFAF8FF);
  static const surfaceLow = Color(0xFFF2F3FF);
  static const surfaceContainer = Color(0xFFEAEDFF);
  static const surfaceHigh = Color(0xFFE2E7FF);
  static const surfaceHighest = Color(0xFFDAE2FD);
  static const surfaceDim = Color(0xFFD2D9F4);
  static const inverseSurface = Color(0xFF283044);
  static const inverseOnSurface = Color(0xFFEEF0FF);

  // Content & outline
  static const onSurface = Color(0xFF131B2E);
  static const onSurfaceVariant = Color(0xFF444653);
  static const outline = Color(0xFF757684);
  static const outlineVariant = Color(0xFFC4C5D5);

  // Primary & tertiary navy
  static const navyPrimary = Color(0xFF00288E);
  static const primaryFixed = Color(0xFFDDE1FF);
  static const onPrimaryFixed = Color(0xFF001453);
  static const tertiary = Color(0xFF002E81);
  static const tertiaryContainer = Color(0xFF0042B2);

  // Promotional flame / orange accents
  static const flame = Color(0xFFA73A00);
  static const flameBright = Color(0xFFFD651E);
  static const flameSoft = Color(0xFFFFDBCE);
  static const onFlameSoft = Color(0xFF571A00);

  // Semantic Stitch badges
  static const emerald = Color(0xFF059669);
  static const emeraldBg = Color(0xFFECFDF5);
  static const amberWarn = Color(0xFFD97706);
  static const amberBg = Color(0xFFFFFBEB);
  static const crimson = Color(0xFFBA1A1A);
  static const crimsonBg = Color(0xFFFFDAD6);
  static const onCrimsonBg = Color(0xFF93000A);
}

/// Khoảng cách, bo góc, bóng đổ & ThemeData dùng chung toàn ứng dụng.
abstract final class AppTokens {
  static const String fontFamily = 'Plus Jakarta Sans';

  static const double space4 = 4;
  static const double space8 = 8;
  static const double space12 = 12;
  static const double space16 = 16;
  static const double space24 = 24;

  static const double radiusSmall = 9;
  static const double radiusMedium = 12;
  static const double radiusLarge = 14;

  /// Vùng chạm tối thiểu trên mobile.
  static const double minTapTarget = 56;

  /// Bóng đổ nhẹ chuẩn Stitch Tech Commerce Minimal.
  static const BoxShadow cardShadow = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 8,
    offset: Offset(0, 1),
  );

  static const List<BoxShadow> cardShadows = [cardShadow];

  /// Bảng màu dùng chung cho light/dark theme.
  static const ColorScheme _lightScheme = ColorScheme.light(
    primary: AppColors.brand600,
    onPrimary: Colors.white,
    primaryContainer: AppColors.primaryFixed,
    onPrimaryContainer: AppColors.onPrimaryFixed,
    secondary: AppColors.flame,
    onSecondary: Colors.white,
    secondaryContainer: AppColors.flameSoft,
    onSecondaryContainer: AppColors.onFlameSoft,
    surface: AppColors.card,
    onSurface: AppColors.onSurface,
    surfaceContainerHighest: AppColors.surfaceHighest,
    onSurfaceVariant: AppColors.onSurfaceVariant,
    error: AppColors.errDark,
    onError: Colors.white,
    errorContainer: AppColors.crimsonBg,
    onErrorContainer: AppColors.onCrimsonBg,
    outline: AppColors.line,
    outlineVariant: AppColors.outlineVariant,
  );

  static const ColorScheme _darkScheme = ColorScheme.dark(
    primary: AppColors.brand500,
    onPrimary: Colors.white,
    primaryContainer: AppColors.brand700,
    onPrimaryContainer: AppColors.brand50,
    secondary: AppColors.brand200,
    onSecondary: AppColors.ink1,
    secondaryContainer: AppColors.brand600,
    onSecondaryContainer: Colors.white,
    surface: Color(0xFF1E293B),
    onSurface: Color(0xFFF1F5F9),
    surfaceContainerHighest: Color(0xFF334155),
    onSurfaceVariant: Color(0xFFCBD5E1),
    error: Color(0xFFFCA5A5),
    onError: Color(0xFF7F1D1D),
    errorContainer: Color(0xFF991B1B),
    outline: Color(0xFF475569),
    outlineVariant: Color(0xFF334155),
  );

  static const PageTransitionsTheme _pageTransitionsTheme = PageTransitionsTheme(
    builders: <TargetPlatform, PageTransitionsBuilder>{
      TargetPlatform.android: ZoomPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
    },
  );

  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: _lightScheme,
      fontFamily: fontFamily,
    );
    return base.copyWith(
      pageTransitionsTheme: _pageTransitionsTheme,
      scaffoldBackgroundColor: AppColors.bg,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.card,
        foregroundColor: AppColors.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      cardTheme: CardThemeData(
        color: AppColors.card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          side: const BorderSide(color: AppColors.line),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.card,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
          borderSide: const BorderSide(color: AppColors.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
          borderSide: const BorderSide(color: AppColors.line2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
          borderSide:
              const BorderSide(color: AppColors.navyPrimary, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusSmall),
          ),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
        ),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.line, space: 1),
    );
  }

  static ThemeData dark() {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: _darkScheme,
      fontFamily: fontFamily,
    );
    return base.copyWith(
      pageTransitionsTheme: _pageTransitionsTheme,
      scaffoldBackgroundColor: const Color(0xFF0F172A),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF1E293B),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF1E293B),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          side: const BorderSide(color: Color(0xFF334155)),
        ),
      ),
    );
  }
}
