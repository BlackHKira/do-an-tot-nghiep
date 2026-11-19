// lib/features/auth/auth_screen.dart
// Màn Đăng nhập / Đăng ký / Khôi phục — phong cách Stitch Tech Commerce Minimal.
// Desktop (>= 900px): 2 cột (trái gradient Deep Navy full-height, phải card form trên nền #FAF8FF).
// Mobile (< 900px): banner gọn + card form cuộn mượt không tràn.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth_providers.dart';
import '../../core/auth_service.dart';
import '../../core/theme.dart';
import 'auth_form_widgets.dart';
import 'login_form.dart';
import 'register_form.dart';

const _brandGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [AppColors.navyPrimary, AppColors.brand700, AppColors.tertiaryContainer],
);

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  bool _isRecoverTab = false;

  void _selectTab(int index) {
    if (index == 2) {
      setState(() => _isRecoverTab = true);
      return;
    }
    setState(() => _isRecoverTab = false);
    ref.read(isLoginProvider.notifier).state = index == 0;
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
    final isLogin = ref.watch(isLoginProvider);
    ref.listen<bool>(isLoginProvider, (prev, next) {
      if (prev != next && _isRecoverTab && mounted) {
        setState(() => _isRecoverTab = false);
      }
    });

    final width = MediaQuery.sizeOf(context).width;
    final twoColumn = width >= 900;
    final activeTab = _isRecoverTab ? 2 : (isLogin ? 0 : 1);

    return Theme(
      data: AppTokens.light(),
      child: Scaffold(
        backgroundColor: AppColors.bg,
        body: twoColumn
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 5,
                    child: _BrandPanel(isLogin: isLogin),
                  ),
                  Expanded(
                    flex: 6,
                    child: SafeArea(
                      child: Column(
                        children: [
                          _AuthTopHeader(
                            isLogin: isLogin,
                            onBackToStore: _goHome,
                            horizontalPadding: 32,
                          ),
                          Expanded(
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.fromLTRB(32, 8, 32, 28),
                              child: Center(
                                child: ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxWidth: 490),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _buildAuthCard(
                                        activeTab: activeTab,
                                        isLogin: isLogin,
                                        compact: false,
                                      ),
                                      const SizedBox(height: 16),
                                      const _SslSecurityFooter(),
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
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _AuthTopHeader(
                            isLogin: isLogin,
                            onBackToStore: _goHome,
                            horizontalPadding: 4,
                          ),
                          const SizedBox(height: 12),
                          _MobileBrandBanner(isLogin: isLogin),
                          const SizedBox(height: 14),
                          _buildAuthCard(
                            activeTab: activeTab,
                            isLogin: isLogin,
                            compact: true,
                          ),
                          const SizedBox(height: 14),
                          const _SslSecurityFooter(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildAuthCard({
    required int activeTab,
    required bool isLogin,
    required bool compact,
  }) {
    return Container(
      padding: EdgeInsets.all(compact ? 20 : 28),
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
          _AuthSegmentedTabs(
            activeTab: activeTab,
            onSelect: _selectTab,
          ),
          SizedBox(height: compact ? 18 : 22),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: _isRecoverTab
                ? _RecoverPasswordTab(
                    key: const ValueKey('RecoverTab'),
                    onBackToLogin: () => _selectTab(0),
                  )
                : (isLogin
                    ? LoginForm(
                        onForgotPassword: () => _selectTab(2),
                      )
                    : const RegisterForm()),
          ),
        ],
      ),
    );
  }
}

class _AuthTopHeader extends StatelessWidget {
  const _AuthTopHeader({
    required this.isLogin,
    required this.onBackToStore,
    required this.horizontalPadding,
  });

  final bool isLogin;
  final VoidCallback onBackToStore;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    // Lưu ý testContract: ở trạng thái đăng ký (`!isLogin`), không dùng chuỗi
    // chứa "Quay lại" (xem `test/auth_screen_test.dart`).
    final backLabel = isLogin ? 'Quay lại Cửa Hàng' : 'Về Cửa Hàng';

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: 14,
      ),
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
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DHHShop',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  'SMART ELECTRONICS',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurfaceVariant,
                    letterSpacing: 0.7,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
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

class _AuthSegmentedTabs extends StatelessWidget {
  const _AuthSegmentedTabs({
    required this.activeTab,
    required this.onSelect,
  });

  final int activeTab;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.login_rounded, 'Đăng Nhập'),
      (Icons.person_add_alt_1_outlined, 'Đăng Ký'),
      (Icons.lock_reset_rounded, 'Khôi Phục'),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onSelect(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: activeTab == i ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: activeTab == i ? AppTokens.cardShadows : null,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        items[i].$1,
                        size: 15,
                        color: activeTab == i
                            ? AppColors.navyPrimary
                            : AppColors.onSurfaceVariant,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          items[i].$2,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: activeTab == i
                                ? FontWeight.w700
                                : FontWeight.w600,
                            color: activeTab == i
                                ? AppColors.navyPrimary
                                : AppColors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RecoverPasswordTab extends ConsumerStatefulWidget {
  const _RecoverPasswordTab({super.key, required this.onBackToLogin});

  final VoidCallback onBackToLogin;

  @override
  ConsumerState<_RecoverPasswordTab> createState() =>
      _RecoverPasswordTabState();
}

class _RecoverPasswordTabState extends ConsumerState<_RecoverPasswordTab> {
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
    final res = await ref
        .read(authServiceProvider)
        .sendPasswordResetEmail(email: email);
    if (!mounted) return;

    setState(() {
      _sending = false;
      if (res.success) {
        _sentTo = email;
      } else {
        _serverError = res.errorMessage;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_sentTo != null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.emeraldBg,
              borderRadius: BorderRadius.circular(14),
              border:
                  Border.all(color: AppColors.emerald.withValues(alpha: 0.28)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.mark_email_read_rounded,
                        color: AppColors.emerald, size: 22),
                    SizedBox(width: 8),
                    Text(
                      'Đã gửi liên kết khôi phục',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Kiểm tra hộp thư $_sentTo (bao gồm thư mục Spam) và bấm vào liên kết đặt lại mật khẩu trong vòng 30 phút.',
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          AuthPrimaryButton(
            label: 'Về Đăng Nhập',
            onPressed: widget.onBackToLogin,
          ),
        ],
      );
    }

    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Khôi phục mật khẩu',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Nhập email đã đăng ký tài khoản DHHShop, hệ thống sẽ gửi liên kết đặt lại mật khẩu an toàn.',
            style: TextStyle(
              fontSize: 13.5,
              height: 1.5,
              color: kAuthInkMuted,
            ),
          ),
          const SizedBox(height: 20),
          authFieldLabel('Email tài khoản'),
          const SizedBox(height: 8),
          TextFormField(
            controller: _emailController,
            enabled: !_sending,
            keyboardType: TextInputType.emailAddress,
            inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'\s'))],
            onFieldSubmitted: (_) => _submit(),
            decoration: authInputDecoration(
              hint: 'khachhang@dhhshop.vn',
              prefixIcon: const Icon(
                Icons.mail_outline_rounded,
                size: 19,
                color: kAuthInkMuted,
              ),
            ),
            validator: (value) {
              final text = (value ?? '').trim();
              if (text.isEmpty) return 'Vui lòng nhập email';
              if (!text.contains('@') || !text.contains('.')) {
                return 'Email không hợp lệ';
              }
              return null;
            },
          ),
          if (_serverError != null) ...[
            const SizedBox(height: 10),
            AuthErrorBox(message: _serverError!),
          ],
          const SizedBox(height: 18),
          AuthPrimaryButton(
            label: 'Gửi liên kết khôi phục',
            icon: Icons.send_rounded,
            isLoading: _sending,
            onPressed: _submit,
          ),
          const SizedBox(height: 14),
          Center(
            child: AuthSwitchLink(
              prefix: 'Đã nhớ mật khẩu? ',
              actionLabel: 'Đăng nhập ngay',
              onTap: widget.onBackToLogin,
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel({required this.isLogin});

  final bool isLogin;

  @override
  Widget build(BuildContext context) {
    final heading = isLogin
        ? const ['Công Nghệ Đỉnh Cao', 'Trải Nghiệm Hoàn Hảo']
        : const ['Tài Khoản Thành Viên', 'Đặc Quyền Smart Pass'];
    final description = isLogin
        ? 'Hệ thống phân phối thiết bị thông minh, điện thoại cao cấp và phụ kiện chính hãng cập nhật tồn kho realtime.'
        : 'Đăng ký xong bạn lưu được địa chỉ, theo dõi mọi đơn hàng và tra cứu bảo hành điện tử. Không cần CCCD ở bước này.';
    final perks = isLogin
        ? const [
            ('100.000+', 'Khách hàng tin dùng'),
            ('12 - 24T', 'Bảo hành AASP chính hãng'),
            ('⚡ 2 Giờ', 'Giao hỏa tốc nội thành'),
            ('💎 -3.0%', 'Chiết khấu VIP Kim Cương'),
          ]
        : const [
            ('📋 Đơn hàng', 'Xem & theo dõi realtime'),
            ('📍 Sổ địa chỉ', 'Lưu sẵn giao nhanh 2h'),
            ('🛡 AASP Care', 'Tra cứu bảo hành 12–24T'),
            ('💎 -3.0%', 'Chiết khấu VIP theo hạng'),
          ];

    return Container(
      key: const ValueKey('brandPanel'),
      decoration: const BoxDecoration(gradient: _brandGradient),
      child: SafeArea(
        child: LayoutBuilder(
          builder: (_, constraints) => Padding(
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
                    for (final line in heading)
                      Text(
                        line,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          height: 1.22,
                          letterSpacing: -0.7,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    const SizedBox(height: 12),
                    Text(
                      description,
                      style: const TextStyle(
                        color: Color(0xFFDDE1FF),
                        fontSize: 13.5,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Expanded(
                          child: _metricTile(perks[0].$1, perks[0].$2),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _metricTile(perks[1].$1, perks[1].$2),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _metricTile(perks[2].$1, perks[2].$2),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _metricTile(perks[3].$1, perks[3].$2),
                        ),
                      ],
                    ),
                    if (!isLogin) ...[
                      const SizedBox(height: 18),
                      _glassBox(
                        padding: 14,
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.privacy_tip_outlined,
                                  size: 15,
                                  color: Colors.white,
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'Dữ liệu của bạn',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 5),
                            Text(
                              'Email và số điện thoại chỉ dùng để gửi thông báo đơn '
                              'hàng và tra cứu bảo hành. DHHShop không bán dữ liệu '
                              'khách hàng cho bên thứ ba.',
                              style: TextStyle(
                                color: Color(0xFFDDE1FF),
                                fontSize: 12,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _metricTile(String value, String label) => _glassBox(
        padding: 14,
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
                fontSize: 17,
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

  Widget _glassBox({required double padding, required Widget child}) =>
      Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.13),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
        ),
        padding: EdgeInsets.all(padding),
        child: child,
      );
}

class _MobileBrandBanner extends StatelessWidget {
  const _MobileBrandBanner({required this.isLogin});

  final bool isLogin;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: _brandGradient,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'DHHSHOP SMART ECOSYSTEM',
            style: TextStyle(
              color: AppColors.primaryFixed,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.9,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Công Nghệ Đỉnh Cao · Trải Nghiệm Hoàn Hảo',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _chip('12 - 24T Bảo hành AASP'),
              _chip('⚡ Giao hỏa tốc 2h'),
              _chip('💎 -3.0% VIP Kim Cương'),
            ],
          ),
          if (!isLogin) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Dữ liệu của bạn',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Email và số điện thoại chỉ dùng cho đơn hàng và bảo hành chính hãng.',
                    style: TextStyle(
                      color: Color(0xFFDDE1FF),
                      fontSize: 11.5,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _chip(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
}

class _SslSecurityFooter extends StatelessWidget {
  const _SslSecurityFooter();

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
