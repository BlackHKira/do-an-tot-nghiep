// lib/features/shell/web_footer.dart
// Footer 4 cột (prototype §3.1, §12.15). Cố ý KHÔNG in số tài khoản ngân
// hàng ở đây — chỉ hiện ở màn quét QR, chứng từ thanh toán và trang cấu hình
// cửa hàng (nguyên tắc giao diện 3 điểm, prototype §10).

import 'package:flutter/material.dart';

import '../../core/theme.dart';

class WebFooter extends StatelessWidget {
  const WebFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.ink1,
      padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 32),
      child: const Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _FooterColumn(
                  title: 'DHHShop',
                  items: [
                    'Cửa hàng đồ điện tử uy tín',
                    'Bán hàng từ 2019',
                    'Giao hàng tận nơi',
                  ],
                ),
              ),
              Expanded(
                child: _FooterColumn(
                  title: 'Hỗ trợ',
                  items: ['Hướng dẫn mua hàng', 'Chính sách đổi trả', 'Tra cứu đơn hàng'],
                ),
              ),
              Expanded(
                child: _FooterColumn(
                  title: 'Chính sách',
                  items: [
                    'Bảo hành chính hãng 12 tháng',
                    'Đổi trả trong 7 ngày',
                    'Thanh toán COD & VietQR',
                  ],
                ),
              ),
              Expanded(
                child: _FooterColumn(
                  title: 'Liên hệ',
                  items: ['Hotline: 1900 0000', 'Mở cửa 8:00 - 21:00', 'TP. Hồ Chí Minh'],
                ),
              ),
            ],
          ),
          Divider(color: AppColors.ink3),
          SizedBox(height: 12),
          Text(
            'DHHShop — đồ án tốt nghiệp · Đặng Huy Hoàng · 2251162014',
            style: TextStyle(color: AppColors.ink4, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _FooterColumn extends StatelessWidget {
  const _FooterColumn({required this.title, required this.items});

  final String title;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 12),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              item,
              style: const TextStyle(color: AppColors.ink4, fontSize: 13),
            ),
          ),
      ],
    );
  }
}
