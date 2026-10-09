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

/// Bỏ dấu tiếng Việt + hạ chữ thường — dùng cho tìm kiếm kiểu prefix match
/// (không đánh index Firestore, lọc phía client như đặc tả tìm kiếm catalog).
String normalizeSearch(String input) {
  const withDia = 'àáảãạăằắẳẵặâầấẩẫậèéẻẽẹêềếểễệìíỉĩịòóỏõọôồốổỗộơờớởỡợùúủũụưừứửữựỳýỷỹỵđ'
      'ÀÁẢÃẠĂẰẮẲẴẶÂẦẤẨẪẬÈÉẺẼẸÊỀẾỂỄỆÌÍỈĨỊÒÓỎÕỌÔỒỐỔỖỘƠỜỚỞỠỢÙÚỦŨỤƯỪỨỬỮỰỲÝỶỸỴĐ';
  const noDia = 'aaaaaaaaaaaaaaaaaeeeeeeeeeeeiiiiiooooooooooooooooouuuuuuuuuuuuuyyyyyd'
      'AAAAAAAAAAAAAAAAAEEEEEEEEEEEIIIIIOOOOOOOOOOOOOOOOOUUUUUUUUUUUUUYYYYYD';
  final lower = input.toLowerCase();
  final buffer = StringBuffer();
  for (int i = 0; i < lower.length; i++) {
    final idx = withDia.indexOf(lower[i]);
    buffer.write(idx >= 0 ? noDia[idx] : lower[i]);
  }
  return buffer.toString().trim();
}
