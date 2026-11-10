// lib/core/route_guard_policy.dart
// Chính sách Route Guard (checklist 2.1) — phần thuần, không phụ thuộc
// Flutter hay Firestore, nên test được bằng unit test.
//
// Phân quyền:
//   Chưa đăng nhập : chỉ xem catalog (trang chủ, danh mục, chi tiết) + chatbot
//   customer       : thêm giỏ hàng, checkout, thanh toán, đơn hàng cá nhân
//   seller         : trang quản lý bán hàng / kho / đơn
//   admin          : bảng điều khiển quản trị viên
//
// `role` đọc từ `users/{uid}.role` — cùng một nguồn với Security Rules.

import '../models/user_profile.dart';

/// Trạng thái guard — `unknown` là lúc chưa biết đã đăng nhập chưa
/// (đang đọc Auth + profile), lúc đó giữ nguyên màn để không nháy màn hình.
enum RouteGuardStatus { unknown, signedOut, signedIn }

/// Trạng thái đầy đủ cho một lần quyết định redirect.
class RouteGuardDecision {
  final RouteGuardStatus status;
  final UserRole? role;

  const RouteGuardDecision({required this.status, this.role});

  const RouteGuardDecision.unknown()
      : status = RouteGuardStatus.unknown,
        role = null;

  const RouteGuardDecision.signedOut()
      : status = RouteGuardStatus.signedOut,
        role = null;

  const RouteGuardDecision.signedIn(UserRole userRole)
      : status = RouteGuardStatus.signedIn,
        role = userRole;
}

class RouteGuardPolicy {
  const RouteGuardPolicy();

  /// Route chỉ dành cho `customer`.
  static const privatePaths = [
    '/checkout',
    '/qr',
    '/order-success',
    '/orders',
    '/order/',
    '/account',
  ];

  /// Route theo vai trò — thêm khi dựng Seller Panel / Admin Panel.
  static const roleGatedPaths = <String, UserRole>{
    '/seller': UserRole.seller,
    '/admin': UserRole.admin,
  };

  /// Route ai cũng xem được (khách chưa đăng nhập vẫn dùng được).
  bool isPublic(String location) =>
      !isPrivate(location) && requiredRole(location) == null;

  bool isPrivate(String location) =>
      privatePaths.any((path) => location.startsWith(path));

  /// Vai trò bắt buộc của route, null nếu không giới hạn vai trò.
  UserRole? requiredRole(String location) {
    for (final entry in roleGatedPaths.entries) {
      if (location.startsWith(entry.key)) return entry.value;
    }
    return null;
  }

  /// Trả về đường dẫn cần chuyển tới, hoặc null nếu được phép ở lại.
  String? redirect({
    required RouteGuardDecision decision,
    required String location,
  }) {
    // Chưa rõ trạng thái đăng nhập → đứng nguyên, đợi dữ liệu về.
    if (decision.status == RouteGuardStatus.unknown) return null;

    if (decision.status == RouteGuardStatus.signedOut) {
      final needsLogin =
          isPrivate(location) || requiredRole(location) != null;
      return needsLogin ? '/login' : null;
    }

    // Đã đăng nhập mà vào màn đăng nhập thì về trang chủ.
    if (location == '/login') return '/';

    final needRole = requiredRole(location);
    if (needRole != null) {
      // Admin là Super Admin có mọi quyền vận hành (cả /seller và /admin)
      if (decision.role == UserRole.admin) {
        return null;
      }
      if (needRole != decision.role) {
        // Sai vai trò — đá về trang chủ của chính vai trò đó.
        switch (decision.role) {
          case UserRole.seller:
            return '/seller';
          case UserRole.admin:
            return '/admin';
          default:
            return '/';
        }
      }
    }

    // Route riêng của khách hàng: chỉ `customer` được vào.
    if (isPrivate(location) && !location.startsWith('/account') && decision.role != UserRole.customer) {
      return '/';
    }

    return null;
  }
}
