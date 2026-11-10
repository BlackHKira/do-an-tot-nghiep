// lib/core/file_picker_web.dart
// Chọn file CSV / văn bản từ trình duyệt Web và đọc nội dung UTF-8.

// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:async';
import 'dart:convert';
import 'dart:html' as html;

Future<String?> pickCsvOrTextFile() async {
  final completer = Completer<String?>();
  final input = html.FileUploadInputElement()..accept = '.csv,.txt';
  input.click();

  input.onChange.first.then((_) {
    final files = input.files;
    if (files == null || files.isEmpty) {
      completer.complete(null);
      return;
    }
    final file = files[0];
    final reader = html.FileReader();
    reader.readAsArrayBuffer(file);
    reader.onLoadEnd.first.then((_) {
      try {
        final result = reader.result;
        if (result is List<int>) {
          // Xoá BOM nếu có (\uFEFF)
          var text = utf8.decode(result, allowMalformed: true);
          if (text.startsWith('\uFEFF')) {
            text = text.substring(1);
          }
          completer.complete(text);
        } else {
          completer.complete(null);
        }
      } catch (_) {
        completer.complete(null);
      }
    });
  }).catchError((_) {
    completer.complete(null);
  });

  return completer.future;
}

