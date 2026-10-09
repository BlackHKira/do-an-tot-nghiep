// lib/features/auth/register_form.dart
// Form Đăng ký — prototype CW.reg. Đã bỏ nút Google/Facebook
// (Firebase gói Spark chưa cấu hình provider đó).
//
// Checklist 2.1: đăng ký bằng Email & Password, tạo users/{uid} với
// role='customer' (auth_service.register lo phần ghi Firestore).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth_providers.dart';
import '../../core/auth_service.dart';

const _brandBlue = Color(0xFF1D4ED8);
const _inkMuted = Color(0xFF64748B);

class RegisterForm extends ConsumerStatefulWidget {
  const RegisterForm({super.key});

  @override
  ConsumerState<RegisterForm> createState() => _RegisterFormState();
}

class _RegisterFormState extends ConsumerState<RegisterForm> {
  final _registerFormKey = GlobalKey<FormState>();
  final _regNameController = TextEditingController();
  final _regPhoneController = TextEditingController();
  final _regEmailController = TextEditingController();
  final _regPasswordController = TextEditingController();
  bool _obscureRegPwd = true;
  String _gender = 'Nam';
  bool _agreedTerms = true;

  /// Lỗi server (email đã dùng, mật khẩu yếu...) hiện dưới form.
  String? _serverError;

  @override
  void dispose() {
    _regNameController.dispose();
    _regPhoneController.dispose();
    _regEmailController.dispose();
    _regPasswordController.dispose();
    super.dispose();
  }

  void _handleRegister() async {
    setState(() => _serverError = null);
    if (!_registerFormKey.currentState!.validate()) return;
    if (!_agreedTerms) {
      setState(() => _serverError = 'Bạn cần đồng ý với điều khoản dịch vụ.');
      return;
    }

    ref.read(authLoadingProvider.notifier).state = true;
    final result = await ref.read(authServiceProvider).register(
          displayName: _regNameController.text,
          phone: _regPhoneController.text,
          email: _regEmailController.text,
          password: _regPasswordController.text,
        );
    ref.read(authLoadingProvider.notifier).state = false;
    if (!mounted) return;

    if (result.success) {
      // Đăng ký xong quay về form đăng nhập, báo cho khách.
      ref.read(isLoginProvider.notifier).state = true;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đăng ký thành công! Vui lòng đăng nhập.'),
          backgroundColor: Color(0xFF15803D),
        ),
      );
      return;
    }

    setState(() => _serverError = result.errorMessage);
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authLoadingProvider);

    return Form(
      key: _registerFormKey,
      child: Column(
        key: const ValueKey('RegisterForm'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Hai nút điều hướng phía trên (prototype CW.reg).
          Row(
            children: [
              Expanded(
                child: _outlineButton(
                  label: '← Quay lại đăng nhập',
                  onPressed: () =>
                      ref.read(isLoginProvider.notifier).state = true,
                ),
              ),
              const SizedBox(width: 7),
              const Expanded(child: TalkToAssistantButton()),
            ],
          ),
          const SizedBox(height: 13),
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
            style: TextStyle(color: _inkMuted, fontSize: 14),
          ),
          const SizedBox(height: 20),
          // Họ và tên + Giới tính, 2 cột song song.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _fieldLabel('Họ và tên'),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _regNameController,
                      decoration: _inputDecoration(''),
                      validator: (value) => (value == null || value.isEmpty)
                          ? 'Vui lòng nhập họ tên'
                          : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _fieldLabel('Giới tính'),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: _gender,
                      isDense: true,
                      decoration: _inputDecoration(''),
                      items: const ['Nam', 'Nữ', 'Khác']
                          .map((value) => DropdownMenuItem(
                                value: value,
                                child: Text(value),
                              ))
                          .toList(),
                      onChanged: (value) =>
                          setState(() => _gender = value ?? 'Nam'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Align(
            alignment: Alignment.centerLeft,
            child: _fieldLabel('Email'),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _regEmailController,
            keyboardType: TextInputType.emailAddress,
            decoration: _inputDecoration(''),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Vui lòng nhập email';
              }
              if (!value.contains('@')) return 'Email không hợp lệ';
              return null;
            },
          ),
          const SizedBox(height: 13),
          Align(
            alignment: Alignment.centerLeft,
            child: _fieldLabel('Số điện thoại'),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _regPhoneController,
            keyboardType: TextInputType.phone,
            decoration: _inputDecoration(''),
            validator: (value) => (value == null || value.isEmpty)
                ? 'Vui lòng nhập số điện thoại'
                : null,
          ),
          const SizedBox(height: 13),
          Align(
            alignment: Alignment.centerLeft,
            child: _fieldLabel('Mật khẩu'),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _regPasswordController,
            obscureText: _obscureRegPwd,
            decoration: _inputDecoration('').copyWith(
              hintText: 'Tối thiểu 8 ký tự',
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureRegPwd ? Icons.visibility_off : Icons.visibility,
                  color: _inkMuted,
                ),
                onPressed: () =>
                    setState(() => _obscureRegPwd = !_obscureRegPwd),
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Vui lòng nhập mật khẩu';
              }
              if (value.length < 8) return 'Mật khẩu tối thiểu 8 ký tự';
              return null;
            },
          ),
          const SizedBox(height: 13),
          // Checkbox đồng ý điều khoản.
          InkWell(
            onTap: () => setState(() => _agreedTerms = !_agreedTerms),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Checkbox(
                    value: _agreedTerms,
                    activeColor: _brandBlue,
                    visualDensity: VisualDensity.compact,
                    onChanged: (value) =>
                        setState(() => _agreedTerms = value ?? false),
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
            onPressed: isLoading ? null : _handleRegister,
            style: FilledButton.styleFrom(
              backgroundColor: _brandBlue,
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
                    'Tạo tài khoản',
                    style:
                        TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700),
                  ),
          ),
          const SizedBox(height: 13),
          Text.rich(
            TextSpan(
              style: const TextStyle(fontSize: 12.5, color: _inkMuted),
              children: [
                const TextSpan(text: 'Đã có tài khoản? '),
                WidgetSpan(
                  alignment: PlaceholderAlignment.baseline,
                  baseline: TextBaseline.alphabetic,
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: () =>
                          ref.read(isLoginProvider.notifier).state = true,
                      child: const Text(
                        'Đăng nhập',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: _brandBlue,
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
        color: _inkMuted,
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
        borderSide: const BorderSide(color: _brandBlue, width: 1.5),
      ),
      errorStyle: const TextStyle(fontSize: 12),
    );
  }
}

/// Nút "Trợ lý mua sắm" — điều hướng sang màn chatbot.
class TalkToAssistantButton extends ConsumerWidget {
  const TalkToAssistantButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return OutlinedButton(
      onPressed: () {}, // /chat dựng ở branch chatbot, tạm để trống
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF0F172A),
        minimumSize: const Size.fromHeight(44),
        side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(11),
        ),
      ),
      child: const Text('💬 Trợ lý mua sắm',
          style: TextStyle(fontSize: 14.5)),
    );
  }
}

Widget _outlineButton({
  required String label,
  required VoidCallback onPressed,
}) {
  return OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      foregroundColor: const Color(0xFF0F172A),
      minimumSize: const Size.fromHeight(44),
      side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(11),
      ),
    ),
    child: Text(label, style: const TextStyle(fontSize: 14.5)),
  );
}
