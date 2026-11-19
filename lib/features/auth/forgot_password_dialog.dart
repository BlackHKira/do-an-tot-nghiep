// lib/features/auth/forgot_password_dialog.dart
// Hộp thoại quên mật khẩu — gửi email đặt lại mật khẩu (hết hạn sau 30 phút).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth_service.dart';
import '../../core/theme.dart';
import 'auth_form_widgets.dart';

/// Mở hộp thoại quên mật khẩu. Trả về khi khách đóng.
Future<void> showForgotPasswordDialog(BuildContext context) => showDialog<void>(
      context: context,
      builder: (_) => const ForgotPasswordDialog(),
    );

/// Hộp thoại quên mật khẩu. Public để test dựng trực tiếp.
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
  String? _sentTo;
  String? _serverError;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _sending) return;
    setState(() {
      _sending = true;
      _serverError = null;
    });

    final email = _emailController.text.trim();
    final result = await ref
        .read(authServiceProvider)
        .sendPasswordResetEmail(email: email);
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
      backgroundColor: AppColors.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.line),
      ),
      title: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: sent ? AppColors.emeraldBg : AppColors.surfaceLow,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              sent ? Icons.mark_email_read_outlined : Icons.lock_reset_rounded,
              color: sent ? AppColors.emerald : AppColors.navyPrimary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              sent ? 'Đã gửi liên kết' : 'Quên mật khẩu',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 18,
                color: AppColors.onSurface,
              ),
            ),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: sent ? _SentView(email: _sentTo!) : _form(context),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
      actions: sent
          ? [
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.navyPrimary,
                  minimumSize: const Size(110, 44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text('Đóng'),
              ),
            ]
          : [
              TextButton(
                onPressed: _sending ? null : () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.onSurfaceVariant,
                ),
                child: const Text('Huỷ'),
              ),
              FilledButton(
                onPressed: _sending ? null : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.navyPrimary,
                  minimumSize: const Size(132, 44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: _sending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Gửi liên kết'),
              ),
            ],
    );
  }

  Widget _form(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Nhập email đã đăng ký, hệ thống sẽ gửi link đặt lại mật khẩu. '
            'Liên kết hết hạn sau 30 phút.',
            style: TextStyle(
              fontSize: 13.5,
              height: 1.55,
              color: AppColors.onSurfaceVariant,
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
            decoration: authInputDecoration(
              labelText: 'Email',
              hint: 'email@vidu.com',
              prefixIcon: const Icon(
                Icons.mail_outline_rounded,
                size: 20,
                color: AppColors.onSurfaceVariant,
              ),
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
            AuthErrorBox(
              message: _serverError!,
              showIcon: false,
              fontSize: 12.5,
              padding: 10,
            ),
          ],
        ],
      ),
    );
  }
}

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
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.emeraldBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.emerald.withValues(alpha: 0.25),
            ),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: AppColors.emerald,
                size: 22,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Chúng tôi đã gửi liên kết đặt lại mật khẩu tới\n$email',
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Hãy mở hộp thư (kể cả thư spam) và bấm vào link. Link hết hạn sau '
          '30 phút và chỉ dùng được một lần.',
          style: TextStyle(
            fontSize: 13,
            height: 1.55,
            color: AppColors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Không thấy link? Kiểm tra địa chỉ có gõ đúng không, hoặc thử lại sau ít phút.',
          style: TextStyle(
            fontSize: 12.5,
            height: 1.5,
            color: AppColors.ink3,
          ),
        ),
      ],
    );
  }
}
