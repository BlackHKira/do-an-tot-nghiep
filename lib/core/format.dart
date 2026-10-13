// lib/core/format.dart
// Định dạng tiền tệ và chuẩn hoá chuỗi tìm kiếm — dùng chung toàn app.

/// Định dạng giá kiểu Việt Nam: 1890000 -> "1.890.000₫".
/// Cách viết tay bằng dấu chấm phân cách hàng nghìn, tránh phụ thuộc locale
/// của từng nền tảng (Web build không kèm dữ liệu locale mặc định).
String formatPrice(num value) {
  final isNegative = value < 0;
  final digits = value.abs().round().toString();
  final buffer = StringBuffer();
  for (int i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return '${isNegative ? '-' : ''}${buffer.toString()}₫';
}

/// Định dạng ngày giờ kiểu Việt Nam: 2026-09-29 09:12 -> "29/09/2026 09:12".
/// Viết tay vì `intl` cần thêm dữ liệu locale, đúng như [formatPrice].
/// Không kèm giây — "…09:12" là mức prototype dùng ở màn chi tiết sản phẩm.
String formatDateTime(DateTime value) {
  String two(int n) => n.toString().padLeft(2, '0');

  return '${two(value.day)}/${two(value.month)}/${value.year} '
      '${two(value.hour)}:${two(value.minute)}';
}

/// Bảng thay dấu tiếng Việt — hạ chữ thường trước rồi tra bảng này,
/// chỉ cần khai báo chữ thường ('Đ'.toLowerCase() ra 'đ' nên không cần hàng hoa).
const _vietnameseChars = <String, String>{
  'à': 'a', 'á': 'a', 'ả': 'a', 'ã': 'a', 'ạ': 'a',
  'ă': 'a', 'ằ': 'a', 'ắ': 'a', 'ẳ': 'a', 'ẵ': 'a', 'ặ': 'a',
  'â': 'a', 'ầ': 'a', 'ấ': 'a', 'ẩ': 'a', 'ẫ': 'a', 'ậ': 'a',
  'è': 'e', 'é': 'e', 'ẻ': 'e', 'ẽ': 'e', 'ẹ': 'e',
  'ê': 'e', 'ề': 'e', 'ế': 'e', 'ể': 'e', 'ễ': 'e', 'ệ': 'e',
  'ì': 'i', 'í': 'i', 'ỉ': 'i', 'ĩ': 'i', 'ị': 'i',
  'ò': 'o', 'ó': 'o', 'ỏ': 'o', 'õ': 'o', 'ọ': 'o',
  'ô': 'o', 'ồ': 'o', 'ố': 'o', 'ổ': 'o', 'ỗ': 'o', 'ộ': 'o',
  'ơ': 'o', 'ờ': 'o', 'ớ': 'o', 'ở': 'o', 'ỡ': 'o', 'ợ': 'o',
  'ù': 'u', 'ú': 'u', 'ủ': 'u', 'ũ': 'u', 'ụ': 'u',
  'ư': 'u', 'ừ': 'u', 'ứ': 'u', 'ử': 'u', 'ữ': 'u', 'ự': 'u',
  'ỳ': 'y', 'ý': 'y', 'ỷ': 'y', 'ỹ': 'y', 'ỵ': 'y',
  'đ': 'd',
};

/// Bỏ dấu tiếng Việt + hạ chữ thường — dùng cho tìm kiếm kiểu prefix match
/// (không đánh index Firestore, lọc phía client như đặc tả tìm kiếm catalog).
String normalizeSearch(String input) {
  final lower = input.toLowerCase();
  final buffer = StringBuffer();
  for (int i = 0; i < lower.length; i++) {
    final ch = lower[i];
    buffer.write(_vietnameseChars[ch] ?? ch);
  }
  return buffer.toString().trim();
}
