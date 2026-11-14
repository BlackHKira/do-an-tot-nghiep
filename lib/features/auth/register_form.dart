// lib/features/auth/register_form.dart
// Form Đăng ký — prototype CW.reg.
// Checklist 2.1: đăng ký Email & Password, tạo users/{uid} với role='customer'.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth_providers.dart';
import '../../core/auth_service.dart';
import '../../core/theme.dart';
import 'auth_form_widgets.dart';

class RegisterForm extends ConsumerStatefulWidget {
  const RegisterForm({super.key});

  @override
  ConsumerState<RegisterForm> createState() => _RegisterFormState();
}

class _RegisterFormState extends ConsumerState<RegisterForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscurePwd = true;
  String _gender = 'Nam';
  bool _agreedTerms = true;
  String? _serverError;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    setState(() => _serverError = null);
    if (!_formKey.currentState!.validate()) return;
    if (!_agreedTerms) {
      setState(() => _serverError = 'Bạn cần đồng ý với điều khoản dịch vụ.');
      return;
    }

    ref.read(authLoadingProvider.notifier).state = true;
    final result = await ref.read(authServiceProvider).register(
          displayName: _nameController.text,
          phone: _phoneController.text,
          email: _emailController.text,
          password: _passwordController.text,
          gender: _gender,
        );
    ref.read(authLoadingProvider.notifier).state = false;
    if (!mounted) return;

    if (result.success) {
      ref.read(isLoginProvider.notifier).state = true;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đăng ký thành công! Vui lòng đăng nhập.'),
          backgroundColor: AppColors.okDark,
        ),
      );
      return;
    }

    setState(() => _serverError = result.errorMessage);
  }

  Widget _labeledField({required String label, required Widget field}) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          authFieldLabel(label),
          const SizedBox(height: 8),
          field,
        ],
      );

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authLoadingProvider);
    final pwdToggle = authPasswordToggle(
      obscure: _obscurePwd,
      onPressed: () => setState(() => _obscurePwd = !_obscurePwd),
    );

    return Form(
      key: _formKey,
      child: Column(
        key: const ValueKey('RegisterForm'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Tạo tài khoản',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Miễn phí · 30 giây · không cần CCCD',
            style: TextStyle(color: kAuthInkMuted, fontSize: 14),
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _labeledField(
                  label: 'Họ và tên',
                  field: TextFormField(
                    controller: _nameController,
                    decoration: authInputDecoration(),
                    validator: (value) => (value == null || value.isEmpty)
                        ? 'Vui lòng nhập họ tên'
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _labeledField(
                  label: 'Giới tính',
                  field: DropdownButtonFormField<String>(
                    initialValue: _gender,
                    isDense: true,
                    decoration: authInputDecoration(),
                    items: const ['Nam', 'Nữ', 'Khác']
                        .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                        .toList(),
                    onChanged: (v) => setState(() => _gender = v ?? 'Nam'),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          _labeledField(
            label: 'Email',
            field: TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: authInputDecoration(),
              validator: (value) {
                if (value == null || value.isEmpty) return 'Vui lòng nhập email';
                if (!value.contains('@')) return 'Email không hợp lệ';
                return null;
              },
            ),
          ),
          const SizedBox(height: 13),
          _labeledField(
            label: 'Số điện thoại',
            field: TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: authInputDecoration(),
              validator: (value) => (value == null || value.isEmpty)
                  ? 'Vui lòng nhập số điện thoại'
                  : null,
            ),
          ),
          const SizedBox(height: 13),
          _labeledField(
            label: 'Mật khẩu',
            field: TextFormField(
              controller: _passwordController,
              obscureText: _obscurePwd,
              decoration: authInputDecoration(
                hint: 'Tối thiểu 8 ký tự',
                suffixIcon: pwdToggle,
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Vui lòng nhập mật khẩu';
                }
                if (value.length < 8) return 'Mật khẩu tối thiểu 8 ký tự';
                return null;
              },
            ),
          ),
          const SizedBox(height: 13),
          _labeledField(
            label: 'Xác nhận mật khẩu',
            field: TextFormField(
              controller: _confirmController,
              obscureText: _obscurePwd,
              decoration: authInputDecoration(
                hint: 'Nhập lại mật khẩu',
                suffixIcon: pwdToggle,
              ),
              validator: (value) => value != _passwordController.text
                  ? 'Hai mật khẩu không khớp.'
                  : null,
            ),
          ),
          const SizedBox(height: 13),
          InkWell(
            onTap: () => setState(() => _agreedTerms = !_agreedTerms),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Checkbox(
                    value: _agreedTerms,
                    activeColor: kAuthBrandBlue,
                    visualDensity: VisualDensity.compact,
                    onChanged: (v) => setState(() => _agreedTerms = v ?? false),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Tôi đồng ý với Điều khoản dịch vụ và cho phép '
                      'DHHShop liên hệ qua email',
                      style: TextStyle(fontSize: 12.5, height: 1.5),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_serverError != null) ...[
            const SizedBox(height: 10),
            AuthErrorBox(message: _serverError!),
          ],
          const SizedBox(height: 16),
          AuthPrimaryButton(
            label: 'Tạo tài khoản',
            isLoading: isLoading,
            onPressed: _handleRegister,
          ),
          const SizedBox(height: 13),
          AuthSwitchLink(
            prefix: 'Đã có tài khoản? ',
            actionLabel: 'Đăng nhập',
            onTap: () => ref.read(isLoginProvider.notifier).state = true,
          ),
        ],
      ),
    );
  }
}
