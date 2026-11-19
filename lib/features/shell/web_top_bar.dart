// lib/features/shell/web_top_bar.dart
// Dải tiện ích trên cùng của storefront web — Stitch Tech Commerce Minimal (#F2F3FF).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/firebase_providers.dart';
import '../../core/theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/user_profile.dart';
import '../catalog/catalog_providers.dart';

/// Màu nền dải trên — dùng lại trong test hoặc màn khác.
const webTopBarColor = AppColors.surfaceLow;

const _kDefaultHotline = '1900 6868';

class WebTopBar extends ConsumerWidget {
  const WebTopBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;
    final profile =
        user != null ? ref.watch(userProfileProvider(user.uid)).value : null;
    final store = ref.watch(storeSettingsProvider).value;
    final isStaff =
        profile?.role == UserRole.seller || profile?.role == UserRole.admin;
    final hotline =
        store?.phone.isNotEmpty == true ? store!.phone : _kDefaultHotline;

    final promoLeft = Text.rich(
      TextSpan(
        style: const TextStyle(
          fontSize: 12,
          color: AppColors.onSurfaceVariant,
          fontWeight: FontWeight.w500,
        ),
        children: [
          const TextSpan(text: 'Hotline hỗ trợ: '),
          TextSpan(
            text: hotline,
            style: const TextStyle(
              color: AppColors.flame,
              fontWeight: FontWeight.w700,
            ),
          ),
          const TextSpan(
            text: '  |  ',
            style: TextStyle(color: AppColors.outlineVariant),
          ),
          const TextSpan(text: 'Miễn phí giao hàng đơn từ 500k'),
        ],
      ),
    );

    final rightLinks = <Widget>[
      _TopIconLink(
        icon: Icons.local_shipping_outlined,
        label: 'Tra cứu đơn hàng',
        onTap: () => context.go('/info/track'),
      ),
      _TopIconLink(
        icon: Icons.verified_user_outlined,
        label: 'Chính sách bảo hành',
        onTap: () => context.go('/info/warranty'),
      ),
      _TopIconLink(
        icon: Icons.storefront_outlined,
        label: 'Hệ thống cửa hàng',
        onTap: () => context.go('/info/contact'),
      ),
      if (isStaff)
        _TopIconLink(
          icon: Icons.dashboard_outlined,
          label: 'Kênh Người Bán',
          emphasize: true,
          onTap: () => context.go(
            profile?.role == UserRole.admin
                ? '/admin/dashboard'
                : '/seller/dashboard',
          ),
        ),
      _TopIconLink(
        icon: Icons.person_outline_rounded,
        label: 'Tài khoản',
        emphasize: true,
        onTap: () => context.push('/account'),
      ),
      if (user != null)
        _TopIconLink(
          icon: Icons.logout_rounded,
          label: 'Đăng xuất',
          color: AppColors.crimson,
          emphasize: true,
          onTap: () => _handleSignOut(context, ref),
        )
      else
        _TopIconLink(
          icon: Icons.login_rounded,
          label: 'Đăng nhập / Đăng ký',
          emphasize: true,
          onTap: () => context.push('/login'),
        ),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: webTopBarColor,
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 7),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 1200;
          if (isWide) {
            return Row(
              children: [
                Expanded(child: promoLeft),
                const SizedBox(width: 16),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < rightLinks.length; i++) ...[
                      if (i > 0) const SizedBox(width: 14),
                      rightLinks[i],
                    ],
                  ],
                ),
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              promoLeft,
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerRight,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 14,
                  runSpacing: 4,
                  children: rightLinks,
                ),
              ),
            ],
          );
        },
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

class _TopIconLink extends StatelessWidget {
  const _TopIconLink({
    required this.icon,
    required this.label,
    required this.onTap,
    this.emphasize = false,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool emphasize;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final resolvedColor = color ??
        (emphasize ? AppColors.navyPrimary : AppColors.onSurfaceVariant);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: resolvedColor),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  color: resolvedColor,
                  fontSize: 12,
                  fontWeight: emphasize ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
