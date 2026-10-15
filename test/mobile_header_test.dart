// test/mobile_header_test.dart
// Header mobile — logo phải bấm được về trang chủ.
//
// Logo mobile trước đây là `Text` trần, không có `onTap` nên chạm vô im
// lặng. Logo web thì có `GestureDetector` nên web chạy còn mobile thì chết —
// dễ tưởng web hỏng mới thấy hỏng ở mobile.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:do_an_tot_nghiem/core/firebase_providers.dart';
import 'package:do_an_tot_nghiem/features/cart/cart_controller.dart';
import 'package:do_an_tot_nghiem/features/shell/app_header.dart';
import 'package:do_an_tot_nghiem/features/shell/customer_shell.dart';

/// Dựng shell mobile đang ở `/category` — tức logo phải có việc để làm.
Future<GoRouter> _pumpOnCategory(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    initialLocation: '/category',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const CustomerShell(
          child: Scaffold(body: Center(child: Text('TRANG CHU'))),
        ),
      ),
      GoRoute(
        path: '/category',
        builder: (context, state) => const CustomerShell(
          child: Scaffold(body: Center(child: Text('DANH MUC'))),
        ),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        // `MobileAppHeader` theo dõi hai luồng này; không override thì nó đọc
        // Firebase thật và test chết ngay.
        authStateProvider.overrideWith((ref) => Stream.value(null)),
        cartCountProvider.overrideWithValue(0),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();

  return router;
}

void main() {
  group('Header mobile — logo', () {
    // Bề rộng điện thoại phổ biến, đều dưới ngưỡng 900px nên vào nhánh
    // mobile. `CustomerShell` đọc `MediaQuery` nên phải set trước khi pump.
    for (final width in [390.0, 430.0, 600.0]) {
      testWidgets('bấm logo ở rộng $width đưa về trang chủ', (tester) async {
        final router = await _pumpOnCategory(tester, Size(width, 844));

        expect(find.byType(MobileAppHeader), findsOneWidget);
        expect(find.text('DANH MUC'), findsOneWidget);

        await tester.tap(find.text('DHHShop'));
        await tester.pumpAndSettle();

        expect(find.text('TRANG CHU'), findsOneWidget);
        expect(router.routerDelegate.currentConfiguration.uri.toString(), '/');
      });
    }

    testWidgets('bấm logo khi đã ở trang chủ không vỡ', (tester) async {
      await _pumpOnCategory(tester, const Size(430, 844));

      await tester.tap(find.text('DHHShop'));
      await tester.pumpAndSettle();

      // Bấm lần nữa ngay tại trang chủ.
      await tester.tap(find.text('DHHShop'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('TRANG CHU'), findsOneWidget);
    });
  });
}
