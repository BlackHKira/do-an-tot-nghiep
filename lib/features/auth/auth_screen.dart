// lib/features/auth/auth_screen.dart
// Màn Đăng nhập / Đăng ký — bố cục 2 cột y như prototype web:
// cột trái nền gradient tím, cột phải form trắng. Không có topbar/header/
// footer (prototype cố tình, xem prototype.md §5.1 và §10).
//
// Checklist 2.1: xây dựng màn hình Đăng ký / Đăng nhập bằng Email & Password.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth_providers.dart';
import '../../core/theme.dart';
import 'login_form.dart';
import 'register_form.dart';

/// Gradient dùng cho cột trái của cả 2 bản — prototype §12.6 / CW.login.
const _brandGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF1D4ED8), Color(0xFF7C3AED)],
);

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  @override
  Widget build(BuildContext context) {
    final isLogin = ref.watch(isLoginProvider);
    final width = MediaQuery.sizeOf(context).width;
    // Web bản prototype là 2 cột bằng nhau; màn hẹp thì cột gradient
    // co thành banner trên cùng, form phủ hết.
    final twoColumn = width >= 900;

    // Trang đăng nhập/đăng ký luôn nền sáng, không theo chế độ tối của hệ
    // thống: prototype CW.login/CW.reg đặt form trên nền trắng, và cả hai
    // form đã hardcode màu chữ/viền theo nền sáng nên ép `AppTokens.light()`
    // ở đây là đủ để chúng hiển thị đúng ở cả light lẫn dark.
    return Theme(
      data: AppTokens.light(),
      child: Scaffold(
        body: Row(
          // `stretch`: cột trái phải phủ hết chiều cao. Row mặc định `center`
          // nên trước đây gradient dừng lên trên, hở dải nền ở đáy.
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

/// Cột trái: logo + tiêu đề 2 dòng + mô tả + 4 ô lợi ích.
/// Bản đăng ký thêm dải "Dữ liệu của bạn" (prototype CW.reg).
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

    // Nội dung dựng ở bề rộng thiết kế cố định rồi `FittedBox` co lại khi
    // chiều cao không đủ — nhờ đó nội dung luôn nằm trọn trong khung nhìn,
    // không phải cuộn và không bị cắt. Trước đây là `SingleChildScrollView`:
    // không tràn, nhưng phần dưới bị khuất nên phải cuộn mới đọc hết.
    return Container(
      key: const ValueKey('brandPanel'),
      decoration: const BoxDecoration(gradient: _brandGradient),
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            const gutter = EdgeInsets.symmetric(horizontal: 44, vertical: 40);
            return Padding(
              padding: gutter,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  // `LayoutBuilder` đã nằm BÊN TRONG `Padding(gutter)` ở trên,
                  // nên `constraints.maxWidth` ĐÃ trừ sẵn `gutter.horizontal`.
                  // Trừ thêm `gutter.horizontal` nữa là hẹp hơn 88px so với khả
                  // dụng, chữ bị co lại oan ở khung hẹp. Chỉ cần dùng nguyên.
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
                              style: TextStyle(color: Color(0xFFBFDBFE)),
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
                              _PerkBox(icon: perk.$1, label: perk.$2),
                          ],
                        ),
                      ),
                      if (!isLogin) ...[
                        const SizedBox(height: 26),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 330),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            padding: const EdgeInsets.all(13),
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
            );
          },
        ),
      ),
    );
  }
}

/// Một ô lợi ích trong lưới 2x2 bên cột trái.
class _PerkBox extends StatelessWidget {
  const _PerkBox({required this.icon, required this.label});

  final String icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(11),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(icon, style: const TextStyle(fontSize: 22)),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
