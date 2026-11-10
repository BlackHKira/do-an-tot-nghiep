// lib/core/file_picker.dart
// Cung cấp hàm chọn file CSV / Text đa nền tảng.

export 'file_picker_stub.dart'
    if (dart.library.html) 'file_picker_web.dart';

