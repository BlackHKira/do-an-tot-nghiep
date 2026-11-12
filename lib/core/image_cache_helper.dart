// lib/core/image_cache_helper.dart
// Bộ nhớ đệm (LRU Cache) cho dữ liệu ảnh Base64 đã giải mã sang Uint8List.
// Giúp tránh gọi `base64Decode()` lặp lại trên UI thread ở mỗi lần widget rebuild
// và giữ nguyên tham chiếu `Uint8List` để `MemoryImage` của Flutter tận dụng tối đa ImageCache.

import 'dart:collection';
import 'dart:convert';
import 'dart:typed_data';

class Base64ImageCache {
  Base64ImageCache._();

  /// Số lượng ảnh Base64 tối đa lưu trong bộ nhớ đệm (LRU).
  static const int maxEntries = 250;

  static final LinkedHashMap<String, Uint8List> _cache =
      LinkedHashMap<String, Uint8List>();

  /// Lưu vết các chuỗi không hợp lệ để không lặp lại try/catch tốn CPU.
  static final Set<int> _invalidHashes = <int>{};

  /// Trích xuất URL hoặc chuỗi Base64 sạch từ chuỗi người dùng dán vào
  /// (hỗ trợ cả thẻ `<img src="...">`, Markdown `![](...)`, ngoặc kép, khoảng trắng/xuống dòng).
  static String normalizeImageInput(String raw) {
    var s = raw.trim();
    if (s.isEmpty) return '';

    // 1. Nếu dán cả thẻ HTML <img ... src="..." ...>
    final htmlSrcMatch =
        RegExp(r'''src\s*=\s*["']([^"']+)["']''', caseSensitive: false)
            .firstMatch(s);
    if (htmlSrcMatch != null) {
      s = htmlSrcMatch.group(1)!.trim();
    } else {
      // 2. Nếu dán cú pháp Markdown ![alt](url)
      final mdMatch = RegExp(r'!\[[^\]]*\]\(([^)]+)\)').firstMatch(s);
      if (mdMatch != null) {
        s = mdMatch.group(1)!.trim();
      }
    }

    // 3. Gỡ dấu ngoặc kép hoặc ngoặc đơn bao ngoài (nếu có)
    if ((s.startsWith('"') && s.endsWith('"')) ||
        (s.startsWith("'") && s.endsWith("'"))) {
      s = s.substring(1, s.length - 1).trim();
    }

    // 4. Đường dẫn bắt đầu bằng // (protocol-relative URL)
    if (s.startsWith('//')) {
      s = 'https:$s';
    } else if (RegExp(r'^www\.[a-zA-Z0-9\-]+\.').hasMatch(s)) {
      s = 'https://$s';
    }

    // 5. Nếu dán link trung gian Google Images (`.../imgres?imgurl=...` hoặc `.../url?url=...`)
    if (s.startsWith('http://') || s.startsWith('https://')) {
      final uri = Uri.tryParse(s);
      if (uri != null) {
        final embeddedUrl = uri.queryParameters['imgurl'] ??
            ((uri.host.contains('google.') && uri.path == '/url')
                ? (uri.queryParameters['url'] ?? uri.queryParameters['q'])
                : null);
        if (embeddedUrl != null &&
            (embeddedUrl.startsWith('http://') ||
                embeddedUrl.startsWith('https://') ||
                embeddedUrl.startsWith('data:image/'))) {
          s = embeddedUrl.trim();
        }
      }
    }

    return s;
  }

  /// Giải mã chuỗi Base64 (hoặc Data URI `data:image/...;base64,...`) sang [Uint8List]
  /// có lưu đệm LRU. Trả về `null` nếu chuỗi rỗng hoặc không phải Base64 hợp lệ.
  static Uint8List? decode(String? raw) {
    if (raw == null) return null;
    final trimmed = normalizeImageInput(raw);
    if (trimmed.isEmpty) return null;

    // Không phải Base64 nếu là URL hoặc đường dẫn asset
    if (trimmed.startsWith('http://') ||
        trimmed.startsWith('https://') ||
        trimmed.startsWith('assets/') ||
        trimmed.startsWith('/assets/') ||
        trimmed.startsWith('blob:')) {
      return null;
    }

    // Kiểm tra nhanh nếu chuỗi đã từng bị đánh dấu lỗi giải mã
    final rawHash = trimmed.hashCode;
    if (_invalidHashes.contains(rawHash)) return null;

    // Nếu đã có trong LRU cache: đưa lên đầu (most-recently-used) và trả về ngay O(1)
    final existing = _cache.remove(trimmed);
    if (existing != null) {
      _cache[trimmed] = existing;
      return existing;
    }

    try {
      var clean =
          trimmed.contains(',') ? trimmed.split(',').last.trim() : trimmed;
      // Loại bỏ mọi khoảng trắng, xuống dòng (\r, \n, space) và chuẩn hoá URL-safe Base64
      clean = clean
          .replaceAll(RegExp(r'\s+'), '')
          .replaceAll('-', '+')
          .replaceAll('_', '/');

      // Tự động bù dấu '=' padding nếu chuỗi Base64 bị cắt thiếu ở cuối khi copy
      final rem = clean.length % 4;
      if (rem == 1) {
        // Độ dài chia 4 dư 1 không bao giờ hợp lệ trong chuẩn Base64 -> cắt ký tự thừa cuối
        clean = clean.substring(0, clean.length - 1);
      } else if (rem == 2) {
        clean = '$clean==';
      } else if (rem == 3) {
        clean = '$clean=';
      }

      final bytes = base64Decode(clean);
      if (!isValidImageBytes(bytes)) {
        _invalidHashes.add(rawHash);
        return null;
      }

      if (_cache.length >= maxEntries) {
        _cache.remove(_cache.keys.first);
      }
      _cache[trimmed] = bytes;
      return bytes;
    } catch (_) {
      if (_invalidHashes.length > 500) {
        _invalidHashes.clear();
      }
      _invalidHashes.add(rawHash);
      return null;
    }
  }

  /// Trả về thông báo lỗi cụ thể nếu chuỗi Base64 bị thiếu đầu, thiếu đuôi, hoặc hỏng cấu trúc giữa.
  static String? diagnoseBase64Error(String? raw) {
    if (raw == null) return 'Chuỗi ảnh trống.';
    final trimmed = normalizeImageInput(raw);
    if (trimmed.isEmpty) return 'Chuỗi ảnh trống.';

    var clean =
        trimmed.contains(',') ? trimmed.split(',').last.trim() : trimmed;
    clean = clean
        .replaceAll(RegExp(r'\s+'), '')
        .replaceAll('-', '+')
        .replaceAll('_', '/');

    if (clean.length < 16) {
      return 'Chuỗi Base64 quá ngắn hoặc bị cắt thiếu.';
    }

    final rem = clean.length % 4;
    if (rem == 1) {
      clean = clean.substring(0, clean.length - 1);
    } else if (rem == 2) {
      clean = '$clean==';
    } else if (rem == 3) {
      clean = '$clean=';
    }

    Uint8List bytes;
    try {
      bytes = base64Decode(clean);
    } catch (_) {
      return 'Chuỗi không đúng định dạng Base64 hoặc URL (cần bắt đầu bằng https:// hoặc data:image/...).';
    }

    if (bytes.length < 4) {
      return 'Dữ liệu ảnh quá ngắn.';
    }

    // Kiểm tra chữ ký đầu file
    final looksLikeHeader = _hasSupportedImageHeader(bytes);
    if (!looksLikeHeader) {
      return 'Thiếu phần đầu của ảnh Base64! Hãy copy lại toàn bộ chuỗi từ đầu ("data:image/..." hoặc "/9j/...", "iVBOR...") thay vì chỉ copy phần cuối.';
    }

    if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
      if (!_isValidJpegStructure(bytes)) {
        return 'Dữ liệu Base64 JPEG bị cắt thiếu ở giữa hoặc ở cuối (cấu trúc/luồng JPEG không nguyên vẹn, không thể giải mã ảnh). Hãy dùng "Sao chép hình ảnh / Lưu ảnh" rồi bấm "Tải ảnh từ máy".';
      }
    } else if (bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      if (!_hasPngIend(bytes)) {
        return 'Dữ liệu Base64 PNG bị cắt thiếu phần cuối (thiếu khối IEND).';
      }
    }

    return null;
  }

  static bool _hasSupportedImageHeader(Uint8List bytes) {
    if (bytes.length < 4) return false;
    // 1. PNG: 89 50 4E 47
    if (bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return true;
    }
    // 2. JPEG: FF D8 FF
    if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
      return true;
    }
    // 3. GIF: 'GIF8'
    if (bytes[0] == 0x47 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x38) {
      return true;
    }
    // 4. WebP: 'RIFF' .... 'WEBP'
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return true;
    }
    // 5. BMP: 'BM'
    if (bytes[0] == 0x42 && bytes[1] == 0x4D) {
      return true;
    }
    // 6. ICO: 00 00 01 00
    if (bytes[0] == 0x00 &&
        bytes[1] == 0x00 &&
        bytes[2] == 0x01 &&
        bytes[3] == 0x00) {
      return true;
    }
    return false;
  }

  /// Kiểm tra chữ ký đầu file (Magic Bytes) và cấu trúc khung ảnh JPEG/PNG
  /// để ngăn chặn việc lưu chuỗi Base64 bị cắt thiếu phần đầu, phần giữa hoặc phần cuối.
  static bool isValidImageBytes(Uint8List bytes) {
    if (!_hasSupportedImageHeader(bytes)) return false;

    if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
      return _isValidJpegStructure(bytes);
    }

    if (bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return _hasPngIend(bytes);
    }

    return true;
  }

  static bool _hasPngIend(Uint8List bytes) {
    if (bytes.length < 24) return false;
    // Kiểm tra sự tồn tại của marker chunk IEND (0x49 0x45 0x4E 0x44)
    for (int i = 8; i <= bytes.length - 4; i++) {
      if (bytes[i] == 0x49 &&
          bytes[i + 1] == 0x45 &&
          bytes[i + 2] == 0x4E &&
          bytes[i + 3] == 0x44) {
        return true;
      }
    }
    return false;
  }

  static bool _isValidJpegStructure(Uint8List bytes) {
    if (bytes.length < 16) return false;
    if (bytes[0] != 0xFF || bytes[1] != 0xD8) return false;

    int i = 2;
    bool seenSos = false;

    while (i < bytes.length) {
      if (bytes[i] != 0xFF) return false;
      while (i < bytes.length && bytes[i] == 0xFF) {
        i++;
      }
      if (i >= bytes.length) return false;

      final marker = bytes[i++];
      if (marker == 0x00) continue;
      if (marker == 0xD9) return seenSos; // EOI
      if (marker == 0xD8 ||
          (marker >= 0xD0 && marker <= 0xD7) ||
          marker == 0x01) {
        continue;
      }

      if (i + 2 > bytes.length) return false;
      final segLen = (bytes[i] << 8) | bytes[i + 1];
      if (segLen < 2 || i + segLen > bytes.length) return false;

      if (marker == 0xC4) {
        int pos = i + 2;
        final end = i + segLen;
        while (pos < end) {
          if (pos + 17 > end) return false;
          pos++; // tc_th
          int sumCounts = 0;
          for (int k = 0; k < 16; k++) {
            sumCounts += bytes[pos++];
          }
          if (pos + sumCounts > end) return false;
          pos += sumCounts;
        }
      }

      i += segLen;

      if (marker == 0xDA) {
        seenSos = true;
        while (i < bytes.length) {
          if (bytes[i] != 0xFF) {
            i++;
            continue;
          }
          int j = i;
          while (j < bytes.length && bytes[j] == 0xFF) {
            j++;
          }
          if (j >= bytes.length) return false;
          final scanMarker = bytes[j];
          if (scanMarker == 0x00 ||
              (scanMarker >= 0xD0 && scanMarker <= 0xD7)) {
            i = j + 1;
            continue;
          }
          if (scanMarker == 0xD9) {
            return true;
          }
          if (scanMarker == 0xDA ||
              scanMarker == 0xC4 ||
              scanMarker == 0xDD ||
              scanMarker == 0xDB ||
              scanMarker == 0xFE ||
              (scanMarker >= 0xE0 && scanMarker <= 0xEF)) {
            i = j - 1;
            break;
          }
          // Byte FF không hợp lệ trong luồng dữ liệu JPEG -> luồng bị hỏng / mất đoạn giữa
          return false;
        }
      }
    }

    return false;
  }

  /// Xoá toàn bộ bộ nhớ đệm ảnh Base64 (dùng khi cần giải phóng RAM hoặc trong test).
  static void clear() {
    _cache.clear();
    _invalidHashes.clear();
  }
}

