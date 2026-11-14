// lib/features/auth/login_form.dart
// Form Đăng nhập — prototype CW.login.
// Checklist 2.1: đăng nhập bằng Email & Password, lỗi hiện inline dưới ô bị sai.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/auth_providers.dart';
import '../../core/auth_service.dart';
import '../../core/theme.dart';
import 'auth_form_widgets.dart';
import 'forgot_password_dialog.dart';

class LoginForm extends ConsumerStatefulWidget {
  const LoginForm({super.key});

  @override
  ConsumerState<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends ConsumerState<LoginForm> {
  static const _kRememberKey = 'remember_account';
  static const _kSavedEmailKey = 'saved_login_email';

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePwd = true;
  bool _rememberAccount = false;
  String? _serverError;

  @override
  void initState() {
    super.initState();
    _loadSavedAccount();
  }

  Future<void> _loadSavedAccount() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final remember = prefs.getBool(_kRememberKey) ?? false;
      final savedEmail = prefs.getString(_kSavedEmailKey) ?? '';
      if (mounted && remember && savedEmail.isNotEmpty) {
        setState(() {
          _rememberAccount = true;
          _emailController.text = savedEmail;
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    setState(() => _serverError = null);
    if (!_formKey.currentState!.validate()) return;

    ref.read(authLoadingProvider.notifier).state = true;
    final result = await ref.read(authServiceProvider).signIn(
          email: _emailController.text,
          password: _passwordController.text,
        );
    ref.read(authLoadingProvider.notifier).state = false;
    if (!mounted) return;

    if (result.success) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_kRememberKey, _rememberAccount);
        if (_rememberAccount) {
          await prefs.setString(_kSavedEmailKey, _emailController.text.trim());
        } else {
          await prefs.remove(_kSavedEmailKey);
        }
      } catch (_) {}
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đăng nhập thành công.')),
      );
      context.go('/');
      return;
    }

    setState(() => _serverError = result.errorMessage);
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authLoadingProvider);
    final theme = Theme.of(context).textTheme;

    return Form(
      key: _formKey,
      child: Column(
        key: const ValueKey('LoginForm'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Đăng nhập',
            key: const ValueKey('title'),
            style: theme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Dùng tài khoản đã đăng ký để xem đơn và lịch sử mua.',
            style: theme.bodyMedium?.copyWith(color: kAuthInkMuted),
          ),
          const SizedBox(height: 24),
          authFieldLabel('Email'),
          const SizedBox(height: 8),
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: authInputDecoration(),
            validator: (value) {
              if (value == null || value.isEmpty) return 'Vui lòng nhập email';
              if (!value.contains('@')) return 'Email không hợp lệ';
              return null;
            },
          ),
          const SizedBox(height: 13),
          authFieldLabel('Mật khẩu'),
          const SizedBox(height: 8),
          TextFormField(
            controller: _passwordController,
            obscureText: _obscurePwd,
            decoration: authInputDecoration(
              suffixIcon: authPasswordToggle(
                obscure: _obscurePwd,
                onPressed: () => setState(() => _obscurePwd = !_obscurePwd),
              ),
            ),
            validator: (value) => (value == null || value.isEmpty)
                ? 'Vui lòng nhập mật khẩu'
                : null,
          ),
          const SizedBox(height: 13),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: () =>
                    setState(() => _rememberAccount = !_rememberAccount),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: Checkbox(
                          key: const ValueKey('rememberAccountCheckbox'),
                          value: _rememberAccount,
                          activeColor: kAuthBrandBlue,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
                          onChanged: (val) =>
                              setState(() => _rememberAccount = val ?? false),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Ghi nhớ tài khoản',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.ink2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              TextButton(
                onPressed: () => showForgotPasswordDialog(context),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Quên mật khẩu?',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: kAuthBrandBlue,
                  ),
                ),
              ),
            ],
          ),
          if (_serverError != null) ...[
            const SizedBox(height: 10),
            AuthErrorBox(message: _serverError!),
          ],
          const SizedBox(height: 16),
          AuthPrimaryButton(
            label: 'Đăng nhập',
            isLoading: isLoading,
            onPressed: _handleLogin,
          ),
          const SizedBox(height: 13),
          AuthSwitchLink(
            prefix: 'Chưa có tài khoản? ',
            actionLabel: 'Đăng ký miễn phí',
            onTap: () => ref.read(isLoginProvider.notifier).state = false,
          ),
        ],
      ),
    );
  }
}
