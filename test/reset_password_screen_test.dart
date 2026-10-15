// test/reset_password_screen_test.dart
// Màn đặt lại mật khẩu — mở ra từ link `?oobCode=...` trong email.
//
// `AuthService` bị thay bằng fake nên test không chạm `FirebaseAuth.instance`
// (không cần `Firebase.initializeApp`). Những gì quan trọng ở đây là cách màn
// phản ứng với kết quả của SDK: link chết thì khoá form, link sống thì đổi
// được, lỗi lúc lưu thì phải giữ form cho khách sửa.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:do_an_tot_nghiem/core/auth_service.dart';
import 'package:do_an_tot_nghiem/core/firebase_providers.dart';
import 'package:do_an_tot_nghiem/features/auth/reset_password_screen.dart';

class _FakeAuthService implements AuthService {
  _FakeAuthService({this.check, this.saveError});

  /// Kết quả `checkActionCode`.
  final ResetCodeCheck? check;

  /// Lỗi trả về khi `confirmPasswordReset` (null = thành công).
  final String? saveError;

  String? savedPassword;
  bool saveCalled = false;

  /// `confirmResetPassword` thành công thì màn phải đăng xuất ngay — Firebase
  /// không tự kết thúc phiên, mà route guard sẽ đá `/login` về trang chủ nếu
  /// còn phiên.
  bool signOutCalled = false;

  @override
  Future<void> signOut() async {
    signOutCalled = true;
  }

  @override
  Future<ResetCodeCheck> checkResetCode(String oobCode) async =>
      check ?? const ResetCodeCheck.valid('khach@vidu.com');

  @override
  Future<String?> confirmResetPassword({
    required String oobCode,
    required String newPassword,
  }) async {
    saveCalled = true;
    savedPassword = newPassword;
    return saveError;
  }

  @override
  Future<AuthResult> signIn({
    required String email,
    required String password,
  }) async =>
      const AuthResult.ok();

  @override
  Future<AuthResult> register({
    required String displayName,
    required String phone,
    required String email,
    required String password,
    String gender = 'Khác',
  }) async =>
      const AuthResult.ok();

  @override
  Future<AuthResult> sendPasswordResetEmail({required String email}) async =>
      const AuthResult.ok();
}

Future<_FakeAuthService> _pump(
  WidgetTester tester, {
  String? oobCode = 'CODE-123',
  ResetCodeCheck? check,
  String? saveError,
}) async {
  final fake = _FakeAuthService(check: check, saveError: saveError);

  final router = GoRouter(
    initialLocation: '/reset-password',
    routes: [
      GoRoute(
        path: '/reset-password',
        builder: (context, state) =>
            ResetPasswordScreen(oobCode: oobCode),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('MAN DANG NHAP'))),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authServiceProvider.overrideWithValue(fake),
        // Màn theo dõi phiên để ẩn nút "quay lại đăng nhập" khi đang đăng
        // nhập; không override thì nó đọc Firebase thật.
        authStateProvider.overrideWith((ref) => Stream.value(null)),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return fake;
}

void main() {
  group('Màn đặt lại mật khẩu', () {
    testWidgets('link hợp lệ thì hiện form kèm email', (tester) async {
      await _pump(tester);

      expect(find.text('Đặt mật khẩu mới'), findsOneWidget);
      expect(find.textContaining('khach@vidu.com'), findsWidgets);
      expect(find.byType(TextFormField), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('điền hai ô khớp nhau thì đổi được mật khẩu', (tester) async {
      final fake = await _pump(tester);

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'matkhau moi 123',
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'matkhau moi 123',
      );
      await tester.tap(find.text('Lưu mật khẩu mới'));
      await tester.pumpAndSettle();

      expect(fake.saveCalled, isTrue);
      expect(fake.savedPassword, 'matkhau moi 123');
      expect(find.text('Đổi mật khẩu xong'), findsOneWidget);
    });

    testWidgets('hai mật khẩu không khớp thì chặn, không gọi SDK',
        (tester) async {
      final fake = await _pump(tester);

      await tester.enterText(find.byType(TextFormField).at(0), 'matkhau111');
      await tester.enterText(find.byType(TextFormField).at(1), 'matkhau222');
      await tester.tap(find.text('Lưu mật khẩu mới'));
      await tester.pumpAndSettle();

      expect(find.text('Hai mật khẩu không khớp.'), findsOneWidget);
      expect(fake.saveCalled, isFalse);
    });

    testWidgets('mật khẩu dưới 8 ký tự thì chặn', (tester) async {
      final fake = await _pump(tester);

      await tester.enterText(find.byType(TextFormField).at(0), 'abc');
      await tester.enterText(find.byType(TextFormField).at(1), 'abc');
      await tester.tap(find.text('Lưu mật khẩu mới'));
      await tester.pumpAndSettle();

      expect(find.text('Mật khẩu tối thiểu 8 ký tự.'), findsOneWidget);
      expect(fake.saveCalled, isFalse);
    });

    testWidgets('link hết hạn thì khoá form, có nút gửi lại', (tester) async {
      await _pump(
        tester,
        check: const ResetCodeCheck.invalid(
          'Link đặt lại mật khẩu đã hết hạn (hiện 1 giờ). Hãy gửi lại link mới.',
        ),
      );

      expect(find.text('Không dùng được link này'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
      expect(find.text('Đăng nhập lại và gửi link mới'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('URL không có oobCode thì nói rõ, không im lặng',
        (tester) async {
      await _pump(tester, oobCode: '');

      expect(find.text('Không dùng được link này'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
    });

    testWidgets('SDK lỗi lúc lưu thì giữ form và hiện lỗi', (tester) async {
      final fake = await _pump(
        tester,
        saveError: 'Link không hợp lệ hoặc đã dùng một lần.',
      );

      await tester.enterText(find.byType(TextFormField).at(0), 'matkhau111');
      await tester.enterText(find.byType(TextFormField).at(1), 'matkhau111');
      await tester.tap(find.text('Lưu mật khẩu mới'));
      await tester.pumpAndSettle();

      // Form phải còn để khách sửa, không nhảy sang màn thông báo thành công.
      expect(find.byType(TextFormField), findsNWidgets(2));
      expect(
        find.text('Link không hợp lệ hoặc đã dùng một lần.'),
        findsOneWidget,
      );
      expect(find.text('Đổi mật khẩu xong'), findsNothing);
      expect(fake.saveCalled, isTrue);
    });

    testWidgets('đổi xong thì đăng xuất, nên nút đi đăng nhập không bị guard đá',
        (tester) async {
      // `confirmPasswordReset` của Firebase KHÔNG kết thúc phiên: refresh token
      // cũ vẫn còn hiệu lực. `route_guard_policy.dart` đá mọi lần vào
      // `/login` khi còn phiên về trang chủ, nên nếu không đăng xuất thì sau khi
      // đổi mật khẩu người dùng bị đá về `/`, không có màn đăng nhập để dùng
      // mật khẩu mới — đúng triệu chứng "không có sự kiện gì hết".
      final fake = await _pump(tester);

      await tester.enterText(find.byType(TextFormField).at(0), 'matkhau111');
      await tester.enterText(find.byType(TextFormField).at(1), 'matkhau111');
      await tester.tap(find.text('Lưu mật khẩu mới'));
      await tester.pumpAndSettle();

      expect(fake.saveCalled, isTrue);
      expect(
        fake.signOutCalled,
        isTrue,
        reason: 'đổi mật khẩu xong phải đăng xuất để phiên cũ không còn sống',
      );
      expect(find.text('Đổi mật khẩu xong'), findsOneWidget);
    });

    testWidgets('đổi lỗi thì KHÔNG đăng xuất', (tester) async {
      final fake = await _pump(tester, saveError: 'Mật khẩu quá yếu.');

      await tester.enterText(find.byType(TextFormField).at(0), 'matkhau111');
      await tester.enterText(find.byType(TextFormField).at(1), 'matkhau111');
      await tester.tap(find.text('Lưu mật khẩu mới'));
      await tester.pumpAndSettle();

      expect(fake.signOutCalled, isFalse, reason: 'chưa đổi được thì giữ phiên');
    });

    testWidgets('xong thì nút quay về đăng nhập đi đúng chỗ', (tester) async {
      await _pump(tester);

      await tester.enterText(find.byType(TextFormField).at(0), 'matkhau111');
      await tester.enterText(find.byType(TextFormField).at(1), 'matkhau111');
      await tester.tap(find.text('Lưu mật khẩu mới'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Đi đăng nhập'));
      await tester.pumpAndSettle();

      expect(find.text('MAN DANG NHAP'), findsOneWidget);
    });
  });
}