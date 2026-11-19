// lib/core/vietqr.dart
// Hỗ trợ chuẩn hóa VietQR theo đặc tả Napas EMVCo & URL Quicklink.

class VietQrHelper {
  const VietQrHelper._();

  /// Tạo link ảnh mã VietQR chuẩn (hỗ trợ hiển thị trực quan qua Image.network)
  static String buildQuickLink({
    required String bankBin,
    required String bankAccountNo,
    required num amount,
    required String content,
    String accountName = '',
  }) {
    final sanitizedBin = bankBin.trim();
    final sanitizedAcc = bankAccountNo.trim();
    final roundedAmount = amount.round();
    final encodedContent = Uri.encodeComponent(content.trim());

    // Sử dụng cổng ảnh PNG của SePay (trả về image/png trực tiếp + CORS *,
    // tránh img.vietqr.io redirect 301 sang .svg khiến Image.network báo lỗi).
    return 'https://qr.sepay.vn/img'
        '?acc=$sanitizedAcc&bank=$sanitizedBin&amount=$roundedAmount'
        '&des=$encodedContent&template=compact';
  }

  /// Sinh chuỗi dữ liệu EMVCo QR code chuẩn Napas (client-side Dart)
  static String generateEmvCoPayload({
    required String bankBin,
    required String bankAccountNo,
    required num amount,
    required String content,
  }) {
    String tlv(String tag, String value) {
      final len = value.length.toString().padLeft(2, '0');
      return '$tag$len$value';
    }

    // Tag 38: Thông tin tài khoản thụ hưởng (Napas)
    final sub00Guid = tlv('00', 'A000000727');
    final sub01BankInfo = tlv('00', bankBin.trim()) + tlv('01', bankAccountNo.trim());
    final sub01Beneficiary = tlv('01', sub01BankInfo);
    final sub02Service = tlv('02', 'QRIBFTTA');
    final tag38 = tlv('38', sub00Guid + sub01Beneficiary + sub02Service);

    final tag00PayloadFormat = tlv('00', '01');
    final tag01PointOfInitiation = tlv('01', '12'); // 12: Động
    final tag53Currency = tlv('53', '704'); // VND
    final tag54Amount = tlv('54', amount.round().toString());
    final tag58Country = tlv('58', 'VN');

    // Tag 62: Thông tin bổ sung (Nội dung chuyển khoản)
    final tag62Content = tlv('08', content.trim());
    final tag62 = tlv('62', tag62Content);

    final rawWithoutCrc = '$tag00PayloadFormat$tag01PointOfInitiation$tag38'
        '$tag53Currency$tag54Amount$tag58Country$tag62'
        '6304';

    final crc = _calculateCrc16(rawWithoutCrc);
    return '$rawWithoutCrc$crc';
  }

  /// Tính mã kiểm tra CRC16-CCITT (Polynomial 0x1021, Init 0xFFFF)
  static String _calculateCrc16(String data) {
    int crc = 0xFFFF;
    final bytes = data.codeUnits;
    for (final byte in bytes) {
      crc ^= (byte << 8);
      for (int i = 0; i < 8; i++) {
        if ((crc & 0x8000) != 0) {
          crc = ((crc << 1) ^ 0x1021) & 0xFFFF;
        } else {
          crc = (crc << 1) & 0xFFFF;
        }
      }
    }
    return crc.toRadixString(16).toUpperCase().padLeft(4, '0');
  }
}
