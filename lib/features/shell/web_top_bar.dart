// lib/features/shell/web_top_bar.dart
// Dải trên cùng của storefront web — prototype §3.1 / webHead.
// Nền #0f172a, 6 link chính sách, bên phải là Tài khoản / Đăng nhập.
//
// Lưu ý: KHÔNG in số tài khoản ngân hàng ở đây — chỉ màn QR, chứng từ
// thanh toán và trang cấu hình cửa hàng (nguyên tắc 3 điểm, prototype §10).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/firebase_providers.dart';
import '../../models/user_profile.dart';
import '../catalog/catalog_providers.dart';

class WebTopBar extends ConsumerWidget {
  const WebTopBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;
    final isLoggedIn = user != null;
    final profile = user != null ? ref.watch(userProfileProvider(user.uid)).value : null;
    final isStaff = profile?.role == UserRole.seller || profile?.role == UserRole.admin;

    return Container(
      color: const Color(0xFF0F172A),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 7),
      child: Row(
        children: [
          // 6 link chính sách: `Expanded` + `Wrap` bên trong để khi khung hẹp
          // chúng tự xuống dòng mà nhóm tài khoản vẫn sát mép phải.
          Expanded(
            child: Wrap(
              alignment: WrapAlignment.start,
              spacing: 17,
              runSpacing: 4,
              children: [
                _TopLink(
                  label: 'Bán hàng trực tuyến',
                  onTap: () => context.go('/category'),
                ),
                _TopLink(
                  label: 'Chính sách bảo hành',
                  onTap: () => context.go('/info/warranty'),
                ),
                _TopLink(
                  label: 'Đổi trả 7 ngày',
                  onTap: () => context.go('/info/return7'),
                ),
                _TopLink(
                  label: 'Hướng dẫn thanh toán',
                  onTap: () => context.go('/info/payguide'),
                ),
                _TopLink(
                  label: 'Tra cứu đơn hàng',
                  onTap: () => context.go('/info/track'),
                ),
                _TopLink(
                  label: 'Liên hệ',
                  onTap: () => context.go('/info/contact'),
                ),
              ],
            ),
          ),
          const SizedBox(width: 24),
          // Nhóm tài khoản — tương đương `margin-left:auto` của prototype
          // (shell.html:61). Trước đây cả 8 link nằm chung một `Wrap` canh
          // giữa nên nhóm này bị dính giữa dải, cách "Liên hệ" đúng 17px.
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 17,
            children: [
              if (isStaff)
                _TopLink(
                  label: 'Kênh Người Bán',
                  emphasize: true,
                  onTap: () => context.go(
                    profile?.role == UserRole.admin
                        ? '/admin/dashboard'
                        : '/seller/dashboard',
                  ),
                ),
              _TopLink(
                label: 'Tài khoản',
                emphasize: true,
                onTap: () => context.push('/account'),
              ),
              if (isLoggedIn)
                _TopLink(
                  label: 'Đăng xuất',
                  onTap: () => _handleSignOut(context, ref),
                )
              else
                _TopLink(
                  label: 'Đăng nhập',
                  emphasize: true,
                  onTap: () => context.push('/login'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _handleSignOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Đăng xuất tài khoản'),
        content: const Text('Bạn có chắc chắn muốn đăng xuất khỏi tài khoản không?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Huỷ'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFB91C1C),
              foregroundColor: Colors.white,
            ),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(firebaseAuthProvider).signOut();
      if (context.mounted) {
        context.go('/login');
      }
    }
  }
}

class _TopLink extends StatelessWidget {
  const _TopLink({
    required this.label,
    required this.onTap,
    this.emphasize = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 4),
          color: Colors.transparent,
          child: Text(
            label,
            style: TextStyle(
              color: emphasize ? Colors.white : const Color(0xFFCBD5E1),
              fontSize: 12.5,
              fontWeight: emphasize ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}

/// Màu nền dải trên — dùng lại khi cần trong test hoặc màn khác.
const webTopBarColor = Color(0xFF0F172A);
