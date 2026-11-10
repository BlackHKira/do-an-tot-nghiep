// lib/core/csv_exporter.dart
// Tiện ích xuất dữ liệu bảng ra định dạng CSV (tương thích Microsoft Excel với UTF-8 BOM).
// Tự động tải file `.csv` trên trình duyệt Web và sao chép vào bộ nhớ tạm trên thiết bị di động.

import 'csv_exporter_stub.dart'
    if (dart.library.html) 'csv_exporter_web.dart' as impl;

class CsvExporter {
  CsvExporter._();

  /// Chuyển danh sách dòng (headers + rows) thành chuỗi CSV chuẩn RFC 4180
  /// có gắn BOM `\uFEFF` ở đầu để Microsoft Excel hiển thị đúng tiếng Việt có dấu.
  static String buildCsvContent({
    required List<String> headers,
    required List<List<String>> rows,
  }) {
    final buffer = StringBuffer('\uFEFF'); // UTF-8 BOM cho Excel
    buffer.writeln(headers.map(_escapeCsvCell).join(','));
    for (final row in rows) {
      buffer.writeln(row.map(_escapeCsvCell).join(','));
    }
    return buffer.toString();
  }

  static String _escapeCsvCell(String value) {
    final cleaned = value.replaceAll('\r\n', ' ').replaceAll('\n', ' ');
    if (cleaned.contains(',') ||
        cleaned.contains('"') ||
        cleaned.contains(';')) {
      return '"${cleaned.replaceAll('"', '""')}"';
    }
    return cleaned;
  }

  /// Xuất và tải xuống file `.csv`.
  /// Trả về `true` nếu trình duyệt đã kích hoạt tải file trực tiếp,
  /// trả về `false` nếu ở môi trường Mobile/Desktop (đã copy nội dung vào Clipboard).
  static Future<bool> exportCsv({
    required String filename,
    required List<String> headers,
    required List<List<String>> rows,
  }) async {
    final content = buildCsvContent(headers: headers, rows: rows);
    return impl.triggerCsvDownload(filename: filename, content: content);
  }
}

