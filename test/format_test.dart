import 'package:flutter/material.dart';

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

  group('formatThousands', () {
    test('phân cách hàng nghìn bằng dấu chấm không có ký hiệu đ', () {
      expect(formatThousands(2500000), '2.500.000');
      expect(formatThousands(25000000), '25.000.000');
      expect(formatThousands(0), '0');
      expect(formatThousands(-500000), '-500.000');
    });
  });

  group('ThousandsSeparatorInputFormatter', () {
    const formatter = ThousandsSeparatorInputFormatter(allowNegative: true);

    test('tự động chèn dấu chấm sau mỗi 3 chữ số khi gõ', () {
      const oldVal = TextEditingValue.empty;
      final newVal1 = const TextEditingValue(text: '250000', selection: TextSelection.collapsed(offset: 6));
      expect(formatter.formatEditUpdate(oldVal, newVal1).text, '250.000');

      final newVal2 = const TextEditingValue(text: '2500000', selection: TextSelection.collapsed(offset: 7));
      expect(formatter.formatEditUpdate(oldVal, newVal2).text, '2.500.000');

      final newVal3 = const TextEditingValue(text: '25000000', selection: TextSelection.collapsed(offset: 8));
      expect(formatter.formatEditUpdate(oldVal, newVal3).text, '25.000.000');
    });

    test('hỗ trợ số âm chênh lệch giảm giá', () {
      const oldVal = TextEditingValue.empty;
      final newVal = const TextEditingValue(text: '-500000', selection: TextSelection.collapsed(offset: 7));
      expect(formatter.formatEditUpdate(oldVal, newVal).text, '-500.000');
    });

    testWidgets('gõ vào TextFormField tự động hiển thị dấu chấm', (tester) async {
      final controller = TextEditingController(text: '0');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TextFormField(
              controller: controller,
              inputFormatters: const [
                ThousandsSeparatorInputFormatter(allowNegative: true),
              ],
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(TextFormField), '2500000');
      await tester.pump();
      expect(controller.text, '2.500.000');

      await tester.enterText(find.byType(TextFormField), '25000000');
      await tester.pump();
      expect(controller.text, '25.000.000');
    });

    test('loai bo chu cai va giu nguyen con tro o dau neu khong co chu so truoc con tro', () {
      const f = ThousandsSeparatorInputFormatter(allowNegative: false);
      const oldVal = TextEditingValue(text: '25.000', selection: TextSelection.collapsed(offset: 0));
      final blockedWord = f.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(text: '1 tỏi', selection: TextSelection.collapsed(offset: 5)),
      );
      expect(blockedWord.text, '1');

      final blockedAtStart = f.formatEditUpdate(
        oldVal,
        const TextEditingValue(text: 't25.000', selection: TextSelection.collapsed(offset: 1)),
      );
      expect(blockedAtStart.text, '25.000');
      expect(blockedAtStart.selection.baseOffset, 0);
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
