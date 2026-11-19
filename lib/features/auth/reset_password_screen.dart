// lib/features/auth/reset_password_screen.dart
// Màn đặt lại mật khẩu — mở từ link email "quên mật khẩu", phong cách Stitch.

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
        backgroundColor: AppColors.bg,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.navyPrimary,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: const Text(
                        'D',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'DHHShop',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.onSurface,
                            letterSpacing: -0.3,
                          ),
                        ),
                        Text(
                          'SMART ELECTRONICS',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurfaceVariant,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 20),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Container(
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.line),
                          boxShadow: AppTokens.cardShadows,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              height: 4,
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    AppColors.navyPrimary,
                                    AppColors.flameBright,
                                  ],
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(28),
                              child: _done ? _doneView() : _formView(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _formView() {
    if (_checking) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(strokeWidth: 2.5),
              SizedBox(height: 12),
              Text(
                'Đang xác thực liên kết khôi phục...',
                style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant),
              ),
            ],
          ),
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
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.surfaceLow,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.shield_outlined,
                  color: AppColors.navyPrimary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Đặt mật khẩu mới',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _email == null
                          ? 'Chọn mật khẩu mới cho tài khoản của bạn.'
                          : 'Chọn mật khẩu mới cho $_email.',
                      style:
                          const TextStyle(fontSize: 13, color: kAuthInkMuted),
                    ),
                  ],
                ),
              ),
            ],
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
              prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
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
          const SizedBox(height: 14),
          TextFormField(
            controller: _confirm,
            obscureText: _obscure,
            enabled: !_saving,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submit(),
            inputFormatters: [LengthLimitingTextInputFormatter(72)],
            decoration: authInputDecoration(
              labelText: 'Xác nhận mật khẩu',
              prefixIcon: const Icon(Icons.lock_reset_rounded, size: 20),
            ),
            validator: (value) => value != _password.text
                ? 'Hai mật khẩu không khớp.'
                : null,
          ),
          if (_problem != null) ...[
            const SizedBox(height: 14),
            AuthErrorBox(
              message: _problem!,
              showIcon: false,
              fontSize: 12.5,
            ),
          ],
          const SizedBox(height: 22),
          AuthPrimaryButton(
            label: 'Lưu mật khẩu mới',
            icon: Icons.check_circle_outline_rounded,
            isLoading: _saving,
            minHeight: 48,
            borderRadius: 12,
            fontSize: 15.5,
            onPressed: _submit,
          ),
          const SizedBox(height: 12),
          if (ref.watch(authStateProvider).value == null)
            TextButton(
              onPressed: _saving ? null : _leaveResetScreen,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.navyPrimary,
              ),
              child: const Text(
                '← Quay lại đăng nhập',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
        ],
      ),
    );
  }

  Widget _statusColumn({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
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
          Center(
            child: Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: iconBg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 30),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: titleSize,
              fontWeight: FontWeight.w800,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            body,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.6,
              color: kAuthInkMuted,
            ),
          ),
          const SizedBox(height: 22),
          AuthPrimaryButton(
            label: buttonLabel,
            minHeight: 48,
            borderRadius: 12,
            fontSize: 15,
            onPressed: onPressed,
          ),
          if (secondaryLabel != null) ...[
            const SizedBox(height: 10),
            TextButton(
              onPressed: onPressed,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.navyPrimary,
              ),
              child: Text(secondaryLabel),
            ),
          ],
        ],
      );

  Widget _problemView() => _statusColumn(
        icon: Icons.warning_amber_rounded,
        iconColor: AppColors.crimson,
        iconBg: AppColors.crimsonBg,
        title: 'Không dùng được link này',
        titleSize: 20,
        body: _deadLink!,
        buttonLabel: 'Đăng nhập lại và gửi link mới',
        onPressed: _leaveResetScreen,
        secondaryLabel: '← Về trang đăng nhập',
      );

  Widget _doneView() => _statusColumn(
        icon: Icons.check_circle_rounded,
        iconColor: AppColors.emerald,
        iconBg: AppColors.emeraldBg,
        title: 'Đổi mật khẩu xong',
        titleSize: 22,
        body: _email == null
            ? 'Hãy đăng nhập bằng mật khẩu vừa đặt.'
            : 'Hãy đăng nhập lại bằng $_email và mật khẩu vừa đặt.',
        buttonLabel: 'Đi đăng nhập',
        onPressed: () => context.go('/login'),
      );
}
