// lib/features/shell/web_footer.dart
// Footer storefront web — prototype §3.1 / §12.15.
// Nền #0f172a, 4 cột trên cùng dòng copyright.
//
// Footer **không** thuộc CustomerShell: nó nằm cuối nội dung của từng màn,
// nên cuộn tới mới thấy — giống web thật. Gắn nó vào shell sẽ khiến nó bị
// ghim đáy khung nhìn và mỗi màn đã tự có footer lại hiện hai cái.
// Màn nào quên gắn thì màn đó không có footer — xem `category_screen.dart`.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../catalog/catalog_providers.dart';

class WebFooter extends ConsumerWidget {
  const WebFooter({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(storeSettingsProvider).value;
    final width = MediaQuery.sizeOf(context).width;
    // Rất hẹp thì 4 khối xếp dọc hẳn, không chia 2×2: ở 400px mỗi cột 2×
    // chỉ còn ~180px, chữ link vỡ dòng liên tục. 560–1000px mới chia 2×2.
    final oneCol = width < 560;
    final twoCol = !oneCol && width < 1000;

    return Container(
      color: const Color(0xFF0F172A),
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 14),
            child: _columns(twoCol, oneCol),
          ),
          Container(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Color(0xFF1E293B))),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    store?.copyright.isNotEmpty == true
                        ? store!.copyright
                        : '© 2026 ${store?.name.isNotEmpty == true ? store!.name : 'DHHShop'}',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 4 cột — bề rộng giữ tỉ lệ 1.4 / 1 / 1 / 1.2 như prototype.
  ///
  /// Trước đây là `GridView.count` + `childAspectRatio`: mỗi cột bị ép cao đúng
  /// công thức, trong khi cột "Thông tin cửa hàng" có khung chờ bản đồ nên luôn
  /// cao hơn → RenderFlex tràn, hiện sọc vàng đen giữa trang. `Row` + `Expanded`
  /// cho phép mỗi cột cao theo nội dung riêng.
  Widget _columns(bool twoCol, bool oneCol) {
    final weights = twoCol
        ? const [1.0, 1.0, 1.0, 1.0]
        : const [1.4, 1.0, 1.0, 1.2];

    final cells = <Widget>[
      const _AboutColumn(),
      const _LinkColumn(
        title: 'Về DHHShop',
        links: [
          _FooterLink('Giới thiệu', '/info/about'),
          _FooterLink('Tuyển dụng', '/info/careers'),
          _FooterLink('Liên hệ', '/info/contact'),
        ],
      ),
      const _LinkColumn(
        title: 'Hỗ trợ khách hàng',
        links: [
          _FooterLink('Chính sách bảo hành', '/info/warranty'),
          _FooterLink('Đổi trả 7 ngày', '/info/return7'),
          _FooterLink('Hướng dẫn thanh toán', '/info/payguide'),
          _FooterLink('Tra cứu đơn hàng', '/info/track'),
        ],
      ),
      const StoreInfoColumn(),
    ];

    Widget row(List<Widget> part, List<double> w) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < part.length; i++) ...[
            if (i > 0) const SizedBox(width: 20),
            Expanded(flex: (w[i] * 10).round(), child: part[i]),
          ],
        ],
      );
    }

    if (oneCol) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < cells.length; i++) ...[
            if (i > 0) const SizedBox(height: 20),
            cells[i],
          ],
        ],
      );
    }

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

/// Cột 1: logo + mô tả ngắn (không có tiêu đề h4).
class _AboutColumn extends ConsumerWidget {
  const _AboutColumn();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(storeSettingsProvider).value;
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
              TextSpan(
                text: store?.name.isNotEmpty == true
                    ? (store!.name.length > 3 ? store.name.substring(0, 3) : store.name)
                    : 'DHH',
              ),
              TextSpan(
                text: store?.name.isNotEmpty == true
                    ? (store!.name.length > 3 ? store.name.substring(3) : '')
                    : 'Shop',
                style: const TextStyle(color: Color(0xFF1D4ED8)),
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
              color: Color(0xFFCBD5E1),
            ),
          ),
        ],
      ],
    );
  }
}

class _FooterLink {
  const _FooterLink(this.label, this.route);
  final String label;
  final String route;
}

/// Cột 2/3: tiêu đề + danh sách link.
class _LinkColumn extends StatelessWidget {
  const _LinkColumn({
    required this.title,
    required this.links,
  });

  final String title;
  final List<_FooterLink> links;

  @override
  Widget build(BuildContext context) {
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
        const SizedBox(height: 6),
        for (final link in links)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: () => context.go(link.route),
                child: Text(
                  link.label,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFFCBD5E1),
                    height: 1.4,
                  ),
                ),
              ),
            ),
          ),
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

    final badgeText = store != null
        ? store.footerBadge
        : '🛡 Hàng chính hãng · tem bảo hành';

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
        const SizedBox(height: 6),
        for (final line in [
          store?.address,
          store?.phone,
          store?.openingHours,
        ])
          if (line != null && line.isNotEmpty) _StoreLine(text: line),
        if (badgeText.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              badgeText,
              style: const TextStyle(fontSize: 13, color: Color(0xFFCBD5E1)),
            ),
          ),
        if (store?.showMap ?? true) ...[
          const SizedBox(height: 8),
          _StoreMapPlaceholder(note: store?.mapNote),
        ],
      ],
    );
  }
}

class _StoreLine extends StatelessWidget {
  const _StoreLine({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Text(
        text,
        style: const TextStyle(fontSize: 13, height: 1.4, color: Color(0xFFCBD5E1)),
      ),
    );
  }
}

/// Khung vuông chờ bản đồ thật.
class _StoreMapPlaceholder extends StatelessWidget {
  const _StoreMapPlaceholder({this.note});

  final String? note;

  @override
  Widget build(BuildContext context) {
    final caption = note ?? 'Bản đồ sẽ được cập nhật.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '📍 Vị trí cửa hàng',
          style: TextStyle(
            color: Colors.white,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 80, maxWidth: 140),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              border: Border.all(color: const Color(0xFF334155)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const SizedBox(height: 80, width: 140),
          ),
        ),
        if (caption.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            caption,
            style: const TextStyle(fontSize: 11, height: 1.3, color: Color(0xFF94A3B8)),
          ),
        ],
      ],
    );
  }
}

