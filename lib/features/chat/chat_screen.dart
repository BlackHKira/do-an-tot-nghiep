// lib/features/chat/chat_screen.dart
// Màn chatbot toàn trang (/chat) — phong cách Stitch Tech Commerce Minimal.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../catalog/catalog_providers.dart';
import 'chat_panel.dart';

class ChatScreen extends ConsumerWidget {
  const ChatScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final size = MediaQuery.sizeOf(context);
    final isDesktop = size.width >= 900;
    final store = ref.watch(storeSettingsProvider).value;
    final storeName =
        (store?.name.trim().isNotEmpty == true) ? store!.name.trim() : 'DHHShop';

    return ColoredBox(
      color: AppColors.canvas,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              isDesktop ? 24 : 8,
              isDesktop ? 16 : 6,
              isDesktop ? 24 : 8,
              isDesktop ? 20 : 8,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isDesktop) ...[
                  _ChatBreadcrumbBar(storeName: storeName),
                  const SizedBox(height: 12),
                ],
                Expanded(
                  child: Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.line),
                      boxShadow: AppTokens.cardShadows,
                    ),
                    child: ChatPanel(
                      isFullPage: true,
                      onClose: () =>
                          context.canPop() ? context.pop() : context.go('/'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChatBreadcrumbBar extends StatelessWidget {
  const _ChatBreadcrumbBar({required this.storeName});

  final String storeName;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        InkWell(
          onTap: () => GoRouter.maybeOf(context)?.go('/'),
          borderRadius: BorderRadius.circular(6),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4, vertical: 3),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.home_outlined,
                  size: 15,
                  color: AppColors.onSurfaceVariant,
                ),
                SizedBox(width: 4),
                Text(
                  'Trang chủ',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 6),
          child: Icon(
            Icons.chevron_right_rounded,
            size: 16,
            color: AppColors.ink4,
          ),
        ),
        const Text(
          'AI Shopping Assistant (UC-09)',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: AppColors.onSurface,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: AppColors.primaryFixed,
            borderRadius: BorderRadius.circular(999),
          ),
          child: const Text(
            'RAG Engine v4.2',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: AppColors.navyPrimary,
            ),
          ),
        ),
        const Spacer(),
        _statusPill(
          icon: Icons.circle,
          iconColor: AppColors.navyPrimary,
          iconSize: 7,
          label: 'Firestore Realtime Sync',
        ),
        const SizedBox(width: 8),
        _statusPill(
          icon: Icons.storefront_outlined,
          iconColor: AppColors.onSurfaceVariant,
          iconSize: 13,
          label: 'Kho: $storeName',
        ),
      ],
    );
  }

  Widget _statusPill({
    required IconData icon,
    required Color iconColor,
    required double iconSize,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: iconSize, color: iconColor),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
