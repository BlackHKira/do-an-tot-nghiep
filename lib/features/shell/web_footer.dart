// lib/features/shell/web_footer.dart
// Footer storefront web — prototype §3.1 / §12.15 (4 cột responsive + copyright).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../catalog/catalog_providers.dart';

class WebFooter extends ConsumerWidget {
  const WebFooter({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(storeSettingsProvider).value;
    final width = MediaQuery.sizeOf(context).width;
    final oneCol = width < 560;
    final twoCol = !oneCol && width < 1000;

    return Container(
      color: AppColors.ink1,
      margin: const EdgeInsets.only(top: 12),
      padding: EdgeInsets.only(top: oneCol ? 12 : 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              oneCol ? 16 : 22,
              0,
              oneCol ? 16 : 22,
              oneCol ? 10 : 14,
            ),
            child: _columns(twoCol, oneCol),
          ),
          Container(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Color(0xFF1E293B))),
            ),
            padding: EdgeInsets.symmetric(
              horizontal: oneCol ? 16 : 22,
              vertical: oneCol ? 8 : 10,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    store?.copyright.isNotEmpty == true
                        ? store!.copyright
                        : '© 2026 ${store?.name.isNotEmpty == true ? store!.name : 'DHHShop'}',
                    style: const TextStyle(fontSize: 12, color: AppColors.ink4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _columns(bool twoCol, bool oneCol) {
    final weights =
        twoCol ? const [1.0, 1.0, 1.0, 1.0] : const [1.4, 1.0, 1.0, 1.2];
    final cells = <Widget>[
      const _AboutColumn(),
      _LinkColumn(
        title: 'Về DHHShop',
        compact: oneCol,
        links: const [
          ('Giới thiệu', '/info/about'),
          ('Tuyển dụng', '/info/careers'),
          ('Liên hệ', '/info/contact'),
        ],
      ),
      _LinkColumn(
        title: 'Hỗ trợ khách hàng',
        compact: oneCol,
        links: const [
          ('Chính sách bảo hành', '/info/warranty'),
          ('Đổi trả 7 ngày', '/info/return7'),
          ('Hướng dẫn thanh toán', '/info/payguide'),
          ('Tra cứu đơn hàng', '/info/track'),
        ],
      ),
      const StoreInfoColumn(),
    ];

    if (oneCol) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < cells.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            cells[i],
          ],
        ],
      );
    }

    Widget row(List<Widget> part, List<double> w) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < part.length; i++) ...[
              if (i > 0) const SizedBox(width: 20),
              Expanded(flex: (w[i] * 10).round(), child: part[i]),
            ],
          ],
        );

    if (!twoCol) return row(cells, weights);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        row(cells.sublist(0, 2), weights.sublist(0, 2)),
        const SizedBox(height: 16),
        row(cells.sublist(2, 4), weights.sublist(2, 4)),
      ],
    );
  }
}

class _AboutColumn extends ConsumerWidget {
  const _AboutColumn();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(storeSettingsProvider).value;
    final name = store?.name ?? '';
    final prefix = name.isEmpty ? 'DHH' : (name.length > 3 ? name.substring(0, 3) : name);
    final suffix = name.isEmpty ? 'Shop' : (name.length > 3 ? name.substring(3) : '');
    final desc = store?.footerDescription.isNotEmpty == true
        ? store!.footerDescription
        : (store != null && store.hasInfo
            ? ''
            : 'Cửa hàng điện tử gia đình, sản phẩm chính hãng.');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: -0.5,
            ),
            children: [
              TextSpan(text: prefix),
              TextSpan(
                text: suffix,
                style: const TextStyle(color: AppColors.brand600),
              ),
            ],
          ),
        ),
        if (desc.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            desc,
            style: const TextStyle(
              fontSize: 13,
              height: 1.45,
              color: AppColors.line2,
            ),
          ),
        ],
      ],
    );
  }
}

class _LinkColumn extends StatelessWidget {
  const _LinkColumn({
    required this.title,
    required this.links,
    this.compact = false,
  });

  final String title;
  final List<(String, String)> links;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final linkWidgets = [
      for (final (label, route) in links)
        Padding(
          padding: EdgeInsets.symmetric(vertical: compact ? 1 : 2),
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: () => context.go(route),
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.line2,
                  height: 1.35,
                ),
              ),
            ),
          ),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: compact ? 4 : 6),
        if (compact)
          Wrap(
            spacing: 14,
            runSpacing: 2,
            children: linkWidgets,
          )
        else
          ...linkWidgets,
      ],
    );
  }
}

/// Cột 4: thông tin cửa hàng (đọc từ `settings/store`) + khung chờ bản đồ.
class StoreInfoColumn extends ConsumerWidget {
  const StoreInfoColumn({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(storeSettingsProvider).value;
    final compact = MediaQuery.sizeOf(context).width < 560;
    final badgeText = store != null
        ? store.footerBadge
        : '🛡 Hàng chính hãng · tem bảo hành';
    final infoLines = [
      for (final line in [store?.address, store?.phone, store?.openingHours])
        if (line != null && line.isNotEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: compact ? 1 : 2),
            child: Text(
              line,
              style: const TextStyle(
                fontSize: 13,
                height: 1.35,
                color: AppColors.line2,
              ),
            ),
          ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Thông tin cửa hàng',
          style: TextStyle(
            color: Colors.white,
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: compact ? 4 : 6),
        if (compact)
          Wrap(
            spacing: 14,
            runSpacing: 2,
            children: infoLines,
          )
        else
          ...infoLines,
        if (badgeText.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(
              badgeText,
              style: const TextStyle(fontSize: 12.5, color: AppColors.line2),
            ),
          ),
        if (store?.showMap ?? true) ...[
          const SizedBox(height: 6),
          _StoreMapPlaceholder(note: store?.mapNote),
        ],
      ],
    );
  }
}

class _StoreMapPlaceholder extends StatelessWidget {
  const _StoreMapPlaceholder({this.note});

  final String? note;

  @override
  Widget build(BuildContext context) {
    final caption = note ?? 'Bản đồ sẽ được cập nhật.';
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        border: Border.all(color: const Color(0xFF334155)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '📍 Vị trí cửa hàng',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (caption.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                caption,
                style: const TextStyle(
                  fontSize: 11,
                  height: 1.25,
                  color: AppColors.ink4,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
