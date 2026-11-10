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

  /// Giải mã chuỗi Base64 (hoặc Data URI `data:image/...;base64,...`) sang [Uint8List]
  /// có lưu đệm LRU. Trả về `null` nếu chuỗi rỗng hoặc không phải Base64 hợp lệ.
  static Uint8List? decode(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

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
      final clean =
          trimmed.contains(',') ? trimmed.split(',').last.trim() : trimmed;
      final bytes = base64Decode(clean);
      if (bytes.length < 4) {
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

  /// Xoá toàn bộ bộ nhớ đệm ảnh Base64 (dùng khi cần giải phóng RAM hoặc trong test).
  static void clear() {
    _cache.clear();
    _invalidHashes.clear();
  }
}

