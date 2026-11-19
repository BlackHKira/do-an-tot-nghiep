// lib/features/auth/register_form.dart
// Form Đăng ký — phong cách Stitch Tech Commerce Minimal.
// Đăng ký Email & Password, tạo doc users/{uid} với role='customer'.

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

  static const _compactPadding =
      EdgeInsets.symmetric(horizontal: 13, vertical: 12);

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
          backgroundColor: AppColors.emerald,
        ),
      );
      return;
    }

    setState(() => _serverError = result.errorMessage);
  }

  Widget _labeledField({required String label, required Widget field}) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          authFieldLabel(label),
          const SizedBox(height: 6),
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
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Tạo tài khoản',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  color: AppColors.onSurface,
                ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Miễn phí · 30 giây · không cần CCCD',
            style: TextStyle(color: kAuthInkMuted, fontSize: 13.5),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: _labeledField(
                  label: 'Họ và tên',
                  field: TextFormField(
                    controller: _nameController,
                    decoration: authInputDecoration(
                      hint: 'Nguyễn Văn A',
                      contentPadding: _compactPadding,
                    ),
                    validator: (value) => (value == null || value.isEmpty)
                        ? 'Vui lòng nhập họ tên'
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: _labeledField(
                  label: 'Giới tính',
                  field: DropdownButtonFormField<String>(
                    initialValue: _gender,
                    isDense: true,
                    decoration: authInputDecoration(
                      contentPadding: _compactPadding,
                    ),
                    items: const ['Nam', 'Nữ', 'Khác']
                        .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                        .toList(),
                    onChanged: (v) => setState(() => _gender = v ?? 'Nam'),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          _labeledField(
            label: 'Email',
            field: TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: authInputDecoration(
                hint: 'email@dhhshop.vn',
                prefixIcon: const Icon(
                  Icons.alternate_email_rounded,
                  size: 18,
                  color: kAuthInkMuted,
                ),
                contentPadding: _compactPadding,
              ),
              validator: (value) {
                if (value == null || value.isEmpty) return 'Vui lòng nhập email';
                if (!value.contains('@')) return 'Email không hợp lệ';
                return null;
              },
            ),
          ),
          const SizedBox(height: 11),
          _labeledField(
            label: 'Số điện thoại',
            field: TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: authInputDecoration(
                hint: '0901 234 567',
                prefixIcon: const Icon(
                  Icons.phone_outlined,
                  size: 18,
                  color: kAuthInkMuted,
                ),
                contentPadding: _compactPadding,
              ),
              validator: (value) => (value == null || value.isEmpty)
                  ? 'Vui lòng nhập số điện thoại'
                  : null,
            ),
          ),
          const SizedBox(height: 11),
          _labeledField(
            label: 'Mật khẩu',
            field: TextFormField(
              controller: _passwordController,
              obscureText: _obscurePwd,
              decoration: authInputDecoration(
                hint: 'Tối thiểu 8 ký tự',
                prefixIcon: const Icon(
                  Icons.lock_outline_rounded,
                  size: 18,
                  color: kAuthInkMuted,
                ),
                suffixIcon: pwdToggle,
                contentPadding: _compactPadding,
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
          const SizedBox(height: 11),
          _labeledField(
            label: 'Xác nhận mật khẩu',
            field: TextFormField(
              controller: _confirmController,
              obscureText: _obscurePwd,
              decoration: authInputDecoration(
                hint: 'Nhập lại mật khẩu',
                prefixIcon: const Icon(
                  Icons.lock_reset_rounded,
                  size: 18,
                  color: kAuthInkMuted,
                ),
                suffixIcon: pwdToggle,
                contentPadding: _compactPadding,
              ),
              validator: (value) => value != _passwordController.text
                  ? 'Hai mật khẩu không khớp.'
                  : null,
            ),
          ),
          const SizedBox(height: 10),
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => setState(() => _agreedTerms = !_agreedTerms),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: Checkbox(
                      value: _agreedTerms,
                      activeColor: kAuthBrandBlue,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                      onChanged: (v) =>
                          setState(() => _agreedTerms = v ?? false),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Tôi đồng ý với Điều khoản dịch vụ và cho phép '
                      'DHHShop liên hệ qua email',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.4,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_serverError != null) ...[
            const SizedBox(height: 8),
            AuthErrorBox(message: _serverError!),
          ],
          const SizedBox(height: 14),
          AuthPrimaryButton(
            label: 'Tạo tài khoản',
            icon: Icons.person_add_alt_1_rounded,
            isLoading: isLoading,
            minHeight: 48,
            onPressed: _handleRegister,
          ),
          const SizedBox(height: 11),
          Center(
            child: AuthSwitchLink(
              prefix: 'Đã có tài khoản? ',
              actionLabel: 'Đăng nhập',
              onTap: () => ref.read(isLoginProvider.notifier).state = true,
            ),
          ),
        ],
      ),
    );
  }
}
