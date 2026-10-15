// test/auth_forms_test.dart
// Form Đăng nhập / Đăng ký — trước đây không có test nào cho hai form này
// (`grep LoginForm|RegisterForm` trong `test/` không ra match), nên đoạn
// `SnackBar` + `context.go('/')` thêm vào `_handleLogin` không có gì bảo vệ.
//
// `AuthService` bị thay bằng fake nên test không chạm Firebase thật.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:do_an_tot_nghiem/core/auth_providers.dart';
import 'package:do_an_tot_nghiem/core/auth_service.dart';
import 'package:do_an_tot_nghiem/features/auth/login_form.dart';
import 'package:do_an_tot_nghiem/features/auth/register_form.dart';

/// Fake `AuthService`: `loginError` / `registerError` != null thì trả lỗi,
/// ngược lại thành công. `gender` bắt buộc phải truyền từ form sang service
/// — đây chính là thứ test ở dưới chặn.
class _FakeAuthService implements AuthService {
  _FakeAuthService({this.loginError, this.registerError});

  final String? loginError;
  final String? registerError;

  String? lastLoginEmail;
  String? lastLoginPassword;
  String? lastGender;

  bool signOutCalled = false;

  @override
  Future<AuthResult> signIn({
    required String email,
    required String password,
  }) async {
    lastLoginEmail = email;
    lastLoginPassword = password;
    return loginError == null
        ? const AuthResult.ok()
        : AuthResult.err(loginError!);
  }

  @override
  Future<AuthResult> register({
    required String displayName,
    required String phone,
    required String email,
    required String password,
    String gender = 'Khác',
  }) async {
    lastGender = gender;
    return registerError == null
        ? const AuthResult.ok()
        : AuthResult.err(registerError!);
  }

  @override
  Future<void> signOut() async {
    signOutCalled = true;
  }

  @override
  Future<AuthResult> sendPasswordResetEmail({required String email}) async =>
      const AuthResult.ok();

  @override
  Future<ResetCodeCheck> checkResetCode(String oobCode) async =>
      const ResetCodeCheck.valid('khach@vidu.com');

  @override
  Future<String?> confirmResetPassword({
    required String oobCode,
    required String newPassword,
  }) async =>
      null;
}

/// Dựng màn chứa `LoginForm` hoặc `RegisterForm` trên router thật để
/// `context.go('/')` trong `_handleLogin` có điểm đến.
Future<_FakeAuthService> _pumpForm(
  WidgetTester tester, {
  required bool isLogin,
  String? loginError,
  String? registerError,
}) async {
  // Form đăng ký có 5 ô + checkbox, cần khung cao hơn 600px mặc định
  // để không bị RenderFlex overflow.
  tester.view.physicalSize = const Size(800, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final fake = _FakeAuthService(
    loginError: loginError,
    registerError: registerError,
  );

  final router = GoRouter(
    initialLocation: '/login',
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => Scaffold(
          body: isLogin ? const LoginForm() : const RegisterForm(),
        ),
      ),
      GoRoute(
        path: '/',
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('TRANG CHU'))),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authServiceProvider.overrideWithValue(fake),
        isLoginProvider.overrideWith((ref) => isLogin),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return fake;
}

void main() {
  group('Form Đăng nhập', () {
    testWidgets('email rỗng thì chặn, không gọi SDK', (tester) async {
      final fake = await _pumpForm(tester, isLogin: true);

      await tester.tap(find.widgetWithText(FilledButton, 'Đăng nhập'));
      await tester.pumpAndSettle();

      expect(find.text('Vui lòng nhập email'), findsOneWidget);
      expect(find.text('Vui lòng nhập mật khẩu'), findsOneWidget);
      expect(fake.lastLoginEmail, isNull);
    });

    testWidgets('sai email thì chặn, không gọi SDK', (tester) async {
      final fake = await _pumpForm(tester, isLogin: true);

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'khong-phai-email',
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'matkhau111',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Đăng nhập'));
      await tester.pumpAndSettle();

      expect(find.text('Email không hợp lệ'), findsOneWidget);
      expect(fake.lastLoginEmail, isNull);
    });

    testWidgets('sai mật khẩu thì hiện lỗi inline dưới form', (tester) async {
      await _pumpForm(
        tester,
        isLogin: true,
        loginError: 'Email hoặc mật khẩu không đúng.',
      );

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'khach@vidu.com',
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'saimatkhau',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Đăng nhập'));
      await tester.pumpAndSettle();

      // Lỗi hiện ngay dưới ô nhập, không phải SnackBar.
      expect(find.text('Email hoặc mật khẩu không đúng.'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.text('TRANG CHU'), findsNothing);
    });

    // Trước đây `_handleLogin` chỉ `return;` và để route guard tự đá về
    // trang chủ. Guard đọc trạng thái qua `authStateChanges().asyncExpand(...)`
    // (router.dart:39) — phải chờ Firestore trả `users/{uid}` mới ra quyết
    // định, nên nếu đọc Firestore chậm hoặc bị chặn thì guard im lặng và
    // người dùng thấy "bấm Đăng nhập không có sự kiện gì".
    testWidgets('đúng thông tin thì SnackBar + tự về trang chủ', (
      tester,
    ) async {
      final fake = await _pumpForm(tester, isLogin: true);

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'khach@vidu.com',
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'matkhau111',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Đăng nhập'));
      await tester.pumpAndSettle();

      expect(fake.lastLoginEmail, 'khach@vidu.com');
      expect(fake.lastLoginPassword, 'matkhau111');
      expect(find.text('Đăng nhập thành công.'), findsOneWidget);
      expect(find.text('TRANG CHU'), findsOneWidget);
    });

    // Checkbox "Nhớ đăng nhập 30 ngày" đã bị bỏ vì `_rememberLogin` không được
    // đọc ở đâu — bỏ tick không đổi gì, còn tick cũng không làm gì thêm.
    testWidgets('không còn checkbox "Nhớ đăng nhập 30 ngày"', (tester) async {
      await _pumpForm(tester, isLogin: true);

      expect(find.text('Nhớ đăng nhập 30 ngày'), findsNothing);
      expect(find.byType(Checkbox), findsNothing);
    });
  });

  group('Form Đăng ký', () {
    testWidgets('mật khẩu dưới 8 ký tự thì chặn', (tester) async {
      final fake = await _pumpForm(tester, isLogin: false);

      await tester.enterText(find.byType(TextFormField).at(0), 'Nguyen Van A');
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'khach@vidu.com',
      );
      await tester.enterText(find.byType(TextFormField).at(2), '0901234567');
      await tester.enterText(find.byType(TextFormField).at(3), 'abc');
      await tester.enterText(find.byType(TextFormField).at(4), 'abc');
      await tester.tap(find.widgetWithText(FilledButton, 'Tạo tài khoản'));
      await tester.pumpAndSettle();

      expect(find.text('Mật khẩu tối thiểu 8 ký tự'), findsOneWidget);
      expect(fake.lastGender, isNull);
    });

    testWidgets('hai mật khẩu không khớp thì chặn, không gọi SDK', (
      tester,
    ) async {
      final fake = await _pumpForm(tester, isLogin: false);

      await tester.enterText(find.byType(TextFormField).at(0), 'Nguyen Van A');
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'khach@vidu.com',
      );
      await tester.enterText(find.byType(TextFormField).at(2), '0901234567');
      await tester.enterText(find.byType(TextFormField).at(3), 'matkhau111');
      await tester.enterText(find.byType(TextFormField).at(4), 'matkhau222');
      await tester.tap(find.widgetWithText(FilledButton, 'Tạo tài khoản'));
      await tester.pumpAndSettle();

      expect(find.text('Hai mật khẩu không khớp.'), findsOneWidget);
      expect(fake.lastGender, isNull);
    });

    // `_gender` trước đây thu thập từ dropdown rồi vứt đi — `auth_service
    // .register()` không nhận tham số nào. Test này chặn đúng chỗ đó.
    testWidgets('đăng ký thành công thì gửi gender sang service', (
      tester,
    ) async {
      final fake = await _pumpForm(tester, isLogin: false);

      await tester.enterText(find.byType(TextFormField).at(0), 'Nguyen Van A');
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'khach@vidu.com',
      );
      await tester.enterText(find.byType(TextFormField).at(2), '0901234567');
      await tester.enterText(
        find.byType(TextFormField).at(3),
        'matkhau111',
      );
      await tester.enterText(
        find.byType(TextFormField).at(4),
        'matkhau111',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Tạo tài khoản'));
      await tester.pumpAndSettle();

      expect(fake.lastGender, isNotNull);
      expect(
        find.text('Đăng ký thành công! Vui lòng đăng nhập.'),
        findsOneWidget,
      );
      // Quay lại form đăng nhập.
      expect(find.text('Đăng nhập'), findsWidgets);
    });

    testWidgets('bỏ tick đồng ý điều khoản thì chặn', (tester) async {
      final fake = await _pumpForm(tester, isLogin: false);

      await tester.enterText(find.byType(TextFormField).at(0), 'Nguyen Van A');
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'khach@vidu.com',
      );
      await tester.enterText(find.byType(TextFormField).at(2), '0901234567');
      await tester.enterText(
        find.byType(TextFormField).at(3),
        'matkhau111',
      );
      await tester.enterText(
        find.byType(TextFormField).at(4),
        'matkhau111',
      );
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Tạo tài khoản'));
      await tester.pumpAndSettle();

      expect(
        find.text('Bạn cần đồng ý với điều khoản dịch vụ.'),
        findsOneWidget,
      );
      expect(fake.lastGender, isNull);
    });
  });
}
