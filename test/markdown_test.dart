import 'package:flutter_test/flutter_test.dart';

import 'package:do_an_tot_nghiem/core/markdown.dart';

void main() {
  group('sanitizeMarkdown', () {
    test('giữ nguyên Markdown bình thường', () {
      const source = '# Tiêu đề\n\nMáy mới **100%** nguyên seal.\n\n'
          '| RAM | 8 GB |\n| --- | --- |\n';

      expect(sanitizeMarkdown(source), source);
    });

    test('giữ lại link http/https hợp lệ', () {
      expect(
        sanitizeMarkdown('[xem](https://dhhshop.vn/chinh-sach)'),
        '[xem](https://dhhshop.vn/chinh-sach)',
      );
      expect(
        sanitizeMarkdown('[xem](http://dhhshop.vn)'),
        '[xem](http://dhhshop.vn)',
      );
    });

    test('huỷ destination javascript: trong link', () {
      expect(
        sanitizeMarkdown('[xem](javascript:alert(1))'),
        '[xem]()',
      );
    });

    test('huỷ destination javascript: trong ảnh', () {
      expect(
        sanitizeMarkdown('![anh](javascript:alert(1))'),
        '![anh]()',
      );
    });

    test('huỷ các scheme lạ khác', () {
      expect(sanitizeMarkdown('[x](vbscript:msgbox)'), '[x]()');
      expect(sanitizeMarkdown('[x](data:text/html;base64,PHNjcmlwdD4=)'), '[x]()');
      expect(sanitizeMarkdown('[x](file:///C:/window.ini)'), '[x]()');
    });

    test('không lách được bằng khoảng trắng hoặc entity', () {
      expect(sanitizeMarkdown('[x](java script:alert(1))'), '[x]()');
      expect(sanitizeMarkdown('[x](javascript&#58;alert(1))'), '[x]()');
      expect(sanitizeMarkdown('[x](JaVaScRiPt:alert(1))'), '[x]()');
    });

    test('giữ lại đường dẫn tương đối và neo', () {
      expect(sanitizeMarkdown('[x](/chinh-sach)'), '[x](/chinh-sach)');
      expect(sanitizeMarkdown('[x](#bao-hanh)'), '[x](#bao-hanh)');
      expect(sanitizeMarkdown('[x]()'), '[x]()');
    });

    test('cắt cả block script kèm nội dung', () {
      const source = 'Trước\n<script>alert(1)</script>\nSau';

      expect(sanitizeMarkdown(source), 'Trước\n\nSau');
    });

    test('cắt block iframe và object', () {
      expect(
        sanitizeMarkdown('A<iframe src="//evil.vn"></iframe>B'),
        'AB',
      );
      expect(
        sanitizeMarkdown('A<object data="x.swf"></object>B'),
        'AB',
      );
    });

    test('cắt thẻ rời không có thẻ đóng', () {
      expect(sanitizeMarkdown('<script src="evil.js">'), '');
      expect(sanitizeMarkdown('<embed src="evil.swf">'), '');
    });

    test('cắt thuộc tính kiểu onclick/onerror nhưng giữ chữ trong thẻ',
        () {
      // Bỏ thẻ, không bỏ nội dung — "đây" là chữ hợp lệ trong bản mô tả.
      expect(sanitizeMarkdown('<img src="x.png" onerror="alert(1)">'), '');
      expect(
        sanitizeMarkdown("Bấm vào <div onclick='steal()'>đây</div>"),
        'Bấm vào đây',
      );
      // Thẻ cắt dở, thiếu `>` nên không khớp _htmlTag — thuộc tính vẫn bay.
      expect(sanitizeMarkdown('<div onclick=steal'), '<div');
    });

    test('không đụng tới chữ có "on" bình thường trong câu', () {
      const source = 'Máy **on** chế độ tiết kiệm pin, một lần sạc dùng cả ngày';

      expect(sanitizeMarkdown(source), source);
    });

    test('chuỗi rỗng và chỉ có khoảng trắng không lỗi', () {
      expect(sanitizeMarkdown(''), '');
      expect(sanitizeMarkdown('   '), '   ');
    });

    test('không ném lỗi với chuỗi bất kỳ', () {
      // Chuỗi càng lạ càng chỉ được làm sạch thêm, không ai có thể làm nó ném.
      for (final source in <String>[
        '<',
        '>',
        ']((',
        '[x](',
        '<script',
        '<script>',
        '&#x3a;',
      ]) {
        expect(() => sanitizeMarkdown(source), returnsNormally);
      }
    });
  });
}
