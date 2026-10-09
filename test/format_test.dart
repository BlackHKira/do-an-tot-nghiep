import 'package:flutter_test/flutter_test.dart';
import 'package:do_an_tot_nghiem/core/format.dart';

void main() {
  group('formatPrice', () {
    test('phân cách hàng nghìn bằng dấu chấm', () {
      expect(formatPrice(1890000), '1.890.000₫');
      expect(formatPrice(0), '0₫');
      expect(formatPrice(990), '990₫');
      expect(formatPrice(1000), '1.000₫');
    });

    test('làm tròn phần thập phân', () {
      expect(formatPrice(1890000.4), '1.890.000₫');
      expect(formatPrice(1890000.6), '1.890.001₫');
    });
  });

  group('normalizeSearch', () {
    test('bỏ dấu tiếng Việt và hạ chữ thường', () {
      expect(normalizeSearch('Điện Thoại'), 'dien thoai');
      expect(normalizeSearch('Laptop Gaming'), 'laptop gaming');
      expect(normalizeSearch('  Tai Nghe  '), 'tai nghe');
    });
  });
}
