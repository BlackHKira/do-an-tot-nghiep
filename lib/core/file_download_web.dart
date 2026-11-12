// lib/core/file_download_web.dart
// Tải file trực tiếp trên trình duyệt Web (hỗ trợ UTF-8 BOM cho Microsoft Excel).
// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:convert';
import 'dart:html' as html;

bool triggerBrowserDownload({
  required String fileName,
  required String content,
}) {
  try {
    // Thêm UTF-8 BOM (\uFEFF) để Microsoft Excel mở tiếng Việt không bị lỗi font
    final bytes = utf8.encode('\uFEFF$content');
    final blob = html.Blob([bytes], 'text/csv;charset=utf-8');
    final url = html.Url.createObjectUrlFromBlob(blob);
    final anchor = html.AnchorElement(href: url)
      ..setAttribute('download', fileName)
      ..style.display = 'none';
    html.document.body?.children.add(anchor);
    anchor.click();
    anchor.remove();
    html.Url.revokeObjectUrl(url);
    return true;
  } catch (_) {
    return false;
  }
}

bool triggerUrlDownload({
  required String url,
  required String fileName,
}) {
  try {
    final anchor = html.AnchorElement(href: url)
      ..setAttribute('download', fileName)
      ..setAttribute('target', '_blank')
      ..style.display = 'none';
    html.document.body?.children.add(anchor);
    anchor.click();
    anchor.remove();
    return true;
  } catch (_) {
    return false;
  }
}
