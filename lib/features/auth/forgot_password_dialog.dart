// lib/features/auth/forgot_password_dialog.dart
// Hộp thoại quên mật khẩu — prototype `data-act="fgt"` (60-boot.js:807).
// Nhập email → Firebase gửi link đặt lại mật khẩu (hết hạn sau 30 phút).
//
// Mở rộng so với đặc tả: FR-01 chỉ yêu cầu đăng ký / đăng nhập, không có
// yêu cầu khôi phục mật khẩu. Xem giải thích ở `AuthService.sendPasswordResetEmail`.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth_service.dart';
import '../../core/theme.dart';

/// Mở hộp thoại quên mật khẩu. Trả về khi khách đóng.
Future<void> showForgotPasswordDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (_) => const ForgotPasswordDialog(),
  );
}

/// Hộp thoại quên mật khẩu. Public để test dựng trực tiếp, khách thì gọi
/// qua [showForgotPasswordDialog].
class ForgotPasswordDialog extends ConsumerStatefulWidget {
  const ForgotPasswordDialog({super.key});

  @override
  ConsumerState<ForgotPasswordDialog> createState() =>
      _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends ConsumerState<ForgotPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  bool _sending = false;

  /// Email đã gửi — hiện trạng thái thành công thay cho form.
  String? _sentTo;

  /// Lỗi từ Firebase, hiện dưới ô email.
  String? _serverError;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_sending) return;

    setState(() {
      _sending = true;
      _serverError = null;
    });

    final email = _emailController.text.trim();
    final result = await ref.read(authServiceProvider).sendPasswordResetEmail(
          email: email,
        );

    if (!mounted) return;

    setState(() {
      _sending = false;
      if (result.success) {
        _sentTo = email;
      } else {
        _serverError = result.errorMessage;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final sent = _sentTo != null;

    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusLarge),
      ),
      title: Text(
        sent ? 'Đã gửi liên kết' : 'Quên mật khẩu',
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 19),
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: sent ? _SentView(email: _sentTo!) : _form(),
      ),
      actions: sent
          ? [
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Đóng'),
              ),
            ]
          : [
              TextButton(
                onPressed: _sending ? null : () => Navigator.of(context).pop(),
                child: const Text('Huỷ'),
              ),
              FilledButton(
                onPressed: _sending ? null : _submit,
                child: _sending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Gửi liên kết'),
              ),
            ],
    );
  }

  Form _form() {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Nhập email đã đăng ký, hệ thống sẽ gửi link đặt lại mật khẩu. '
            'Liên kết hết hạn sau 30 phút.',
            style: TextStyle(
              fontSize: 13.5,
              height: 1.6,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _emailController,
            autofocus: true,
            enabled: !_sending,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.send,
            onFieldSubmitted: (_) => _submit(),
            inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'\s'))],
            decoration: const InputDecoration(
              labelText: 'Email',
              hintText: 'email@vidu.com',
              prefixIcon: Icon(Icons.mail_outline, size: 20),
            ),
            validator: (value) {
              final text = (value ?? '').trim();
              if (text.isEmpty) return 'Nhập email của bạn.';
              if (!text.contains('@') || !text.contains('.')) {
                return 'Email không hợp lệ.';
              }
              return null;
            },
          ),
          if (_serverError != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.errLight,
                borderRadius: BorderRadius.circular(AppTokens.radiusSmall),
              ),
              child: Text(
                _serverError!,
                style: const TextStyle(
                  color: AppColors.errDark,
                  fontSize: 12.5,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Trạng thái thành công — nói rõ email đã nhận link và bước tiếp theo.
///
/// Cố tình **không** nói "email này chưa đăng ký": Firebase trả về thành công
/// cho cả email có lẫn không có, và phân biệt thì lộ danh sách tài khoản.
class _SentView extends StatelessWidget {
  const _SentView({required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 46,
          height: 46,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.okLight,
            shape: BoxShape.circle,
          ),
          child: const Text('📧', style: TextStyle(fontSize: 22)),
        ),
        const SizedBox(height: 12),
        Text(
          'Chúng tôi đã gửi liên kết đặt lại mật khẩu tới\n$email',
          style: const TextStyle(fontSize: 14, height: 1.6),
        ),
        const SizedBox(height: 8),
        Text(
          'Hãy mở hộp thư (kể cả thư spam) và bấm vào link. Link hết hạn sau '
          '30 phút và chỉ dùng được một lần.',
          style: TextStyle(
            fontSize: 13,
            height: 1.6,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Không thấy link? Kiểm tra địa chỉ có gõ đúng không, hoặc thử lại '
          'sau ít phút.',
          style: TextStyle(
            fontSize: 12.5,
            height: 1.6,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}