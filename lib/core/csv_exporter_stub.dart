// lib/core/csv_exporter_stub.dart
// Triển khai dự phòng cho môi trường Mobile / VM Test (sao chép CSV vào Clipboard).

import 'package:flutter/services.dart';

Future<bool> triggerCsvDownload({
  required String filename,
  required String content,
}) async {
  await Clipboard.setData(ClipboardData(text: content));
  return false;
}

