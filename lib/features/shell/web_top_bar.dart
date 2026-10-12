// lib/features/shell/web_top_bar.dart
// Dáº£i trÃªn cÃ¹ng cá»§a storefront web â€” prototype Â§3.1 / webHead.
// Ná»n #0f172a, 6 link chÃ­nh sÃ¡ch, bÃªn pháº£i lÃ  TÃ i khoáº£n / ÄÄƒng nháº­p.
//
// LÆ°u Ã½: KHÃ”NG in sá»‘ tÃ i khoáº£n ngÃ¢n hÃ ng á»Ÿ Ä‘Ã¢y â€” chá»‰ mÃ n QR, chá»©ng tá»«
// thanh toÃ¡n vÃ  trang cáº¥u hÃ¬nh cá»­a hÃ ng (nguyÃªn táº¯c 3 Ä‘iá»ƒm, prototype Â§10).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/firebase_providers.dart';

class WebTopBar extends ConsumerWidget {
  const WebTopBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoggedIn = ref.watch(authStateProvider).value != null;

    return Container(
      color: const Color(0xFF0F172A),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 7),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 17,
        runSpacing: 4,
        children: [
          _TopLink(label: 'BÃ¡n hÃ ng trá»±c tuyáº¿n', onTap: () => context.go('/category')),
          _TopLink(label: 'ChÃ­nh sÃ¡ch báº£o hÃ nh', onTap: () {}),
          _TopLink(label: 'Äá»•i tráº£ 7 ngÃ y', onTap: () {}),
          _TopLink(label: 'HÆ°á»›ng dáº«n thanh toÃ¡n', onTap: () {}),
          _TopLink(label: 'Tra cá»©u Ä‘Æ¡n hÃ ng', onTap: () => context.go('/orders')),
          _TopLink(label: 'LiÃªn há»‡', onTap: () {}),
          // NhÃ³m tÃ i khoáº£n, Ä‘áº©y sang pháº£i.
          _TopLink(
            label: 'TÃ i khoáº£n',
            emphasize: true,
            onTap: () => context.push('/account'),
          ),
          if (isLoggedIn)
            _TopLink(
              label: 'ÄÄƒng xuáº¥t',
              onTap: () => ref.read(firebaseAuthProvider).signOut(),
            )
          else
            _TopLink(
              label: 'ÄÄƒng nháº­p',
              emphasize: true,
              onTap: () => context.push('/login'),
            ),
        ],
      ),
    );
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
        onTap: onTap,
        child: Text(
          label,
          style: TextStyle(
            color: emphasize ? Colors.white : const Color(0xFFCBD5E1),
            fontSize: 12.5,
            fontWeight: emphasize ? FontWeight.w700 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}

/// MÃ u ná»n dáº£i trÃªn â€” dÃ¹ng láº¡i khi cáº§n trong test hoáº·c mÃ n khÃ¡c.
const webTopBarColor = Color(0xFF0F172A);

