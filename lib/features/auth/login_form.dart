// lib/features/auth/login_form.dart
// Form Đăng nhập — prototype CW.login. Đã bỏ nút Google/Facebook
// (Firebase gói Spark chưa cấu hình provider đó).
//
// Checklist 2.1: đăng nhập bằng Email & Password. Lỗi hiện inline ngay
// dưới ô bị sai, không chỉ báo bằng SnackBar.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/auth_providers.dart';
import '../../core/auth_service.dart';
import 'forgot_password_dialog.dart';

class LoginForm extends ConsumerStatefulWidget {
  const LoginForm({super.key});

  @override
  ConsumerState<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends ConsumerState<LoginForm> {
  static const String _kRememberKey = 'remember_account';
  static const String _kSavedEmailKey = 'saved_login_email';

  final _loginFormKey = GlobalKey<FormState>();
  final _loginEmailController = TextEditingController();
  final _loginPasswordController = TextEditingController();
  bool _obscureLoginPwd = true;
  bool _rememberAccount = false;

  /// Lỗi server (sai mật khẩu, email chưa đăng ký...) hiện dưới form.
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
          _loginEmailController.text = savedEmail;
        });
      }
    } catch (_) {
      // Bỏ qua lỗi SharedPreferences nếu không khả dụng
    }
  }

  @override
  void dispose() {
    _loginEmailController.dispose();
    _loginPasswordController.dispose();
    super.dispose();
  }

  void _handleLogin() async {
    setState(() => _serverError = null);
    if (!_loginFormKey.currentState!.validate()) return;

    ref.read(authLoadingProvider.notifier).state = true;
    final result = await ref.read(authServiceProvider).signIn(
          email: _loginEmailController.text,
          password: _loginPasswordController.text,
        );
    ref.read(authLoadingProvider.notifier).state = false;
    if (!mounted) return;

    if (result.success) {
      // Lưu hoặc xoá tài khoản theo lựa chọn ghi nhớ
      try {
        final prefs = await SharedPreferences.getInstance();
        if (_rememberAccount) {
          await prefs.setBool(_kRememberKey, true);
          await prefs.setString(_kSavedEmailKey, _loginEmailController.text.trim());
        } else {
          await prefs.setBool(_kRememberKey, false);
          await prefs.remove(_kSavedEmailKey);
        }
      } catch (_) {}

      // Trước đây chỉ `return;` và để route guard tự đá về trang chủ. Guard đọc
      // trạng thái qua `authStateChanges().asyncExpand(...)` (router.dart:39) —
      // phải chờ Firestore trả `users/{uid}` mới ra quyết định, nên nếu đọc
      // Firestore chậm hoặc bị chặn quyền thì guard im lặng và người dùng thấy
      // "bấm Đăng nhập không có sự kiện gì".
      //
      // Tự điều hướng + báo kết quả: không phụ thuộc timing của guard.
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

    return Form(
      key: _loginFormKey,
      child: Column(
        key: const ValueKey('LoginForm'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Đăng nhập',
            key: const ValueKey('title'),
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                ),
          ),
          const SizedBox(height: 5),
          Text(
            'Dùng tài khoản đã đăng ký để xem đơn và lịch sử mua.',
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: const Color(0xFF64748B)),
          ),
          const SizedBox(height: 24),
          _fieldLabel('Email'),
          const SizedBox(height: 8),
          TextFormField(
            controller: _loginEmailController,
            keyboardType: TextInputType.emailAddress,
            decoration: _inputDecoration(''),
            validator: (value) {
              if (value == null || value.isEmpty) return 'Vui lòng nhập email';
              if (!value.contains('@')) return 'Email không hợp lệ';
              return null;
            },
          ),
          const SizedBox(height: 13),
          _fieldLabel('Mật khẩu'),
          const SizedBox(height: 8),
          TextFormField(
            controller: _loginPasswordController,
            obscureText: _obscureLoginPwd,
            decoration: _inputDecoration('').copyWith(
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureLoginPwd ? Icons.visibility_off : Icons.visibility,
                  color: const Color(0xFF64748B),
                ),
                onPressed: () =>
                    setState(() => _obscureLoginPwd = !_obscureLoginPwd),
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) return 'Vui lòng nhập mật khẩu';
              return null;
            },
          ),
          const SizedBox(height: 13),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: () {
                  setState(() {
                    _rememberAccount = !_rememberAccount;
                  });
                },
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
                          activeColor: const Color(0xFF1D4ED8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
                          onChanged: (val) {
                            setState(() {
                              _rememberAccount = val ?? false;
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Ghi nhớ tài khoản',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF334155),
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
                    color: Color(0xFF1D4ED8),
                  ),
                ),
              ),
            ],
          ),
          if (_serverError != null) ...[
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(9),
              ),
              padding: const EdgeInsets.all(11),
              child: Row(
                children: [
                  const Icon(Icons.error_outline,
                      color: Color(0xFFB91C1C), size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _serverError!,
                      style: const TextStyle(
                        color: Color(0xFFB91C1C),
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            onPressed: isLoading ? null : _handleLogin,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF1D4ED8),
              minimumSize: const Size.fromHeight(56),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(Colors.white),
                    ),
                  )
                : const Text(
                    'Đăng nhập',
                    style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700),
                  ),
          ),
          const SizedBox(height: 13),
          Text.rich(
            TextSpan(
              style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
              children: [
                const TextSpan(text: 'Chưa có tài khoản? '),
                WidgetSpan(
                  alignment: PlaceholderAlignment.baseline,
                  baseline: TextBaseline.alphabetic,
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: () =>
                          ref.read(isLoginProvider.notifier).state = false,
                      child: const Text(
                        'Đăng ký miễn phí',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1D4ED8),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _fieldLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w800,
        color: Color(0xFF64748B),
        letterSpacing: 0.3,
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: Color(0xFF1D4ED8), width: 1.5),
      ),
      errorStyle: const TextStyle(fontSize: 12),
    );
  }
}
