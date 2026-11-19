// lib/features/shell/web_footer.dart
// Footer storefront web — Stitch Tech Commerce Minimal:
// Dải cam kết #F2F3FF (4 mục) + thân trắng 4 cột + thanh bản quyền.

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
    final trustTwoCol = !oneCol && width < 760;

    final copyrightText = Text(
      store?.copyright.isNotEmpty == true
          ? store!.copyright
          : '© 2026 ${store?.name.isNotEmpty == true ? store!.name : 'DHHShop'}. Bản quyền thuộc DHHShop.',
      style: const TextStyle(
        fontSize: 12,
        color: AppColors.onSurfaceVariant,
      ),
    );

    return Container(
      color: Colors.white,
      margin: const EdgeInsets.only(top: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _TrustStrip(oneCol: oneCol, twoCol: trustTwoCol),
          Padding(
            padding: EdgeInsets.fromLTRB(
              oneCol ? 16 : 24,
              oneCol ? 14 : 18,
              oneCol ? 16 : 24,
              oneCol ? 12 : 16,
            ),
            child: _columns(twoCol, oneCol),
          ),
          Container(
            decoration: const BoxDecoration(
              color: AppColors.surfaceLow,
              border: Border(top: BorderSide(color: AppColors.line)),
            ),
            padding: EdgeInsets.symmetric(
              horizontal: oneCol ? 16 : 24,
              vertical: oneCol ? 9 : 11,
            ),
            child: width >= 1000
                ? Row(
                    children: [
                      Expanded(child: copyrightText),
                      const SizedBox(width: 16),
                      const Flexible(
                        child: Text(
                          'Thiết kế theo tiêu chuẩn thương mại điện tử công nghệ cao cấp.',
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.outline,
                          ),
                        ),
                      ),
                    ],
                  )
                : SizedBox(width: double.infinity, child: copyrightText),
          ),
        ],
      ),
    );
  }

  Widget _columns(bool twoCol, bool oneCol) {
    final weights =
        twoCol ? const [1.0, 1.0, 1.0, 1.0] : const [1.35, 1.0, 1.0, 1.25];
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
            if (i > 0) const SizedBox(height: 14),
            cells[i],
          ],
        ],
      );
    }

    Widget row(List<Widget> part, List<double> w) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < part.length; i++) ...[
              if (i > 0) const SizedBox(width: 24),
              Expanded(flex: (w[i] * 10).round(), child: part[i]),
            ],
          ],
        );

    if (!twoCol) return row(cells, weights);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        row(cells.sublist(0, 2), weights.sublist(0, 2)),
        const SizedBox(height: 14),
        row(cells.sublist(2, 4), weights.sublist(2, 4)),
      ],
    );
  }
}

class _TrustStrip extends StatelessWidget {
  const _TrustStrip({required this.oneCol, required this.twoCol});

  final bool oneCol;
  final bool twoCol;

  static const _items = <({
    IconData icon,
    Color accent,
    Color bg,
    String title,
    String subtitle,
  })>[
    (
      icon: Icons.verified_outlined,
      accent: AppColors.navyPrimary,
      bg: AppColors.primaryFixed,
      title: '100% Chính Hãng',
      subtitle: 'Bảo hành chính hãng 12–24 tháng',
    ),
    (
      icon: Icons.sync_rounded,
      accent: AppColors.flame,
      bg: AppColors.flameSoft,
      title: 'Đổi Mới 7 Ngày',
      subtitle: 'Lỗi nhà sản xuất là đổi mới ngay',
    ),
    (
      icon: Icons.local_shipping_outlined,
      accent: AppColors.navyPrimary,
      bg: AppColors.primaryFixed,
      title: 'Giao Hàng Miễn Phí',
      subtitle: 'Nội thành 2h & đơn từ 500.000₫',
    ),
    (
      icon: Icons.qr_code_2_rounded,
      accent: AppColors.flame,
      bg: AppColors.flameSoft,
      title: 'VietQR EMVCo & COD',
      subtitle: 'Thanh toán an toàn, linh hoạt',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final tiles = [for (final item in _items) _TrustItemTile(item: item)];

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.surfaceLow,
        border: Border.symmetric(
          horizontal: BorderSide(color: AppColors.line),
        ),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: oneCol ? 16 : 24,
        vertical: oneCol ? 10 : 12,
      ),
      child: oneCol
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < tiles.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  tiles[i],
                ],
              ],
            )
          : twoCol
              ? Column(
                  children: [
                    Row(
                      children: [
                        Expanded(child: tiles[0]),
                        const SizedBox(width: 16),
                        Expanded(child: tiles[1]),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: tiles[2]),
                        const SizedBox(width: 16),
                        Expanded(child: tiles[3]),
                      ],
                    ),
                  ],
                )
              : Row(
                  children: [
                    for (var i = 0; i < tiles.length; i++) ...[
                      if (i > 0) const SizedBox(width: 16),
                      Expanded(child: tiles[i]),
                    ],
                  ],
                ),
    );
  }
}

class _TrustItemTile extends StatelessWidget {
  const _TrustItemTile({required this.item});

  final ({
    IconData icon,
    Color accent,
    Color bg,
    String title,
    String subtitle,
  }) item;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: item.bg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(item.icon, size: 20, color: item.accent),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                item.title,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
              Text(
                item.subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AboutColumn extends ConsumerWidget {
  const _AboutColumn();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(storeSettingsProvider).value;
    final name = store?.name.isNotEmpty == true ? store!.name : 'DHHShop';
    final desc = store?.footerDescription.isNotEmpty == true
        ? store!.footerDescription
        : (store != null && store.hasInfo
            ? ''
            : 'Hệ thống phân phối thiết bị công nghệ, điện thoại di động, máy tính xách tay và phụ kiện thông minh chính hãng.');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.navyPrimary, AppColors.brand700],
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.memory_rounded, color: Colors.white, size: 14),
                  SizedBox(width: 4),
                  Text(
                    'DHHSHOP',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                name,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navyPrimary,
                  letterSpacing: -0.4,
                ),
              ),
            ),
          ],
        ),
        if (desc.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            desc,
            style: const TextStyle(
              fontSize: 13,
              height: 1.5,
              color: AppColors.onSurfaceVariant,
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
          padding: EdgeInsets.symmetric(vertical: compact ? 2 : 3),
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: () => context.go(route),
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.onSurfaceVariant,
                  height: 1.4,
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
            color: AppColors.onSurface,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: compact ? 4 : 8),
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

/// Cột 4: thông tin cửa hàng (đọc từ `settings/store`) + chip thanh toán + khung chờ bản đồ.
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
            padding: EdgeInsets.symmetric(vertical: compact ? 1.5 : 2.5),
            child: Text(
              line,
              style: const TextStyle(
                fontSize: 13,
                height: 1.4,
                color: AppColors.onSurfaceVariant,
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
            color: AppColors.onSurface,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: compact ? 4 : 8),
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
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              badgeText,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.navyPrimary,
              ),
            ),
          ),
        if (store?.showMap ?? true) ...[
          const SizedBox(height: 8),
          _StoreMapPlaceholder(note: store?.mapNote),
        ],
        const SizedBox(height: 10),
        const Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _PaymentChip('VietQR'),
            _PaymentChip('EMVCo'),
            _PaymentChip('COD'),
            _PaymentChip('Visa/Mastercard'),
          ],
        ),
      ],
    );
  }
}

class _PaymentChip extends StatelessWidget {
  const _PaymentChip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.line),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.onSurfaceVariant,
        ),
      ),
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
        color: AppColors.surfaceLow,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '📍 Vị trí cửa hàng',
              style: TextStyle(
                color: AppColors.onSurface,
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
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
