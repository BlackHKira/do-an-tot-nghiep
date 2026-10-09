import 'package:flutter_riverpod/legacy.dart';
// Riverpod 3.x chuyển StateProvider sang thư viện legacy.

/// Provider quản lý trạng thái đang xem form nào (Đăng nhập = true, Đăng ký = false)
final isLoginProvider = StateProvider<bool>((ref) => true);

/// Provider quản lý trạng thái loading khi gọi API Auth
final authLoadingProvider = StateProvider<bool>((ref) => false);