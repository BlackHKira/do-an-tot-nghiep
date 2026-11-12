// lib/core/file_download_stub.dart
// Stub cho các nền tảng non-web (Android, iOS, Desktop).

bool triggerBrowserDownload({
  required String fileName,
  required String content,
}) {
  return false;
}

bool triggerUrlDownload({
  required String url,
  required String fileName,
}) {
  return false;
}
