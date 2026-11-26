// lib/core/vn_locations.dart
// Danh mục 63 Tỉnh/Thành phố & Quận/Huyện/Thị xã Việt Nam kèm phân loại Nội thành / Ngoại thành.
// Dùng chung cho Form địa chỉ (Account & Checkout), Tính phí ship (DeliveryZone) và Admin Settings.

import 'format.dart';

class VnDistrictOption {
  const VnDistrictOption(this.name, {this.isInnerCity = false});

  final String name;
  final bool isInnerCity;

  String get zoneTag => isInnerCity ? 'Nội thành' : 'Ngoại thành';
}

class VnLocations {
  const VnLocations._();

  static const String innerCityScope = 'Nội thành';
  static const String outerCityScope = 'Ngoại thành';

  static const Set<String> majorFreeShipCities = {
    'Hà Nội',
    'TP. Hồ Chí Minh',
    'Đà Nẵng',
  };

  /// Danh sách quận nội thành chuẩn của 5 thành phố trực thuộc Trung ương.
  static const Map<String, Set<String>> _majorInnerDistricts = {
    'Hà Nội': {
      'Ba Đình',
      'Hoàn Kiếm',
      'Đống Đa',
      'Hai Bà Trưng',
      'Cầu Giấy',
      'Thanh Xuân',
      'Tây Hồ',
      'Hoàng Mai',
      'Long Biên',
      'Nam Từ Liêm',
      'Bắc Từ Liêm',
      'Hà Đông',
    },
    'TP. Hồ Chí Minh': {
      'TP. Thủ Đức',
      'Quận 1',
      'Quận 3',
      'Quận 4',
      'Quận 5',
      'Quận 6',
      'Quận 7',
      'Quận 8',
      'Quận 10',
      'Quận 11',
      'Quận 12',
      'Bình Thạnh',
      'Gò Vấp',
      'Phú Nhuận',
      'Tân Bình',
      'Tân Phú',
      'Bình Tân',
    },
    'Đà Nẵng': {
      'Hải Châu',
      'Thanh Khê',
      'Sơn Trà',
      'Ngũ Hành Sơn',
      'Liên Chiểu',
      'Cẩm Lệ',
    },
    'Hải Phòng': {
      'Hồng Bàng',
      'Ngô Quyền',
      'Lê Chân',
      'Hải An',
      'Kiến An',
      'Đồ Sơn',
      'Dương Kinh',
    },
    'Cần Thơ': {
      'Ninh Kiều',
      'Bình Thủy',
      'Cái Răng',
      'Ô Môn',
      'Thốt Nốt',
    },
  };

  /// Danh mục 63 Tỉnh/Thành phố (ưu tiên 5 TP trực thuộc TW lên đầu, sau đó A-Z).
  static const Map<String, List<String>> provinceDistricts = {
    'Hà Nội': [
      'Ba Đình', 'Hoàn Kiếm', 'Đống Đa', 'Hai Bà Trưng', 'Cầu Giấy',
      'Thanh Xuân', 'Tây Hồ', 'Hoàng Mai', 'Long Biên', 'Nam Từ Liêm',
      'Bắc Từ Liêm', 'Hà Đông',
      'Gia Lâm', 'Đông Anh', 'Thanh Trì', 'Hoài Đức', 'Đan Phượng',
      'Thường Tín', 'Sóc Sơn', 'Mê Linh', 'Thị xã Sơn Tây', 'Chương Mỹ',
      'Thanh Oai', 'Thạch Thất', 'Quốc Oai', 'Phúc Thọ', 'Ứng Hòa',
      'Mỹ Đức', 'Phú Xuyên', 'Ba Vì',
    ],
    'TP. Hồ Chí Minh': [
      'Quận 1', 'Quận 3', 'Quận 4', 'Quận 5', 'Quận 6', 'Quận 7', 'Quận 8',
      'Quận 10', 'Quận 11', 'Quận 12', 'Bình Thạnh', 'Gò Vấp', 'Phú Nhuận',
      'Tân Bình', 'Tân Phú', 'Bình Tân', 'TP. Thủ Đức',
      'Bình Chánh', 'Hóc Môn', 'Củ Chi', 'Nhà Bè', 'Cần Giờ',
    ],
    'Đà Nẵng': [
      'Hải Châu', 'Thanh Khê', 'Sơn Trà', 'Ngũ Hành Sơn', 'Liên Chiểu',
      'Cẩm Lệ', 'Hòa Vang', 'Hoàng Sa',
    ],
    'Hải Phòng': [
      'Hồng Bàng', 'Ngô Quyền', 'Lê Chân', 'Hải An', 'Kiến An', 'Đồ Sơn',
      'Dương Kinh', 'Thủy Nguyên', 'An Dương', 'An Lão', 'Kiến Thụy',
      'Tiên Lãng', 'Vĩnh Bảo', 'Cát Hải', 'Bạch Long Vĩ',
    ],
    'Cần Thơ': [
      'Ninh Kiều', 'Bình Thủy', 'Cái Răng', 'Ô Môn', 'Thốt Nốt',
      'Phong Điền', 'Cờ Đỏ', 'Vĩnh Thạnh', 'Thới Lai',
    ],
    'An Giang': [
      'TP. Long Xuyên', 'TP. Châu Đốc', 'TX. Tân Châu', 'TX. Tịnh Biên',
      'An Phú', 'Châu Phú', 'Châu Thành', 'Chợ Mới', 'Phú Tân', 'Thoại Sơn', 'Tri Tôn',
    ],
    'Bà Rịa - Vũng Tàu': [
      'TP. Vũng Tàu', 'TP. Bà Rịa', 'TX. Phú Mỹ', 'Châu Đức', 'Côn Đảo',
      'Đất Đỏ', 'Long Điền', 'Xuyên Mộc',
    ],
    'Bắc Giang': [
      'TP. Bắc Giang', 'TX. Việt Yên', 'Hiệp Hòa', 'Lạng Giang', 'Lục Nam',
      'Lục Ngạn', 'Sơn Động', 'Tân Yên', 'Yên Dũng', 'Yên Thế',
    ],
    'Bắc Kạn': [
      'TP. Bắc Kạn', 'Ba Bể', 'Bạch Thông', 'Chợ Đồn', 'Chợ Mới',
      'Na Rì', 'Ngân Sơn', 'Pác Nặm',
    ],
    'Bạc Liêu': [
      'TP. Bạc Liêu', 'TX. Giá Rai', 'Đông Hải', 'Hòa Bình', 'Hồng Dân',
      'Phước Long', 'Vĩnh Lợi',
    ],
    'Bắc Ninh': [
      'TP. Bắc Ninh', 'TP. Từ Sơn', 'TX. Quế Võ', 'TX. Thuận Thành',
      'Gia Bình', 'Lương Tài', 'Tiên Du', 'Yên Phong',
    ],
    'Bến Tre': [
      'TP. Bến Tre', 'Ba Tri', 'Bình Đại', 'Châu Thành', 'Chợ Lách',
      'Giồng Trôm', 'Mỏ Cày Bắc', 'Mỏ Cày Nam', 'Thạnh Phú',
    ],
    'Bình Định': [
      'TP. Quy Nhơn', 'TX. An Nhơn', 'TX. Hoài Nhơn', 'An Lão', 'Hoài Ân',
      'Phù Cát', 'Phù Mỹ', 'Tây Sơn', 'Tuy Phước', 'Vân Canh', 'Vĩnh Thạnh',
    ],
    'Bình Dương': [
      'TP. Thủ Dầu Một', 'TP. Dĩ An', 'TP. Thuận An', 'TP. Tân Uyên',
      'TP. Bến Cát', 'Bàu Bàng', 'Bắc Tân Uyên', 'Dầu Tiếng', 'Phú Giáo',
    ],
    'Bình Phước': [
      'TP. Đồng Xoài', 'TX. Bình Long', 'TX. Chơn Thành', 'TX. Phước Long',
      'Bù Đăng', 'Bù Đốp', 'Bù Gia Mập', 'Đồng Phú', 'Hớn Quản', 'Lộc Ninh', 'Phú Riềng',
    ],
    'Bình Thuận': [
      'TP. Phan Thiết', 'TX. La Gi', 'Bắc Bình', 'Đức Linh', 'Hàm Tân',
      'Hàm Thuận Bắc', 'Hàm Thuận Nam', 'Phú Quý', 'Tánh Linh', 'Tuy Phong',
    ],
    'Cà Mau': [
      'TP. Cà Mau', 'Cái Nước', 'Đầm Dơi', 'Năm Căn', 'Ngọc Hiển',
      'Phú Tân', 'Thới Bình', 'Trần Văn Thời', 'U Minh',
    ],
    'Cao Bằng': [
      'TP. Cao Bằng', 'Bảo Lạc', 'Bảo Lâm', 'Hạ Lang', 'Hà Quảng',
      'Hòa An', 'Nguyên Bình', 'Quảng Hòa', 'Thạch An', 'Trùng Khánh',
    ],
    'Đắk Lắk': [
      'TP. Buôn Ma Thuột', 'TX. Buôn Hồ', 'Buôn Đôn', 'Cư Kuin', 'Cư M\'gar',
      'Ea H\'leo', 'Ea Kar', 'Ea Súp', 'Krông Ana', 'Krông Bông',
      'Krông Búk', 'Krông Năng', 'Krông Pắc', 'Lắk', 'M\'Đrắk',
    ],
    'Đắk Nông': [
      'TP. Gia Nghĩa', 'Cư Jút', 'Đắk Glong', 'Đắk Mil', 'Đắk R\'Lấp',
      'Đắk Song', 'Krông Nô', 'Tuy Đức',
    ],
    'Điện Biên': [
      'TP. Điện Biên Phủ', 'TX. Mường Lay', 'Điện Biên', 'Điện Biên Đông',
      'Mường Ảng', 'Mường Chà', 'Mường Nhé', 'Nậm Pồ', 'Tủa Chùa', 'Tuần Giáo',
    ],
    'Đồng Nai': [
      'TP. Biên Hòa', 'TP. Long Khánh', 'Cẩm Mỹ', 'Định Quán', 'Long Thành',
      'Nhơn Trạch', 'Tân Phú', 'Thống Nhất', 'Trảng Bom', 'Vĩnh Cửu', 'Xuân Lộc',
    ],
    'Đồng Tháp': [
      'TP. Cao Lãnh', 'TP. Sa Đéc', 'TP. Hồng Ngự', 'Cao Lãnh', 'Châu Thành',
      'Hồng Ngự', 'Lai Vung', 'Lấp Vò', 'Tam Nông', 'Tân Hồng', 'Thanh Bình', 'Tháp Mười',
    ],
    'Gia Lai': [
      'TP. Pleiku', 'TX. An Khê', 'TX. Ayun Pa', 'Chư Păh', 'Chư Prông',
      'Chư Pưh', 'Chư Sê', 'Đak Đoa', 'Đak Pơ', 'Đức Cơ', 'Ia Grai',
      'Ia Pa', 'KBang', 'Kông Chro', 'Krông Pa', 'Mang Yang', 'Phú Thiện',
    ],
    'Hà Giang': [
      'TP. Hà Giang', 'Bắc Mê', 'Bắc Quang', 'Đồng Văn', 'Hoàng Su Phì',
      'Mèo Vạc', 'Quản Bạ', 'Quang Bình', 'Vị Xuyên', 'Xín Mần', 'Yên Minh',
    ],
    'Hà Nam': [
      'TP. Phủ Lý', 'TX. Duy Tiên', 'Bình Lục', 'Kim Bảng', 'Lý Nhân', 'Thanh Liêm',
    ],
    'Hà Tĩnh': [
      'TP. Hà Tĩnh', 'TX. Hồng Lĩnh', 'TX. Kỳ Anh', 'Cẩm Xuyên', 'Can Lộc',
      'Đức Thọ', 'Hương Khê', 'Hương Sơn', 'Kỳ Anh', 'Lộc Hà', 'Nghi Xuân',
      'Thạch Hà', 'Vũ Quang',
    ],
    'Hải Dương': [
      'TP. Hải Dương', 'TP. Chí Linh', 'TX. Kinh Môn', 'Bình Giang', 'Cẩm Giàng',
      'Gia Lộc', 'Kim Thành', 'Nam Sách', 'Ninh Giang', 'Thanh Hà', 'Thanh Miện', 'Tứ Kỳ',
    ],
    'Hậu Giang': [
      'TP. Vị Thanh', 'TP. Ngã Bảy', 'TX. Long Mỹ', 'Châu Thành',
      'Châu Thành A', 'Long Mỹ', 'Phụng Hiệp', 'Vị Thủy',
    ],
    'Hòa Bình': [
      'TP. Hòa Bình', 'Cao Phong', 'Đà Bắc', 'Kim Bôi', 'Lạc Sơn',
      'Lạc Thủy', 'Lương Sơn', 'Mai Châu', 'Tân Lạc', 'Yên Thủy',
    ],
    'Hưng Yên': [
      'TP. Hưng Yên', 'TX. Mỹ Hào', 'Ân Thi', 'Khoái Châu', 'Kim Động',
      'Phù Cừ', 'Tiên Lữ', 'Văn Giang', 'Văn Lâm', 'Yên Mỹ',
    ],
    'Khánh Hòa': [
      'TP. Nha Trang', 'TP. Cam Ranh', 'TX. Ninh Hòa', 'Cam Lâm', 'Diên Khánh',
      'Khánh Sơn', 'Khánh Vĩnh', 'Trường Sa', 'Vạn Ninh',
    ],
    'Kiên Giang': [
      'TP. Rạch Giá', 'TP. Hà Tiên', 'TP. Phú Quốc', 'An Biên', 'An Minh',
      'Châu Thành', 'Giang Thành', 'Giồng Riềng', 'Gò Quao', 'Hòn Đất',
      'Kiên Hải', 'Kiên Lương', 'Tân Hiệp', 'U Minh Thượng', 'Vĩnh Thuận',
    ],
    'Kon Tum': [
      'TP. Kon Tum', 'Đắk Glei', 'Đắk Hà', 'Đắk Tô', 'Ia H\'Drai',
      'Kon Plông', 'Kon Rẫy', 'Ngọc Hồi', 'Sa Thầy', 'Tu Mơ Rông',
    ],
    'Lai Châu': [
      'TP. Lai Châu', 'Mường Tè', 'Nậm Nhùn', 'Phong Thổ', 'Sìn Hồ',
      'Tam Đường', 'Tân Uyên', 'Than Uyên',
    ],
    'Lâm Đồng': [
      'TP. Đà Lạt', 'TP. Bảo Lộc', 'Bảo Lâm', 'Cát Tiên', 'Đạ Huoai',
      'Đạ Tẻh', 'Đam Rông', 'Di Linh', 'Đơn Dương', 'Đức Trọng', 'Lạc Dương', 'Lâm Hà',
    ],
    'Lạng Sơn': [
      'TP. Lạng Sơn', 'Bắc Sơn', 'Bình Gia', 'Cao Lộc', 'Chi Lăng',
      'Đình Lập', 'Hữu Lũng', 'Lộc Bình', 'Tràng Định', 'Văn Lãng', 'Văn Quan',
    ],
    'Lào Cai': [
      'TP. Lào Cai', 'TX. Sa Pa', 'Bắc Hà', 'Bảo Thắng', 'Bảo Yên',
      'Bát Xát', 'Mường Khương', 'Si Ma Cai', 'Văn Bàn',
    ],
    'Long An': [
      'TP. Tân An', 'TX. Kiến Tường', 'Bến Lức', 'Cần Đước', 'Cần Giuộc',
      'Châu Thành', 'Đức Hòa', 'Đức Huệ', 'Mộc Hóa', 'Tân Hưng', 'Tân Thạnh',
      'Tân Trụ', 'Thạnh Hóa', 'Thủ Thừa', 'Vĩnh Hưng',
    ],
    'Nam Định': [
      'TP. Nam Định', 'Giao Thủy', 'Hải Hậu', 'Mỹ Lộc', 'Nam Trực',
      'Nghĩa Hưng', 'Trực Ninh', 'Vụ Bản', 'Xuân Trường', 'Ý Yên',
    ],
    'Nghệ An': [
      'TP. Vinh', 'TX. Cửa Lò', 'TX. Hoàng Mai', 'TX. Thái Hòa', 'Anh Sơn',
      'Con Cuông', 'Diễn Châu', 'Đô Lương', 'Hưng Nguyên', 'Kỳ Sơn',
      'Nam Đàn', 'Nghi Lộc', 'Nghĩa Đàn', 'Quế Phong', 'Quỳ Châu',
      'Quỳ Hợp', 'Quỳnh Lưu', 'Tân Kỳ', 'Thanh Chương', 'Tương Dương', 'Yên Thành',
    ],
    'Ninh Bình': [
      'TP. Ninh Bình', 'TP. Tam Điệp', 'Gia Viễn', 'Hoa Lư', 'Kim Sơn',
      'Nho Quan', 'Yên Khánh', 'Yên Mô',
    ],
    'Ninh Thuận': [
      'TP. Phan Rang - Tháp Chàm', 'Bác Ái', 'Ninh Hải', 'Ninh Phước',
      'Ninh Sơn', 'Thuận Bắc', 'Thuận Nam',
    ],
    'Phú Thọ': [
      'TP. Việt Trì', 'TX. Phú Thọ', 'Cẩm Khê', 'Đoan Hùng', 'Hạ Hòa',
      'Lâm Thao', 'Phù Ninh', 'Tam Nông', 'Tân Sơn', 'Thanh Ba',
      'Thanh Sơn', 'Thanh Thủy', 'Yên Lập',
    ],
    'Phú Yên': [
      'TP. Tuy Hòa', 'TX. Đông Hòa', 'TX. Sông Cầu', 'Đồng Xuân',
      'Phú Hòa', 'Sơn Hòa', 'Sông Hinh', 'Tây Hòa', 'Tuy An',
    ],
    'Quảng Bình': [
      'TP. Đồng Hới', 'TX. Ba Đồn', 'Bố Trạch', 'Lệ Thủy', 'Minh Hóa',
      'Quảng Ninh', 'Quảng Trạch', 'Tuyên Hóa',
    ],
    'Quảng Nam': [
      'TP. Tam Kỳ', 'TP. Hội An', 'TX. Điện Bàn', 'Bắc Trà My', 'Đại Lộc',
      'Đông Giang', 'Duy Xuyên', 'Hiệp Đức', 'Nam Giang', 'Nam Trà My',
      'Nông Sơn', 'Núi Thành', 'Phú Ninh', 'Phước Sơn', 'Quế Sơn',
      'Tây Giang', 'Thăng Bình', 'Tiên Phước',
    ],
    'Quảng Ngãi': [
      'TP. Quảng Ngãi', 'TX. Đức Phổ', 'Ba Tơ', 'Bình Sơn', 'Lý Sơn',
      'Minh Long', 'Mộ Đức', 'Nghĩa Hành', 'Sơn Hà', 'Sơn Tây',
      'Sơn Tịnh', 'Trà Bồng', 'Tư Nghĩa',
    ],
    'Quảng Ninh': [
      'TP. Hạ Long', 'TP. Cẩm Phả', 'TP. Móng Cái', 'TP. Uông Bí',
      'TX. Đông Triều', 'TX. Quảng Yên', 'Ba Chẽ', 'Bình Liêu', 'Cô Tô',
      'Đầm Hà', 'Hải Hà', 'Tiên Yên', 'Vân Đồn',
    ],
    'Quảng Trị': [
      'TP. Đông Hà', 'TX. Quảng Trị', 'Cam Lộ', 'Cồn Cỏ', 'Đa Krông',
      'Gio Linh', 'Hải Lăng', 'Hướng Hóa', 'Triệu Phong', 'Vĩnh Linh',
    ],
    'Sóc Trăng': [
      'TP. Sóc Trăng', 'TX. Ngã Năm', 'TX. Vĩnh Châu', 'Châu Thành',
      'Cù Lao Dung', 'Kế Sách', 'Long Phú', 'Mỹ Tú', 'Mỹ Xuyên',
      'Thạnh Trị', 'Trần Đề',
    ],
    'Sơn La': [
      'TP. Sơn La', 'Bắc Yên', 'Mai Sơn', 'Mộc Châu', 'Mường La',
      'Phù Yên', 'Quỳnh Nhai', 'Sông Mã', 'Sốp Cộp', 'Thuận Châu',
      'Vân Hồ', 'Yên Châu',
    ],
    'Tây Ninh': [
      'TP. Tây Ninh', 'TX. Hòa Thành', 'TX. Trảng Bàng', 'Bến Cầu',
      'Châu Thành', 'Dương Minh Châu', 'Gò Dầu', 'Tân Biên', 'Tân Châu',
    ],
    'Thái Bình': [
      'TP. Thái Bình', 'Đông Hưng', 'Hưng Hà', 'Kiến Xương', 'Quỳnh Phụ',
      'Thái Thụy', 'Tiền Hải', 'Vũ Thư',
    ],
    'Thái Nguyên': [
      'TP. Thái Nguyên', 'TP. Sông Công', 'TP. Phổ Yên', 'Đại Từ',
      'Định Hóa', 'Đồng Hỷ', 'Phú Bình', 'Phú Lương', 'Võ Nhai',
    ],
    'Thanh Hóa': [
      'TP. Thanh Hóa', 'TP. Sầm Sơn', 'TX. Bỉm Sơn', 'TX. Nghi Sơn',
      'Bá Thước', 'Cẩm Thủy', 'Đông Sơn', 'Hà Trung', 'Hậu Lộc', 'Hoằng Hóa',
      'Lang Chánh', 'Mường Lát', 'Nga Sơn', 'Ngọc Lặc', 'Như Thanh',
      'Như Xuân', 'Nông Cống', 'Quan Hóa', 'Quan Sơn', 'Quảng Xương',
      'Thạch Thành', 'Thiệu Hóa', 'Thọ Xuân', 'Thường Xuân', 'Triệu Sơn',
      'Vĩnh Lộc', 'Yên Định',
    ],
    'Thừa Thiên Huế': [
      'TP. Huế', 'TX. Hương Thủy', 'TX. Hương Trà', 'A Lưới', 'Nam Đông',
      'Phong Điền', 'Phú Lộc', 'Phú Vang', 'Quảng Điền',
    ],
    'Tiền Giang': [
      'TP. Mỹ Tho', 'TP. Gò Công', 'TX. Cai Lậy', 'Cái Bè', 'Cai Lậy',
      'Châu Thành', 'Chợ Gạo', 'Gò Công Đông', 'Gò Công Tây',
      'Tân Phú Đông', 'Tân Phước',
    ],
    'Trà Vinh': [
      'TP. Trà Vinh', 'TX. Duyên Hải', 'Càng Long', 'Cầu Kè', 'Cầu Ngang',
      'Châu Thành', 'Duyên Hải', 'Tiểu Cần', 'Trà Cú',
    ],
    'Tuyên Quang': [
      'TP. Tuyên Quang', 'Chiêm Hóa', 'Hàm Yên', 'Lâm Bình', 'Na Hang',
      'Sơn Dương', 'Yên Sơn',
    ],
    'Vĩnh Long': [
      'TP. Vĩnh Long', 'TX. Bình Minh', 'Bình Tân', 'Long Hồ', 'Mang Thít',
      'Tam Bình', 'Trà Ôn', 'Vũng Liêm',
    ],
    'Vĩnh Phúc': [
      'TP. Vĩnh Yên', 'TP. Phúc Yên', 'Bình Xuyên', 'Lập Thạch', 'Sông Lô',
      'Tam Đảo', 'Tam Dương', 'Vĩnh Tường', 'Yên Lạc',
    ],
    'Yên Bái': [
      'TP. Yên Bái', 'TX. Nghĩa Lộ', 'Lục Yên', 'Mù Cang Chải', 'Trạm Tấu',
      'Trấn Yên', 'Văn Chấn', 'Văn Yên', 'Yên Bình',
    ],
  };

  static List<String> get provinces => provinceDistricts.keys.toList(growable: false);

  /// Chuẩn hoá tên Tỉnh/TP (hỗ trợ viết tắt như HN, HCM, TP.HCM, Sài Gòn, ĐN...).
  static String canonicalProvinceName(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final norm = normalizeSearch(trimmed).replaceAll(RegExp(r'[^a-z0-9 ]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    if (norm.isEmpty) return trimmed;

    if (norm == 'hn' || norm == 'ha noi' || norm == 'tp ha noi' || norm == 'thanh pho ha noi') {
      return 'Hà Nội';
    }
    if (norm == 'hcm' ||
        norm == 'tphcm' ||
        norm == 'tp hcm' ||
        norm == 'ho chi minh' ||
        norm == 'tp ho chi minh' ||
        norm == 'thanh pho ho chi minh' ||
        norm == 'sai gon' ||
        norm == 'saigon') {
      return 'TP. Hồ Chí Minh';
    }
    if (norm == 'dn' || norm == 'da nang' || norm == 'tp da nang') {
      return 'Đà Nẵng';
    }
    if (norm == 'hp' || norm == 'hai phong' || norm == 'tp hai phong') {
      return 'Hải Phòng';
    }
    if (norm == 'ct' || norm == 'can tho' || norm == 'tp can tho') {
      return 'Cần Thơ';
    }

    for (final p in provinces) {
      final pNorm = normalizeSearch(p).replaceAll(RegExp(r'[^a-z0-9 ]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
      if (pNorm == norm || norm.contains(pNorm) || pNorm.contains(norm)) {
        return p;
      }
    }
    return trimmed;
  }

  /// Trả về danh sách Quận/Huyện kèm phân loại Nội thành / Ngoại thành của Tỉnh/TP.
  static List<VnDistrictOption> districtsForProvince(String province) {
    final canonical = canonicalProvinceName(province);
    final rawList = provinceDistricts[canonical];
    if (rawList == null) return const [];
    return rawList
        .map(
          (d) => VnDistrictOption(
            d,
            isInnerCity: isInnerCityDistrict(canonical, d),
          ),
        )
        .toList(growable: false);
  }

  /// Kiểm tra Quận/Huyện có phải Nội thành hay Ngoại thành.
  static bool isInnerCityDistrict(String province, String district) {
    final canonical = canonicalProvinceName(province);
    final normDist = normalizeSearch(district).replaceAll(RegExp(r'[^a-z0-9 ]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    if (normDist.isEmpty) return true;

    if (normDist == 'noi thanh') return true;
    if (normDist == 'ngoai thanh') return false;

    final majorInner = _majorInnerDistricts[canonical];
    if (majorInner != null) {
      for (final inner in majorInner) {
        final innerNorm = normalizeSearch(inner).replaceAll(RegExp(r'[^a-z0-9 ]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
        if (normDist == innerNorm || normDist.contains(innerNorm) || innerNorm.contains(normDist)) {
          return true;
        }
      }
      return false;
    }

    // Với các tỉnh khác: Thành phố trực thuộc tỉnh (TP. ...) là Nội thành, còn lại là Ngoại thành.
    return normDist.startsWith('tp ') || normDist.startsWith('thanh pho ');
  }

  static bool isMajorFreeShipCity(String province) =>
      majorFreeShipCities.contains(canonicalProvinceName(province));
}
