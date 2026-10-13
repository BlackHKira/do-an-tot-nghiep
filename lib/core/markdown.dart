// lib/core/markdown.dart
// Sanitize Markdown trước khi render (NFR-07, rule 19.1 của đề tài).
//
// KHÔNG phải vì lo "render HTML trong Markdown" — `flutter_markdown` không
// thực thi HTML, nó coi mọi thẻ là chữ thường. Chỗ thật là destination của
// link: Markdown cho phép `[x](javascript:…)`, và `flutter_markdown` hiện ra
// một link bấm được, đó mới là đường chạy mã trên trang chi tiết sản phẩm.
//
// Vì vậy chỗ này làm **allowlist**, không phải blocklist. Ba việc:
//   1. Cắt khối HTML nguy hiểm kèm cả nội dung bên trong — nếu chỉ cắt thẻ
//      thì "alert(1)" vẫn còn hiện thành chữ trong bản mô tả.
//   2. Cắt mọi thẻ HTML còn lại. `flutter_markdown` không dựng được HTML,
//      để lại chỉ làm seller thấy chuỗi lạ trên bản mô tả dành cho khách.
//   3. Huỷ destination của link/ảnh khi scheme không nằm trong danh sách
//      cho phép. Bỏ cả destination, không encode html entity — link vẫn
//      hiện ra, vẫn bấm được.

/// Scheme được phép trong destination của link và ảnh Markdown.
const _allowedSchemes = {'http', 'https', 'mailto', 'tel'};

/// Destination của `[text](destination)` và `![alt](destination)`.
/// Nhìn sau `](` để không dính đoạn `[` ở giữa văn bản thường. Nhóm bên
/// trong cho phép **một** cặp ngoặc cân nhau nên `javascript:alert(1)` bị
/// ăn trọn destination thay vì dừng ở `)` đầu và để thừa dấu đóng.
/// Cho phép khoảng trắng bên trong vì [._normalizeForCheck] phải xem được
/// cả `java script:` mới coi đó là scheme — cắt ở khoảng trắng thì chuỗi lách
/// chỉ còn lại `java`, không còn dấu hai chấng nên bị coi là đường dẫn tương
/// đối và lọt qua.
final _destination = RegExp(r'(?<=\]\()\s*<?((?:[^()>]|\([^)]*\))*)');

/// Khối HTML nguy hiểm kèm nội dung bên trong.
final _dangerousBlock = RegExp(
  r'<\s*(script|iframe|object|embed|style)\b[^>]*>.*?<\s*/\s*\1\s*>',
  caseSensitive: false,
  dotAll: true,
);

/// Thẻ HTML còn lại. Tên thẻ phải kết thúc bằng khoảng trắng, `/` hoặc `>`
/// để `<https://dhhshop.vn>` (autolink GFM) không bị coi là thẻ.
final _htmlTag = RegExp(
  r'</?[a-z][a-z0-9]*(?=[\s/>])[^>]*>',
  caseSensitive: false,
);

/// Thuộc tính kiểu `onclick=`, `onerror=` — lo hẵn trường hợp thẻ bị cắt
/// dở, không đủ `>` để khớp [_htmlTag].
final _eventHandler = RegExp(
  r'''\son[a-z]+\s*=\s*(?:"[^"]*"|'[^']*'|[^\s>]*)''',
  caseSensitive: false,
);

final _schemePrefix = RegExp(r'^([a-z][a-z0-9+.\-]*):', caseSensitive: false);

/// Chuẩn hoá destination trước khi xét scheme. Các kiểu viết lách sau đều
/// biến thành `javascript:` sau bước này nên không lách được:
/// `java script:`, `java\tscript:`, `java&#58;script:`.
String _normalizeForCheck(String raw) {
  return raw
      .replaceAll(RegExp(r'\s+'), '')
      .toLowerCase()
      .replaceAll('&#x3a;', ':')
      .replaceAll('&#58;', ':')
      .replaceAll('&colon;', ':');
}

bool _hasAllowedScheme(String raw) {
  final value = _normalizeForCheck(raw);
  // Không có scheme → đường dẫn tương đối hoặc neo `#`, không gọi được gì.
  final scheme = _schemePrefix.firstMatch(value);
  if (scheme == null) return true;

  return _allowedSchemes.contains(scheme.group(1));
}

/// Trả về bản Markdown đã sanitize, giữ nguyên mọi ký tự không liên quan
/// tới nguy hiểm. Không ném lỗi: chuỗi càng lạ càng được làm sạch thêm.
String sanitizeMarkdown(String source) {
  var cleaned = source
      .replaceAllMapped(_dangerousBlock, (_) => '')
      .replaceAllMapped(_eventHandler, (_) => '')
      .replaceAllMapped(_htmlTag, (_) => '');

  return cleaned.replaceAllMapped(_destination, (match) {
    final destination = match.group(1) ?? '';
    // Destination rỗng không làm được gì, đừng đụng vào.
    if (destination.isEmpty) return destination;

    return _hasAllowedScheme(destination) ? destination : '';
  });
}
