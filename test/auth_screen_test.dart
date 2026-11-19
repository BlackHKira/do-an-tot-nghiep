import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:do_an_tot_nghiem/core/auth_providers.dart';
import 'package:do_an_tot_nghiem/core/theme.dart';
import 'package:do_an_tot_nghiem/features/auth/auth_screen.dart';
import 'package:do_an_tot_nghiem/features/shell/web_top_bar.dart';

/// Khung nhìn web thật của người dùng.
const _desktop = Size(1919, 1027);

/// Các chiều cao khung nhìn web thực tế, từ cửa sổ lớn xuống cửa sổ thấp.
const _heights = [1027.0, 900.0, 800.0, 700.0, 600.0, 500.0];

Future<void> _pumpAuth(WidgetTester tester, {required bool isLogin}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [isLoginProvider.overrideWith((ref) => isLogin)],
      child: const MaterialApp(home: AuthScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

/// Dựng màn khi hệ thống đang ở chế độ tối — đúng tình huống đã sinh ra
/// nền đen `#0F172A` và nút "quay lại" chữ tối trên nền tối.
Future<void> _pumpAuthDark(WidgetTester tester, {required bool isLogin}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [isLoginProvider.overrideWith((ref) => isLogin)],
      child: MaterialApp(
        theme: AppTokens.light(),
        darkTheme: AppTokens.dark(),
        themeMode: ThemeMode.dark,
        home: const AuthScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Màn đăng nhập / đăng ký — bố cục cột trái', () {
    // Cột trái trước đây là `Column` trần trong `SafeArea`, không cuộn được:
    // bản đăng ký dài hơn khung nhìn nên RenderFlex tràn 72px ở trình duyệt.
    // Đổi sang `SingleChildScrollView` thì hết tràn, nhưng nội dung bị cắt ở
    // đáy và phải cuộn mới đọc hết. Nay dựng ở bề rộng thiết kế rồi `FittedBox`
    // co lại — luôn vừa khung, không cuộn, không tràn.
    for (final isLogin in [false, true]) {
      for (final height in _heights) {
        testWidgets('isLogin=$isLogin · cao $height không tràn', (
          tester,
        ) async {
          tester.view.physicalSize = Size(1919, height);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          await _pumpAuth(tester, isLogin: isLogin);

          expect(tester.takeException(), isNull);
        });
      }
    }

    for (final height in _heights) {
      testWidgets('cột trái phủ hết chiều cao · cao $height', (tester) async {
        tester.view.physicalSize = Size(1919, height);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await _pumpAuth(tester, isLogin: false);

        // `Row` mặc định `center` nên trước đây gradient dừng lên trên, hở
        // dải nền ở đáy. Nay phải phủ trọn chiều cao khung nhìn.
        final panel = tester.getRect(find.byKey(const ValueKey('brandPanel')));
        expect(panel.height, moreOrLessEquals(height));
        expect(panel.bottom, moreOrLessEquals(height));
      });

      testWidgets('nội dung cột trái nằm trọn trong khung · cao $height', (
        tester,
      ) async {
        tester.view.physicalSize = Size(1919, height);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await _pumpAuth(tester, isLogin: false);

        // Khối cuối cùng là "Dữ liệu của bạn". Nội dung phải vừa khung nên
        // không bị khuất dưới đáy — đây là lỗi người dùng gặp phải.
        final last = tester.getRect(find.text('Dữ liệu của bạn'));
        expect(
          last.bottom,
          lessThanOrEqualTo(height - 39),
          reason: 'khối cuối không bị khuất dưới đáy',
        );
        expect(last.top, greaterThan(0), reason: 'khối cuối không bị đẩy lên');
      });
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

    // Nút này không có trong prototype CW.reg (grep cả prototype chỉ thấy
    // "← Quay lại giỏ" ở màn giỏ). Chữ nó màu `#0F172A` nên trên nền tối
    // của theme tối nó biến thành khung rỗng, trông như lỗi giao diện.
    testWidgets('bản đăng ký không còn nút quay lại', (tester) async {
      tester.view.physicalSize = _desktop;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await _pumpAuth(tester, isLogin: false);

      expect(find.textContaining('Quay lại'), findsNothing);
    });
  });

  group('Màn đăng nhập / đăng ký — luôn sáng', () {
    testWidgets(
      'nền là màu sáng của prototype kể cả khi hệ thống ở chế độ tối',
      (tester) async {
        tester.view.physicalSize = _desktop;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await _pumpAuthDark(tester, isLogin: true);

        // Theme tối đặt nền `#0F172A`. AuthScreen phải ép `AppTokens.light()`
        // để nền khớp token prototype `--bg: #f1f5f9`.
        final scaffold = tester.element(find.byType(Scaffold));
        expect(Theme.of(scaffold).scaffoldBackgroundColor, AppColors.bg);
        expect(Theme.of(scaffold).brightness, Brightness.light);
      },
    );

    testWidgets('chữ trên nền sáng đủ tương phản ở chế độ tối', (tester) async {
      tester.view.physicalSize = _desktop;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await _pumpAuthDark(tester, isLogin: false);

      for (final label in ['Tạo tài khoản', 'Họ và tên', 'Email']) {
        final context = tester.element(find.text(label).first);
        final color = DefaultTextStyle.of(context).style.color!;
        expect(
          color.computeLuminance(),
          lessThan(0.4),
          reason: '"$label" phải là chữ tối để đọc được trên nền sáng',
        );
      }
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

      // Padding ngang của dải là 24px (web_top_bar.dart).
      final viewport = tester.view.physicalSize.width;
      final loginItem = tester.getRect(
        find.ancestor(
          of: find.text('Đăng nhập / Đăng ký'),
          matching: find.byType(GestureDetector),
        ),
      );
      expect(viewport - loginItem.right, closeTo(24, 1));

      // Còn "Tài khoản" nằm ngay bên trái, dính liền trong nhóm.
      final accountItem = tester.getRect(
        find.ancestor(
          of: find.text('Tài khoản'),
          matching: find.byType(GestureDetector),
        ),
      );
      expect(loginItem.left - accountItem.right, lessThan(30));
    });

    testWidgets('hotline bám mép trái và cùng hàng nhóm link phải', (tester) async {
      tester.view.physicalSize = _desktop;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: Scaffold(body: WebTopBar())),
        ),
      );
      await tester.pumpAndSettle();

      final hotline = tester.getRect(find.textContaining('Hotline hỗ trợ:'));
      final track = tester.getRect(find.text('Tra cứu đơn hàng'));
      expect(hotline.left, closeTo(24, 1));
      expect((track.center.dy - hotline.center.dy).abs(), lessThan(8));
    });

    testWidgets('khung hẹp thì link xuống dòng, nhóm tài khoản vẫn sát phải', (
      tester,
    ) async {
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

      final first = tester.getRect(find.text('Tra cứu đơn hàng'));
      final last = tester.getRect(find.text('Đăng nhập / Đăng ký'));
      expect(last.top, greaterThan(first.top), reason: 'link đã xuống dòng');

      expect(700 - last.right, closeTo(24, 1));
    });
  });
}
