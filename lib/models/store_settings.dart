 // lib/models/store_settings.dart
// Cấu hình cửa hàng — map doc cố định `settings/store` (api-spec §12.1).
//
// `firestore.rules` cho `match /settings/store` là `allow read: if true` —
// đọc công khai vì cùng doc đó chứa thông tin tài khoản nhận tiền QR.
// Ghi thì chỉ Admin (`allow write: if isAdmin()`).
//
// Phân loại trường đọc kiểu `is X` thay vì ép kiểu trực tiếp: Rules của doc
// này không có hàm validate nào (`allow read`/`allow write` cho cả lượt ghi),
// nên một doc chỉnh tay qua Firebase Console có thể để `opening_hours` dưới
// dạng map thay vì chuỗi. Ép kiểu trực tiếp sẽ ném lỗi giữa lúc build màn,
// còn đọc kiểu `is X` chỉ làm trường đó rỗng.

import 'package:cloud_firestore/cloud_firestore.dart';

class StoreSettings {
  final String name;
  final String phone;
  final String address;
  final String openingHours;
  /// Phí giao dự phòng khi không khớp vùng nào trong `delivery_zones`
  /// (`settings/store.delivery_fee_flat`) — hiện ở màn chi tiết sản phẩm
  /// để khách biết trước khi mua.
  final num deliveryFeeFlat;
  /// Tài khoản nhận tiền VietQR — công khai theo rules `settings/store`.
  /// `bankBin` là mã BIN 6 số của ngân hàng (vd 970436 = Vietcombank).
  final String bankBin;
  final String bankAccountNo;
  final String bankAccountName;
  /// Lần cuối doc được Admin cập nhật.
  final DateTime? updatedAt;

  const StoreSettings({
    this.name = '',
    this.phone = '',
    this.address = '',
    this.openingHours = '',
    this.deliveryFeeFlat = 0,
    this.bankBin = '',
    this.bankAccountNo = '',
    this.bankAccountName = '',
    this.updatedAt,
  });

  factory StoreSettings.fromFirestore(Map<String, dynamic> data) {
    return StoreSettings(
      name: data['name'] is String ? data['name'] as String : '',
      phone: data['phone'] is String ? data['phone'] as String : '',
      address: data['address'] is String ? data['address'] as String : '',
      openingHours: data['opening_hours'] is String
          ? data['opening_hours'] as String
          : '',
      deliveryFeeFlat: (data['delivery_fee_flat'] as num?) ?? 0,
      bankBin: data['bank_bin'] is String ? data['bank_bin'] as String : '',
      bankAccountNo: data['bank_account_no'] is String
          ? data['bank_account_no'] as String
          : '',
      bankAccountName: data['bank_account_name'] is String
          ? data['bank_account_name'] as String
          : '',
      updatedAt: data['updated_at'] is Timestamp
          ? (data['updated_at'] as Timestamp).toDate()
          : null,
    );
  }

  /// Còn dòng nào để hiện không — doc `settings/store` có thể chưa được tạo.
  bool get hasInfo =>
      name.isNotEmpty ||
      phone.isNotEmpty ||
      address.isNotEmpty ||
      openingHours.isNotEmpty;

  /// Có nơi kho bảo hành để đọc không — dùng ở panel bên phải màn chi tiết.
  bool get hasWarehouse => address.isNotEmpty;

  /// Đủ thông tin để dựng mã VietQR chưa.
  bool get hasBankAccount => bankBin.isNotEmpty && bankAccountNo.isNotEmpty;
}
