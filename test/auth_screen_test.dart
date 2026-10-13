import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:do_an_tot_nghiem/core/auth_providers.dart';
import 'package:do_an_tot_nghiem/features/auth/auth_screen.dart';
import 'package:do_an_tot_nghiem/features/shell/web_top_bar.dart';

/// Khung nhìn web thật của người dùng.
const _desktop = Size(1919, 1027);

Future<void> _pumpAuth(WidgetTester tester, {required bool isLogin}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [isLoginProvider.overrideWith((ref) => isLogin)],
      child: const MaterialApp(home: AuthScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('Màn đăng nhập / đăng ký không tràn dọc', () {
    // Cột trái trước đây là `Column` trần trong `SafeArea`, không cuộn được.
    // Bản đăng ký thêm khối "Dữ liệu của bạn" nên dài hơn khung nhìn →
    // RenderFlex tràn 72px ở trình duyệt. Không có test nào bắt được lỗi này.
    for (final isLogin in [false, true]) {
      for (final height in [900.0, 700.0, 600.0]) {
        testWidgets(
          'isLogin=$isLogin · cao $height không tràn',
          (tester) async {
            tester.view.physicalSize = Size(1919, height);
            tester.view.devicePixelRatio = 1.0;
            addTearDown(tester.view.reset);

            await _pumpAuth(tester, isLogin: isLogin);

            expect(
              tester.takeException(),
              isNull,
              reason: 'cột trái phải cuộn được chứ không tràn',
            );
          },
        );
      }
    }

    testWidgets('bản đăng ký có khối "Dữ liệu của bạn"', (tester) async {
      tester.view.physicalSize = _desktop;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await _pumpAuth(tester, isLogin: false);

      expect(find.text('Dữ liệu của bạn'), findsOneWidget);
    });

    testWidgets('bản đăng nhập không có khối đó', (tester) async {
      tester.view.physicalSize = _desktop;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await _pumpAuth(tester, isLogin: true);

      expect(find.text('Dữ liệu của bạn'), findsNothing);
      expect(find.text('Đăng ký miễn phí'), findsOneWidget);
    });

    testWidgets('cột trái cuộn được khi khung thấp', (tester) async {
      tester.view.physicalSize = const Size(1919, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await _pumpAuth(tester, isLogin: false);

      final scrollable = find.byType(SingleChildScrollView).last;
      await tester.drag(scrollable, const Offset(0, -220));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Dữ liệu của bạn'), findsOneWidget);
    });
  });

  group('Dải trên — nhóm tài khoản sát mép phải', () {
    testWidgets('cách mép phải đúng bằng padding của dải', (tester) async {
      tester.view.physicalSize = _desktop;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: Scaffold(body: WebTopBar())),
        ),
      );
      await tester.pumpAndSettle();

      // Padding ngang của dải là 24px (web_top_bar.dart). Trước đây cả 8 link
      // nằm trong một `Wrap` canh giữa nên nhóm tài khoản bị dính giữa dải.
      final viewport = tester.view.physicalSize.width;
      final login = tester.getRect(find.text('Đăng nhập'));
      expect(viewport - login.right, closeTo(24, 1));

      // Còn "Tài khoản" nằm ngay bên trái, dính liền trong nhóm.
      final account = tester.getRect(find.text('Tài khoản'));
      expect(login.left - account.right, lessThan(30));
    });

    testWidgets('link chính sách bám mép trái', (tester) async {
      tester.view.physicalSize = _desktop;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: Scaffold(body: WebTopBar())),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.getRect(find.text('Bán hàng trực tuyến')).left, closeTo(24, 1));
    });

    testWidgets('khung hẹp thì link xuống dòng, nhóm tài khoản vẫn sát phải',
        (tester) async {
      tester.view.physicalSize = const Size(700, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: Scaffold(body: WebTopBar())),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull, reason: 'không được tràn');

      final first = tester.getRect(find.text('Bán hàng trực tuyến'));
      final last = tester.getRect(find.text('Liên hệ'));
      expect(last.top, greaterThan(first.top), reason: 'link đã xuống dòng');

      final login = tester.getRect(find.text('Đăng nhập'));
      expect(700 - login.right, closeTo(24, 1));
    });
  });
}