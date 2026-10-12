// lib/features/shell/web_footer.dart
// Footer storefront web — prototype §3.1 / §12.15.
// 4 cột trên nền #0f172a, mini-map vuông, dòng copyright.
//
// Cố ý KHÔNG in số tài khoản ngân hàng ở đây (xem web_top_bar.dart).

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
                // 1.4fr / 1fr / 1fr / 1.2fr; màn <1000px xuống 2 cột.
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
                      title: 'Về DHHShop',
                      flex: columns[1].toInt(),
                      links: const [
                        'Giới thiệu',
                        'Lịch sử phát triển',
                        'Tuyển dụng',
                        'Liên hệ',
                      ],
                    ),
                    _LinkColumn(
                      title: 'Hỗ trợ khách hàng',
                      flex: columns[2].toInt(),
                      links: const [
                        'Chính sách bảo hành',
                        'Đổi trả 7 ngày',
                        'Hướng dẫn thanh toán',
                        'Tra cứu đơn hàng',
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
                    '© 2026 DHHShop · Đồ án chuyên ngành · Prototype giao '
                    'diện, dữ liệu sản phẩm lấy từ kho thật',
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

/// Cột 1: logo + mô tả ngắn (không có tiêu đề h4).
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
          'Cửa hàng điện tử gia đình, 100 sản phẩm thật với giá và tồn kho '
          'cập nhật từ kho.',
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

/// Cột 2/3: tiêu đề + danh sách link.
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

/// Cột 4: thông tin cửa hàng + mini-map vuông + link Google Maps.
class _StoreInfoColumn extends StatelessWidget {
  const _StoreInfoColumn({required this.flex});

  final int flex;

  static const _address = '83–85 Thái Hà, Đống Đa, Hà Nội';

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Thông tin cửa hàng',
          style: TextStyle(
            color: Colors.white,
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 9),
        const _StoreLine(text: _address),
        const _StoreLine(text: '088 697 6868'),
        const _StoreLine(text: '08:00 – 20:00 · Cả 7 ngày'),
        const Padding(
          padding: EdgeInsets.only(top: 7),
          child: Text(
            '🛡 Hàng chính hãng · tem bảo hành',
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

/// Mini-map vuông vẽ tĩnh bằng CustomPainter — không gọi Google Maps API
/// (prototype ghi rõ đây là sơ đồ minh hoạ, sản phẩm thật mới nhúng API).
class _StoreMap extends StatelessWidget {
  const _StoreMap();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '📍 Vị trí cửa hàng',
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
              'Xem trên Google Maps ↗',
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
          'Sơ đồ vị trí trong prototype (vẽ tĩnh, không gọi mạng). '
          'Sản phẩm thật nhúng Google Maps API.',
          style: TextStyle(fontSize: 11.5, height: 1.5, color: Color(0xFF94A3B8)),
        ),
      ],
    );
  }
}

/// Căn lề cho text vẽ trên canvas.
enum _Anchor { start, center, end }

/// Vẽ lại sơ đồ trong prototype §4 (storeMap): nền xanh nhạt, 8 block nhà,
/// công viên, đường ngang/dọc, pin đỏ và nhãn DHHShop.
class _StoreMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 300;
    final px = size.height / 300;
    canvas.scale(scale, px);

    // Nền
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 300, 300),
      Paint()..color = const Color(0xFFEEF2E1),
    );

    // Block nhà (2 hàng trên/dưới)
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

    // Công viên
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(160, 170, 72, 46),
        const Radius.circular(5),
      ),
      Paint()..color = const Color(0xFFC9E7C4),
    );
    _text(canvas, 'Công viên', const Offset(196, 197), 8,
        const Color(0xFF5F9C57), anchor: _Anchor.center);

    // Đường: viền xám + nền trắng lồp trong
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

    // Nhãn đường
    _text(canvas, 'Nguyễn Chí Thanh', const Offset(10, 65), 7,
        const Color(0xFF5F6368));
    _text(canvas, 'Tây Sơn', const Offset(290, 65), 7,
        const Color(0xFF5F6368), anchor: _Anchor.end);
    _text(canvas, 'Thái Hà', const Offset(10, 153), 7,
        const Color(0xFF5F6368));
    _text(canvas, 'Đống Đa', const Offset(10, 231), 7,
        const Color(0xFF5F6368));

    // Pin đỏ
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

    // Nhãn cửa hàng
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

