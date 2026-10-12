import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:do_an_tot_nghiem/features/auth/forgot_password_dialog.dart';

/// Bọc hộp thoại trong ProviderScope + MaterialApp.
///
/// Chỉ kiểm tra phần **validate trước khi gọi SDK**: bấm "Gửi liên kết" với
/// email rỗng hoặc sai định dạng thì form chặn ngay, không chạm tới
/// `FirebaseAuth.instance` — nên test không cần `Firebase.initializeApp`.
Future<void> pumpDialog(WidgetTester tester) async {
  await tester.pumpWidget(
    const ProviderScope(
      child: MaterialApp(
        home: Scaffold(body: ForgotPasswordDialogPreview()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Bọc hộp thoại vào một nút để bắt chước cách `login_form.dart` gọi nó.
class ForgotPasswordDialogPreview extends StatelessWidget {
  const ForgotPasswordDialogPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ElevatedButton(
        onPressed: () => showForgotPasswordDialog(context),
        child: const Text('Quên mật khẩu?'),
      ),
    );
  }
}

void main() {
  group('Hộp thoại quên mật khẩu', () {
    testWidgets('mở ra có tiêu đề và ô email', (tester) async {
      await pumpDialog(tester);
      await tester.tap(find.text('Quên mật khẩu?'));
      await tester.pumpAndSettle();

      expect(find.text('Quên mật khẩu'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Email'), findsOneWidget);
      expect(find.text('Gửi liên kết'), findsOneWidget);
    });

    testWidgets('email rỗng thì chặn, không gọi SDK', (tester) async {
      await pumpDialog(tester);
      await tester.tap(find.text('Quên mật khẩu?'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Gửi liên kết'));
      await tester.pumpAndSettle();

      expect(find.text('Nhập email của bạn.'), findsOneWidget);
      // Vẫn ở màn nhập liệu, chưa chuyển sang trạng thái đã gửi.
      expect(find.text('Gửi liên kết'), findsOneWidget);
    });

    testWidgets('email sai định dạng thì chặn', (tester) async {
      await pumpDialog(tester);
      await tester.tap(find.text('Quên mật khẩu?'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'khong-phai-email',
      );
      await tester.tap(find.text('Gửi liên kết'));
      await tester.pumpAndSettle();

      expect(find.text('Email không hợp lệ.'), findsOneWidget);
    });

    testWidgets('bấm Huỷ thì đóng hộp thoại', (tester) async {
      await pumpDialog(tester);
      await tester.tap(find.text('Quên mật khẩu?'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Huỷ'));
      await tester.pumpAndSettle();

      expect(find.text('Quên mật khẩu'), findsNothing);
      expect(find.text('Quên mật khẩu?'), findsOneWidget);
    });
  });
}