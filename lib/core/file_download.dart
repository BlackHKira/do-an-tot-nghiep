// lib/core/file_download.dart
// Helper xuất file báo cáo đa nền tảng (Web & Mobile).

export 'file_download_stub.dart'
    if (dart.library.html) 'file_download_web.dart';
