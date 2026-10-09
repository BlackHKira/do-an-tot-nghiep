// lib/features/shell/web_footer.dart
// Footer storefront web â€” prototype Â§3.1 / Â§12.15.
// 4 cá»™t trÃªn ná»n #0f172a, mini-map vuÃ´ng, dÃ²ng copyright.
//
// Cá»‘ Ã½ KHÃ”NG in sá»‘ tÃ i khoáº£n ngÃ¢n hÃ ng á»Ÿ Ä‘Ã¢y (xem web_top_bar.dart).

import 'package:flutter/material.dart';

class WebFooter extends StatelessWidget {
  const WebFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final twoCol = width < 1000;

    return Container(
      color: const Color(0xFF0F172A),
      margin: const EdgeInsets.only(top: 26),
      padding: const EdgeInsets.only(top: 28),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
            child: LayoutBuilder(
              builder: (context, constraints) {
                // 1.4fr / 1fr / 1fr / 1.2fr; mÃ n <1000px xuá»‘ng 2 cá»™t.
                final columns = twoCol
                    ? const [1.0, 1.0, 1.0, 1.0]
                    : const [1.4, 1.0, 1.0, 1.2];
                final rows = twoCol ? 2 : 1;

                return GridView.count(
                  crossAxisCount: rows == 2 ? 2 : 4,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 26,
                  crossAxisSpacing: 26,
                  childAspectRatio: twoCol ? 2.6 : 1.05,
                  children: [
                    _AboutColumn(flex: columns[0].toInt()),
                    _LinkColumn(
                      title: 'Vá» DHHShop',
                      flex: columns[1].toInt(),
                      links: const [
                        'Giá»›i thiá»‡u',
                        'Lá»‹ch sá»­ phÃ¡t triá»ƒn',
                        'Tuyá»ƒn dá»¥ng',
                        'LiÃªn há»‡',
                      ],
                    ),
                    _LinkColumn(
                      title: 'Há»— trá»£ khÃ¡ch hÃ ng',
                      flex: columns[2].toInt(),
                      links: const [
                        'ChÃ­nh sÃ¡ch báº£o hÃ nh',
                        'Äá»•i tráº£ 7 ngÃ y',
                        'HÆ°á»›ng dáº«n thanh toÃ¡n',
                        'Tra cá»©u Ä‘Æ¡n hÃ ng',
                      ],
                    ),
                    _StoreInfoColumn(flex: columns[3].toInt()),
                  ],
                );
              },
            ),
          ),
          Container(
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: Color(0xFF1E293B)),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 14),
            child: const Row(
              children: [
                Expanded(
                  child: Text(
                    'Â© 2026 DHHShop Â· Äá»“ Ã¡n chuyÃªn ngÃ nh Â· Prototype giao '
                    'diá»‡n, dá»¯ liá»‡u sáº£n pháº©m láº¥y tá»« kho tháº­t',
                    style: TextStyle(fontSize: 12.5, color: Color(0xFF94A3B8)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Cá»™t 1: logo + mÃ´ táº£ ngáº¯n (khÃ´ng cÃ³ tiÃªu Ä‘á» h4).
class _AboutColumn extends StatelessWidget {
  const _AboutColumn({required this.flex});

  final int flex;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: const TextSpan(
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: -0.6,
            ),
            children: [
              TextSpan(text: 'DHH'),
              TextSpan(
                text: 'Shop',
                style: TextStyle(color: Color(0xFF1D4ED8)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 9),
        const Text(
          'Cá»­a hÃ ng Ä‘iá»‡n tá»­ gia Ä‘Ã¬nh, 100 sáº£n pháº©m tháº­t vá»›i giÃ¡ vÃ  tá»“n kho '
          'cáº­p nháº­t tá»« kho.',
          style: TextStyle(
            fontSize: 14,
            height: 1.6,
            color: Color(0xFFCBD5E1),
          ),
        ),
      ],
    );
  }
}

/// Cá»™t 2/3: tiÃªu Ä‘á» + danh sÃ¡ch link.
class _LinkColumn extends StatelessWidget {
  const _LinkColumn({
    required this.title,
    required this.links,
    required this.flex,
  });

  final String title;
  final List<String> links;
  final int flex;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 9),
        for (final link in links)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: () {},
                child: Text(
                  link,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFFCBD5E1),
                    height: 1.5,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Cá»™t 4: thÃ´ng tin cá»­a hÃ ng + mini-map vuÃ´ng + link Google Maps.
class _StoreInfoColumn extends StatelessWidget {
  const _StoreInfoColumn({required this.flex});

  final int flex;

  static const _address = '83â€“85 ThÃ¡i HÃ , Äá»‘ng Äa, HÃ  Ná»™i';

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'ThÃ´ng tin cá»­a hÃ ng',
          style: TextStyle(
            color: Colors.white,
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 9),
        const _StoreLine(text: _address),
        const _StoreLine(text: '088 697 6868'),
        const _StoreLine(text: '08:00 â€“ 20:00 Â· Cáº£ 7 ngÃ y'),
        const Padding(
          padding: EdgeInsets.only(top: 7),
          child: Text(
            'ðŸ›¡ HÃ ng chÃ­nh hÃ£ng Â· tem báº£o hÃ nh',
            style: TextStyle(fontSize: 14, color: Color(0xFFCBD5E1)),
          ),
        ),
        const SizedBox(height: 12),
        const _StoreMap(),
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
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Text(
        text,
        style: const TextStyle(fontSize: 14, height: 1.5, color: Color(0xFFCBD5E1)),
      ),
    );
  }
}

/// Mini-map vuÃ´ng váº½ tÄ©nh báº±ng CustomPainter â€” khÃ´ng gá»i Google Maps API
/// (prototype ghi rÃµ Ä‘Ã¢y lÃ  sÆ¡ Ä‘á»“ minh hoáº¡, sáº£n pháº©m tháº­t má»›i nhÃºng API).
class _StoreMap extends StatelessWidget {
  const _StoreMap();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'ðŸ“ Vá»‹ trÃ­ cá»­a hÃ ng',
          style: TextStyle(
            color: Colors.white,
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        AspectRatio(
          aspectRatio: 1,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: CustomPaint(
              painter: _StoreMapPainter(),
            ),
          ),
        ),
        const SizedBox(height: 8),
        MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: () {},
            child: const Text(
              'Xem trÃªn Google Maps â†—',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFFF87171),
              ),
            ),
          ),
        ),
        const SizedBox(height: 7),
        const Text(
          'SÆ¡ Ä‘á»“ vá»‹ trÃ­ trong prototype (váº½ tÄ©nh, khÃ´ng gá»i máº¡ng). '
          'Sáº£n pháº©m tháº­t nhÃºng Google Maps API.',
          style: TextStyle(fontSize: 11.5, height: 1.5, color: Color(0xFF94A3B8)),
        ),
      ],
    );
  }
}

/// CÄƒn lá» cho text váº½ trÃªn canvas.
enum _Anchor { start, center, end }

/// Váº½ láº¡i sÆ¡ Ä‘á»“ trong prototype Â§4 (storeMap): ná»n xanh nháº¡t, 8 block nhÃ ,
/// cÃ´ng viÃªn, Ä‘Æ°á»ng ngang/dá»c, pin Ä‘á» vÃ  nhÃ£n DHHShop.
class _StoreMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 300;
    final px = size.height / 300;
    canvas.scale(scale, px);

    // Ná»n
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 300, 300),
      Paint()..color = const Color(0xFFEEF2E1),
    );

    // Block nhÃ  (2 hÃ ng trÃªn/dÆ°á»›i)
    final block = Paint()..color = const Color(0xFFE6E8EB);
    for (final rect in const [
      Rect.fromLTWH(10, 12, 52, 46),
      Rect.fromLTWH(72, 12, 68, 46),
      Rect.fromLTWH(160, 12, 72, 46),
      Rect.fromLTWH(242, 12, 48, 46),
      Rect.fromLTWH(10, 234, 52, 54),
      Rect.fromLTWH(72, 234, 68, 54),
      Rect.fromLTWH(160, 234, 72, 54),
      Rect.fromLTWH(242, 234, 48, 54),
    ]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(3)),
        block,
      );
    }

    // CÃ´ng viÃªn
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(160, 170, 72, 46),
        const Radius.circular(5),
      ),
      Paint()..color = const Color(0xFFC9E7C4),
    );
    _text(canvas, 'CÃ´ng viÃªn', const Offset(196, 197), 8,
        const Color(0xFF5F9C57), anchor: _Anchor.center);

    // ÄÆ°á»ng: viá»n xÃ¡m + ná»n tráº¯ng lá»“p trong
    for (final r in const [
      Rect.fromLTWH(0, 140, 300, 20),
      Rect.fromLTWH(140, 0, 20, 300),
      Rect.fromLTWH(0, 58, 300, 10),
      Rect.fromLTWH(0, 224, 300, 10),
      Rect.fromLTWH(62, 0, 10, 300),
      Rect.fromLTWH(232, 0, 10, 300),
    ]) {
      canvas.drawRect(r, Paint()..color = const Color(0xFFDADCE0));
      canvas.drawRect(
        r.deflate(2),
        Paint()..color = Colors.white,
      );
    }

    // NhÃ£n Ä‘Æ°á»ng
    _text(canvas, 'Nguyá»…n ChÃ­ Thanh', const Offset(10, 65), 7,
        const Color(0xFF5F6368));
    _text(canvas, 'TÃ¢y SÆ¡n', const Offset(290, 65), 7,
        const Color(0xFF5F6368), anchor: _Anchor.end);
    _text(canvas, 'ThÃ¡i HÃ ', const Offset(10, 153), 7,
        const Color(0xFF5F6368));
    _text(canvas, 'Äá»‘ng Äa', const Offset(10, 231), 7,
        const Color(0xFF5F6368));

    // Pin Ä‘á»
    canvas.save();
    canvas.translate(150, 108);
    canvas.scale(0.62);
    final pin = Path()
      ..moveTo(0, 0)
      ..cubicTo(-14, 0, -25, 11, -25, 25)
      ..cubicTo(-25, 44, 0, 67, 0, 67)
      ..cubicTo(0, 67, 25, 44, 25, 25)
      ..cubicTo(25, 11, 14, 0, 0, 0);
    canvas.drawPath(
      pin,
      Paint()
        ..color = const Color(0xFFEA4335)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      pin,
      Paint()
        ..color = const Color(0xFFB3271D)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas.drawCircle(
      const Offset(0, 25),
      9,
      Paint()..color = Colors.white,
    );
    canvas.restore();

    // NhÃ£n cá»­a hÃ ng
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(170, 102, 76, 19),
        const Radius.circular(5),
      ),
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(170, 102, 76, 19),
        const Radius.circular(5),
      ),
      Paint()
        ..color = const Color(0xFFD0D3D7)
        ..style = PaintingStyle.stroke,
    );
    _text(canvas, 'DHHShop', const Offset(208, 115), 9, const Color(0xFF1F2328),
        anchor: _Anchor.center, bold: true);
  }

  void _text(
    Canvas canvas,
    String text,
    Offset offset,
    double fontSize,
    Color color, {
    _Anchor anchor = _Anchor.start,
    bool bold = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: switch (anchor) {
        _Anchor.center => TextAlign.center,
        _Anchor.end => TextAlign.right,
        _Anchor.start => TextAlign.left,
      },
    )..layout();
    painter.paint(canvas, offset.translate(0, -fontSize * 0.8));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

