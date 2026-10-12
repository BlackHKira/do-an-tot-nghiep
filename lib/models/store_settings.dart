// lib/models/store_settings.dart
// Cấu hình cửa hàng — map doc cố định `settings/store` (api-spec §12.1).
//
// `firestore.rules` cho `match /settings/store` là `allow read: if true` —
// đọc công khai vì cùng doc đó chứa thông tin tài khoản nhận tiền QR.
// Ghi thì chỉ Admin (`allow write: if isAdmin()`).
//
// Chỉ khai báo 4 trường hiển thị ở storefront; `delivery_fee_flat` và các
// trường ngân hàng thuộc luồng checkout (UC-06) nên không đưa vào model này.

class StoreSettings {
  final String name;
  final String phone;
  final String address;
  final String openingHours;

  const StoreSettings({
    this.name = '',
    this.phone = '',
    this.address = '',
    this.openingHours = '',
  });

  factory StoreSettings.fromFirestore(Map<String, dynamic> data) {
    return StoreSettings(
      name: data['name'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
      address: data['address'] as String? ?? '',
      openingHours: data['opening_hours'] as String? ?? '',
    );
  }

  /// Còn dòng nào để hiện không — doc `settings/store` có thể chưa được tạo.
  bool get hasInfo =>
      name.isNotEmpty || phone.isNotEmpty || address.isNotEmpty || openingHours.isNotEmpty;
}