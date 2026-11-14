// lib/features/shell/web_top_bar.dart
// Dải trên cùng của storefront web — prototype §3.1 / webHead.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/firebase_providers.dart';
import '../../core/theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/user_profile.dart';
import '../catalog/catalog_providers.dart';

/// Màu nền dải trên — dùng lại trong test hoặc màn khác.
const webTopBarColor = AppColors.ink1;

const _kPolicyLinks = <(String, String)>[
  ('Bán hàng trực tuyến', '/category'),
  ('Chính sách bảo hành', '/info/warranty'),
  ('Đổi trả 7 ngày', '/info/return7'),
  ('Hướng dẫn thanh toán', '/info/payguide'),
  ('Tra cứu đơn hàng', '/info/track'),
  ('Liên hệ', '/info/contact'),
];

class WebTopBar extends ConsumerWidget {
  const WebTopBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;
    final profile =
        user != null ? ref.watch(userProfileProvider(user.uid)).value : null;
    final isStaff =
        profile?.role == UserRole.seller || profile?.role == UserRole.admin;

    return Container(
      color: webTopBarColor,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 7),
      child: Row(
        children: [
          Expanded(
            child: Wrap(
              alignment: WrapAlignment.start,
              spacing: 17,
              runSpacing: 4,
              children: [
                for (final (label, route) in _kPolicyLinks)
                  _TopLink(label: label, onTap: () => context.go(route)),
              ],
            ),
          ),
          const SizedBox(width: 24),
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
              if (user != null)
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
    final confirmed = await AppFeedback.confirmDialog(
      context,
      title: 'Đăng xuất tài khoản',
      message: 'Bạn có chắc chắn muốn đăng xuất khỏi tài khoản không?',
      confirmLabel: 'Đăng xuất',
      isDestructive: true,
    );
    if (confirmed) {
      await ref.read(firebaseAuthProvider).signOut();
      if (context.mounted) context.go('/login');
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
              color: emphasize ? Colors.white : AppColors.line2,
              fontSize: 12.5,
              fontWeight: emphasize ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}
