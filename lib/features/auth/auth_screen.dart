// lib/features/auth/auth_screen.dart
// Màn Đăng nhập / Đăng ký — 2 cột web (cột trái gradient, cột phải form trắng).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth_providers.dart';
import '../../core/theme.dart';
import 'login_form.dart';
import 'register_form.dart';

const _brandGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [AppColors.brand600, Color(0xFF7C3AED)],
);

class AuthScreen extends ConsumerWidget {
  const AuthScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLogin = ref.watch(isLoginProvider);
    final twoColumn = MediaQuery.sizeOf(context).width >= 900;

    return Theme(
      data: AppTokens.light(),
      child: Scaffold(
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (twoColumn) Expanded(child: _BrandPanel(isLogin: isLogin)),
            Expanded(
              child: SafeArea(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: twoColumn ? 44 : 24,
                    vertical: twoColumn ? 52 : 32,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 470),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 400),
                        switchInCurve: Curves.easeInOut,
                        switchOutCurve: Curves.easeInOut,
                        child: isLogin
                            ? const LoginForm()
                            : const RegisterForm(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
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
        ? const ['Mua điện tử', 'an tâm hơn']
        : const ['Tài khoản khách', 'miễn phí'];
    final description = isLogin
        ? '100 sản phẩm thật · giá và tồn kho cập nhật từ kho · '
            'bảo hành chính hãng 12 tháng · đổi trả 7 ngày.'
        : 'Đăng ký xong bạn lưu được địa chỉ, xem mọi đơn hàng và '
            'tra cứu bảo hành. Không cần CCCD ở bước này.';
    final perks = isLogin
        ? const [
            ('🚚', 'Giao 24h'),
            ('💵', 'COD'),
            ('🛡', 'Bảo hành 12 tháng'),
            ('↩', 'Đổi trả 7 ngày'),
          ]
        : const [
            ('📋', 'Xem mọi đơn hàng'),
            ('📍', 'Lưu sẵn địa chỉ'),
            ('🔔', 'Biết hàng khi nào tới'),
            ('↩', 'Đổi trả 7 ngày'),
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
              alignment: Alignment.centerLeft,
              child: SizedBox(
                width: constraints.maxWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RichText(
                      text: const TextSpan(
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 31,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                        ),
                        children: [
                          TextSpan(text: 'DHH'),
                          TextSpan(
                            text: 'Shop',
                            style: TextStyle(color: AppColors.brand200),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    for (final line in heading)
                      Text(
                        line,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 27,
                          height: 1.25,
                          letterSpacing: -0.6,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    const SizedBox(height: 11),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 330),
                      child: Text(
                        description,
                        style: const TextStyle(
                          color: Color(0xFFE0E7FF),
                          fontSize: 14,
                          height: 1.7,
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 330),
                      child: GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        children: [
                          for (final perk in perks)
                            _glassBox(
                              padding: 12,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(perk.$1,
                                      style: const TextStyle(fontSize: 22)),
                                  const SizedBox(height: 6),
                                  Text(
                                    perk.$2,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (!isLogin) ...[
                      const SizedBox(height: 26),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 330),
                        child: _glassBox(
                          padding: 13,
                          child: const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Dữ liệu của bạn',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(height: 5),
                              Text(
                                'Email và số điện thoại chỉ dùng để gửi thông báo đơn '
                                'hàng và tra cứu bảo hành. DHHShop không bán dữ liệu '
                                'khách hàng cho bên thứ ba.',
                                style: TextStyle(
                                  color: Color(0xFFE0E7FF),
                                  fontSize: 12.5,
                                  height: 1.6,
                                ),
                              ),
                            ],
                          ),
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

  Widget _glassBox({required double padding, required Widget child}) =>
      Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(11),
        ),
        padding: EdgeInsets.all(padding),
        child: child,
      );
}
