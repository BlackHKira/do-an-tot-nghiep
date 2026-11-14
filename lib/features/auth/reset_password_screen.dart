// lib/features/auth/reset_password_screen.dart
// Màn đặt lại mật khẩu — mở từ link email "quên mật khẩu".

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth_service.dart';
import '../../core/firebase_providers.dart';
import '../../core/theme.dart';
import 'auth_form_widgets.dart';

class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({this.oobCode, super.key});

  final String? oobCode;

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  bool _obscure = true;
  bool _checking = true;
  bool _saving = false;
  bool _done = false;
  String? _email;
  String? _deadLink;
  String? _problem;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final code = widget.oobCode;
    if (code == null || code.isEmpty) {
      setState(() {
        _checking = false;
        _deadLink = 'Link không có mã đặt lại mật khẩu. Hãy gửi lại link mới.';
      });
      return;
    }

    final check = await ref.read(authServiceProvider).checkResetCode(code);
    if (!mounted) return;
    setState(() {
      _checking = false;
      _email = check.email;
      _deadLink = check.problem;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() {
      _saving = true;
      _problem = null;
    });

    final error = await ref.read(authServiceProvider).confirmResetPassword(
          oobCode: widget.oobCode!,
          newPassword: _password.text,
        );
    if (!mounted) return;

    // Firebase giữ refresh token cũ sau đổi mật khẩu — đăng xuất trước khi
    // bật _done để route guard kịp nhận signedOut khi bấm "Đi đăng nhập".
    if (error == null) {
      await ref.read(authServiceProvider).signOut();
      if (!mounted) return;
    }

    setState(() {
      _saving = false;
      if (error == null) {
        _done = true;
      } else {
        _problem = error;
      }
    });
  }

  void _leaveResetScreen() {
    if (ref.read(authStateProvider).value != null) {
      context.go('/');
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTokens.light(),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: _done ? _doneView() : _formView(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _formView() {
    if (_checking) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    if (_deadLink != null) return _problemView();

    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Đặt mật khẩu mới',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: AppColors.ink1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _email == null
                ? 'Chọn mật khẩu mới cho tài khoản của bạn.'
                : 'Chọn mật khẩu mới cho $_email.',
            style: const TextStyle(fontSize: 14, color: kAuthInkMuted),
          ),
          const SizedBox(height: 22),
          TextFormField(
            controller: _password,
            autofocus: true,
            obscureText: _obscure,
            inputFormatters: [LengthLimitingTextInputFormatter(72)],
            enabled: !_saving,
            textInputAction: TextInputAction.next,
            decoration: authInputDecoration(
              labelText: 'Mật khẩu mới',
              hint: 'Tối thiểu 8 ký tự',
              prefixIcon: const Icon(Icons.lock_outline, size: 20),
              suffixIcon: authPasswordToggle(
                obscure: _obscure,
                iconSize: 19,
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            validator: (value) {
              if ((value ?? '').isEmpty) return 'Nhập mật khẩu mới.';
              if (value!.length < 8) return 'Mật khẩu tối thiểu 8 ký tự.';
              return null;
            },
          ),
          const SizedBox(height: 13),
          TextFormField(
            controller: _confirm,
            obscureText: _obscure,
            enabled: !_saving,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submit(),
            inputFormatters: [LengthLimitingTextInputFormatter(72)],
            decoration: authInputDecoration(
              labelText: 'Xác nhận mật khẩu',
              prefixIcon: const Icon(Icons.lock_reset, size: 20),
            ),
            validator: (value) => value != _password.text
                ? 'Hai mật khẩu không khớp.'
                : null,
          ),
          if (_problem != null) ...[
            const SizedBox(height: 13),
            AuthErrorBox(
              message: _problem!,
              showIcon: false,
              fontSize: 12.5,
            ),
          ],
          const SizedBox(height: 20),
          AuthPrimaryButton(
            label: 'Lưu mật khẩu mới',
            isLoading: _saving,
            minHeight: 48,
            borderRadius: 11,
            fontSize: 15.5,
            onPressed: _submit,
          ),
          const SizedBox(height: 11),
          if (ref.watch(authStateProvider).value == null)
            TextButton(
              onPressed: _saving ? null : _leaveResetScreen,
              child: const Text('← Quay lại đăng nhập'),
            ),
        ],
      ),
    );
  }

  Widget _statusColumn({
    required String emoji,
    required String title,
    required double titleSize,
    required String body,
    required String buttonLabel,
    required VoidCallback onPressed,
    String? secondaryLabel,
  }) =>
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(emoji, textAlign: TextAlign.center, style: const TextStyle(fontSize: 39)),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: titleSize,
              fontWeight: FontWeight.w800,
              color: AppColors.ink1,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            body,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 14, height: 1.6, color: kAuthInkMuted),
          ),
          const SizedBox(height: 22),
          AuthPrimaryButton(
            label: buttonLabel,
            minHeight: 48,
            borderRadius: 11,
            fontSize: 15.5,
            onPressed: onPressed,
          ),
          if (secondaryLabel != null) ...[
            const SizedBox(height: 11),
            TextButton(onPressed: onPressed, child: Text(secondaryLabel)),
          ],
        ],
      );

  Widget _problemView() => _statusColumn(
        emoji: '⚠️',
        title: 'Không dùng được link này',
        titleSize: 20,
        body: _deadLink!,
        buttonLabel: 'Đăng nhập lại và gửi link mới',
        onPressed: _leaveResetScreen,
        secondaryLabel: '← Về trang đăng nhập',
      );

  Widget _doneView() => _statusColumn(
        emoji: '✅',
        title: 'Đổi mật khẩu xong',
        titleSize: 22,
        body: _email == null
            ? 'Hãy đăng nhập bằng mật khẩu vừa đặt.'
            : 'Hãy đăng nhập lại bằng $_email và mật khẩu vừa đặt.',
        buttonLabel: 'Đi đăng nhập',
        onPressed: () => context.go('/login'),
      );
}
