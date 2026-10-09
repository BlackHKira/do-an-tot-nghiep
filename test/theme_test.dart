import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:do_an_tot_nghiem/core/theme.dart';

void main() {
  group('AppTokens theme', () {
    test('light theme dung Material 3 va mau brand', () {
      final theme = AppTokens.light();

      expect(theme.useMaterial3, isTrue);
      expect(theme.colorScheme.primary, AppColors.brand600);
      expect(theme.colorScheme.error, AppColors.errDark);
      expect(theme.scaffoldBackgroundColor, AppColors.bg);
    });

    test('dark theme dat san nen toi cho che toi', () {
      final theme = AppTokens.dark();

      expect(theme.useMaterial3, isTrue);
      expect(theme.scaffoldBackgroundColor, const Color(0xFF0F172A));
      expect(theme.colorScheme.primary, AppColors.brand500);
    });

    test('token bo goc va spacing theo prototype 12.1', () {
      expect(AppTokens.space4, 4);
      expect(AppTokens.space8, 8);
      expect(AppTokens.space12, 12);
      expect(AppTokens.space16, 16);
      expect(AppTokens.space24, 24);
      expect(AppTokens.radiusSmall, 9);
      expect(AppTokens.radiusMedium, 12);
      expect(AppTokens.radiusLarge, 14);
      expect(AppTokens.minTapTarget, 56);
    });

    test('mau nghe nghia khop bang prototype', () {
      expect(AppColors.okDark.toARGB32(), 0xFF15803D);
      expect(AppColors.warnDark.toARGB32(), 0xFFA16207);
      expect(AppColors.errDark.toARGB32(), 0xFFB91C1C);
      expect(AppColors.infoDark.toARGB32(), 0xFF1D4ED8);
      expect(AppColors.brand500.toARGB32(), 0xFF3B82F6);
    });
  });
}

