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

  const UserProfile({
    required this.uid,
    required this.role,
    this.displayName = '',
    this.phone = '',
    this.email = '',
    this.isActive = true,
  });

  factory UserProfile.fromFirestore(String uid, Map<String, dynamic> data) {
    return UserProfile(
      uid: uid,
      role: UserRole.fromValue(data['role'] as String?),
      displayName: data['display_name'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
      email: data['email'] as String? ?? '',
      isActive: data['is_active'] as bool? ?? true,
    );
  }
}
