// lib/models/store_item.dart
// Cửa hàng / chi nhánh trong hệ thống theo đặc tả §6.1 (UC-16).
// Hỗ trợ xem thông tin, tạo, sửa, xoá mềm (is_deleted) và khôi phục.

class StoreItem {
  final String id;
  final String name;
  final String code;
  final String phone;
  final String address;
  final String openingHours;
  final String managerName;
  final bool isActive;
  final bool isDeleted;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const StoreItem({
    required this.id,
    required this.name,
    this.code = '',
    this.phone = '',
    this.address = '',
    this.openingHours = '08:00 - 21:30',
    this.managerName = '',
    this.isActive = true,
    this.isDeleted = false,
    this.createdAt,
    this.updatedAt,
  });

  factory StoreItem.fromFirestore(String id, Map<String, dynamic> data) {
    DateTime? parseDate(dynamic val) {
      if (val == null) return null;
      if (val is DateTime) return val;
      if (val is Map && val['__ts'] is String) {
        return DateTime.tryParse(val['__ts'] as String);
      }
      try {
        final dynamic ts = val;
        return ts.toDate() as DateTime?;
      } catch (_) {
        return null;
      }
    }

    return StoreItem(
      id: id,
      name: data['name'] as String? ?? 'Cửa hàng không tên',
      code: data['code'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
      address: data['address'] as String? ?? '',
      openingHours: data['opening_hours'] as String? ?? '08:00 - 21:30',
      managerName: data['manager_name'] as String? ?? '',
      isActive: data['is_active'] as bool? ?? true,
      isDeleted: data['is_deleted'] as bool? ?? false,
      createdAt: parseDate(data['created_at']),
      updatedAt: parseDate(data['updated_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'code': code,
      'phone': phone,
      'address': address,
      'opening_hours': openingHours,
      'manager_name': managerName,
      'is_active': isActive,
      'is_deleted': isDeleted,
    };
  }
}
