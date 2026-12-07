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

const _brandGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [
    AppColors.navyPrimary,
    AppColors.brand700,
    AppColors.tertiaryContainer,
  ],
);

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

  void _goHome() {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go('/');
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final twoColumn = MediaQuery.sizeOf(context).width >= 900;

    return Theme(
      data: AppTokens.light(),
      child: Scaffold(
        backgroundColor: AppColors.bg,
        body: twoColumn
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Expanded(
                    flex: 5,
                    child: _ResetBrandPanel(),
                  ),
                  Expanded(
                    flex: 6,
                    child: SafeArea(
                      child: Column(
                        children: [
                          _ResetTopHeader(
                            backLabel: 'Quay lại Cửa Hàng',
                            onBackToStore: _goHome,
                            horizontalPadding: 32,
                          ),
                          Expanded(
                            child: Center(
                              child: SingleChildScrollView(
                                padding:
                                    const EdgeInsets.fromLTRB(32, 8, 32, 28),
                                child: ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxWidth: 480),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _buildResetCard(compact: false),
                                      const SizedBox(height: 16),
                                      const _ResetSslFooter(),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              )
            : SafeArea(
                child: Column(
                  children: [
                    _ResetTopHeader(
                      backLabel: 'Về Cửa Hàng',
                      onBackToStore: _goHome,
                      horizontalPadding: 20,
                    ),
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 460),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildResetCard(compact: true),
                                const SizedBox(height: 14),
                                const _ResetSslFooter(),
                              ],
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

  Widget _buildResetCard({required bool compact}) {
    return Container(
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
            padding: EdgeInsets.all(compact ? 22 : 28),
            child: _done ? _doneView() : _formView(),
          ),
        ],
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

class _ResetTopHeader extends StatelessWidget {
  const _ResetTopHeader({
    required this.backLabel,
    required this.onBackToStore,
    required this.horizontalPadding,
  });

  final String backLabel;
  final VoidCallback onBackToStore;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: 14,
      ),
      child: Row(
        children: [
          InkWell(
            onTap: onBackToStore,
            borderRadius: BorderRadius.circular(10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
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
                        fontSize: 15,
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
          const Spacer(),
          InkWell(
            onTap: onBackToStore,
            borderRadius: BorderRadius.circular(999),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.arrow_back_rounded,
                    size: 15,
                    color: AppColors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    backLabel,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResetBrandPanel extends StatelessWidget {
  const _ResetBrandPanel();

  @override
  Widget build(BuildContext context) {
    const metrics = [
      ('🔒 SSL 256-bit', 'Mã hóa toàn bộ phiên đặt lại'),
      ('⏱ 1 Lần Dùng', 'Liên kết hết hạn sau 60 phút'),
      ('🛡 Thu Hồi Token', 'Tự đăng xuất phiên cũ an toàn'),
      ('💬 Hỗ Trợ 24/7', 'Hotline 0918433866 khi cần'),
    ];

    return Container(
      decoration: const BoxDecoration(gradient: _brandGradient),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 44, vertical: 40),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.center,
            child: SizedBox(
              width: 440,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.22),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.verified_rounded,
                          size: 14,
                          color: AppColors.primaryFixed,
                        ),
                        SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'APPLE AUTHORIZED RESELLER & PREMIUM PARTNER',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 9.8,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.25,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'DHHSHOP SMART ECOSYSTEM',
                    style: TextStyle(
                      color: AppColors.primaryFixed,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Bảo Mật Tài Khoản',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      height: 1.22,
                      letterSpacing: -0.7,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Text(
                    'Khôi Phục An Toàn',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      height: 1.22,
                      letterSpacing: -0.7,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Đặt mật khẩu mới cho tài khoản DHHShop của bạn. '
                    'Sau khi lưu thành công, hệ thống tự đăng xuất các phiên cũ để đảm bảo an toàn.',
                    style: TextStyle(
                      color: Color(0xFFDDE1FF),
                      fontSize: 13.5,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: _metricTile(metrics[0].$1, metrics[0].$2),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _metricTile(metrics[1].$1, metrics[1].$2),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _metricTile(metrics[2].$1, metrics[2].$2),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _metricTile(metrics[3].$1, metrics[3].$2),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _metricTile(String value, String label) => Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.13),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFFDDE1FF),
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                height: 1.35,
              ),
            ),
          ],
        ),
      );
}

class _ResetSslFooter extends StatelessWidget {
  const _ResetSslFooter();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.lock_outline_rounded, size: 13.5, color: AppColors.emerald),
        SizedBox(width: 6),
        Flexible(
          child: Text(
            'Kết nối mã hóa SSL 256-bit · Bảo vệ bởi Firebase Auth Guard',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              color: AppColors.ink3,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
