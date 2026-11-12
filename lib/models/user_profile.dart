// lib/models/user_profile.dart
// Hồ sơ người dùng — map collection `users/{uid}` (api-spec §3.1).
// `role` là nguồn duy nhất cho phân quyền (Security Rules get() và RouteGuard
// phía client đều đọc cùng chỗ này).

enum UserRole {
  customer,
  seller,
  admin;

  static UserRole fromValue(String? value) {
    switch (value) {
      case 'seller':
        return UserRole.seller;
      case 'admin':
        return UserRole.admin;
      default:
        return UserRole.customer;
    }
  }
}

class UserProfile {
  final String uid;
  final UserRole role;
  final String displayName;
  final String phone;
  final String email;
  final bool isActive;
  final bool isSuperAdminField;
  final String? tierOverride;

  const UserProfile({
    required this.uid,
    required this.role,
    this.displayName = '',
    this.phone = '',
    this.email = '',
    this.isActive = true,
    this.isSuperAdminField = false,
    this.tierOverride,
  });

  /// Kiểm tra tài khoản có phải là Super Admin gốc (Root Admin) hay không.
  /// Tài khoản gốc `admin@demo.com` hoặc có cờ `is_super_admin: true` sẽ được
  /// bảo vệ bất khả xâm phạm (không ai được xoá, khoá hoặc hạ quyền).
  bool get isRootAdmin =>
      role == UserRole.admin &&
      (isSuperAdminField || email.trim().toLowerCase() == 'admin@demo.com');

  factory UserProfile.fromFirestore(String uid, Map<String, dynamic> data) {
    final rawOverride = (data['tier_override'] as String?)?.trim();
    return UserProfile(
      uid: uid,
      role: UserRole.fromValue(data['role'] as String?),
      displayName: data['display_name'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
      email: data['email'] as String? ?? '',
      isActive: data['is_active'] as bool? ?? true,
      isSuperAdminField: data['is_super_admin'] as bool? ?? false,
      tierOverride:
          (rawOverride != null && rawOverride.isNotEmpty) ? rawOverride : null,
    );
  }
}
