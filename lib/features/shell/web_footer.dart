// lib/features/shell/web_footer.dart
// Footer storefront web — prototype §3.1 / §12.15.
// 4 cột trên nền #0f172a, dòng copyright.
//
// Cố ý KHÔNG in số tài khoản ngân hàng ở đây (xem web_top_bar.dart).
//
// Khối bản đồ trước đây vẽ tĩnh bằng CustomPainter (toạ độ, tên đường đều là
// số giả của prototype). Đã bỏ, thay bằng khung vuông chờ nhúng Google Maps thật.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../catalog/catalog_providers.dart';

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
                    StoreInfoColumn(flex: columns[3].toInt()),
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

/// Cột 4: thông tin cửa hàng (đọc từ `settings/store`) + khung chờ bản đồ.
///
/// Trước đây cả địa chỉ, điện thoại, giờ mở cửa đều ghi cứng trong file. Đặc
/// tả đã có sẵn các trường này trong `settings/store` (de-tai-tong-the §12.1)
/// và Rules cho phép đọc công khai, nên lấy từ Firestore thay vì hardcode.
///
/// Không có giá trị tải về thì bỏ hẳn dòng đó — không chèn dữ liệu mẫu để
/// che chỗ trống.
class StoreInfoColumn extends ConsumerWidget {
  const StoreInfoColumn({required this.flex, super.key});

  final int flex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(storeSettingsProvider).value;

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
        for (final line in [
          store?.address,
          store?.phone,
          store?.openingHours,
        ])
          if (line != null && line.isNotEmpty) _StoreLine(text: line),
        const Padding(
          padding: EdgeInsets.only(top: 7),
          child: Text(
            '🛡 Hàng chính hãng · tem bảo hành',
            style: TextStyle(fontSize: 14, color: Color(0xFFCBD5E1)),
          ),
        ),
        const SizedBox(height: 12),
        const _StoreMapPlaceholder(),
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

/// Khung vuông chờ bản đồ thật.
///
/// Trước đây chỗ này vẽ tĩnh sơ đồ prototype bằng `CustomPainter` — tức là
/// toạ độ, tên đường và vị trí ghim đều là số giả. Sản phẩm thật sẽ nhúng
/// Google Maps API (prototype.md:484 ghi rõ prototype cố ý giữ 0 tài nguyên
/// ngoài nên mới vẽ tay). Giữ nguyên khung vuông để thay bản đồ vào sau mà
/// không nhảy bố cục footer.
///
/// `settings/store` chưa có trường toạ độ trong đặc tả, nên khi nhúng bản đồ
/// sẽ phải bổ sung `map_lat` / `map_lng`.
class _StoreMapPlaceholder extends StatelessWidget {
  const _StoreMapPlaceholder();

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
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              border: Border.all(color: Color(0xFF334155)),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
        const SizedBox(height: 7),
        const Text(
          'Bản đồ sẽ được cập nhật.',
          style: TextStyle(fontSize: 11.5, height: 1.5, color: Color(0xFF94A3B8)),
        ),
      ],
    );
  }
}

