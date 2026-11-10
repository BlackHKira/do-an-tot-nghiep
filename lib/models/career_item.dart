// lib/models/career_item.dart
// Mô hình bài đăng tuyển dụng DHHShop do Admin quản lý.
//
// Trạng thái (status):
// - 'active': Đang tuyển dụng (hiện nhãn Đang tuyển, khách có thể nộp đơn/liên hệ).
// - 'paused': Tạm dừng nhận hồ sơ / Đã tuyển đủ người.

import 'package:cloud_firestore/cloud_firestore.dart';

class CareerItem {
  final String id;
  final String title;
  final String pay;
  final String description;
  final List<String> requirements;
  final String status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const CareerItem({
    required this.id,
    required this.title,
    this.pay = 'Thỏa thuận',
    this.description = '',
    this.requirements = const [],
    this.status = 'active',
    this.createdAt,
    this.updatedAt,
  });

  bool get isActive => status == 'active';
  bool get isPaused => status == 'paused';

  List<CareerRequirement> get parsedRequirements =>
      requirements.map(CareerRequirement.parse).toList();

  factory CareerItem.fromFirestore(String id, Map<String, dynamic> data) {
    List<String> parseReqs(dynamic raw) {
      if (raw is List) {
        return raw.map((e) => e?.toString() ?? '').where((s) => s.isNotEmpty).toList();
      }
      return const [];
    }

    DateTime? parseDate(dynamic raw) {
      if (raw is Timestamp) return raw.toDate();
      if (raw is String) return DateTime.tryParse(raw);
      return null;
    }

    return CareerItem(
      id: id,
      title: data['title'] is String ? data['title'] as String : '',
      pay: data['pay'] is String && (data['pay'] as String).isNotEmpty
          ? data['pay'] as String
          : 'Thỏa thuận',
      description:
          data['description'] is String ? data['description'] as String : '',
      requirements: parseReqs(data['requirements']),
      status: data['status'] is String ? data['status'] as String : 'active',
      createdAt: parseDate(data['created_at']),
      updatedAt: parseDate(data['updated_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title.trim(),
      'pay': pay.trim(),
      'description': description.trim(),
      'requirements': requirements,
      'status': status,
    };
  }

  CareerItem copyWith({
    String? id,
    String? title,
    String? pay,
    String? description,
    List<String>? requirements,
    String? status,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CareerItem(
      id: id ?? this.id,
      title: title ?? this.title,
      pay: pay ?? this.pay,
      description: description ?? this.description,
      requirements: requirements ?? this.requirements,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// Tiêu chí / yêu cầu ứng viên:
/// - [isPositive] = true: Tích xanh (✓ Được làm / Cần có / Nên có)
/// - [isPositive] = false: Dấu x đỏ (✗ Không nên có / Tránh / Không được làm)
class CareerRequirement {
  final String text;
  final bool isPositive;

  const CareerRequirement({
    required this.text,
    this.isPositive = true,
  });

  factory CareerRequirement.parse(dynamic raw) {
    if (raw is Map) {
      final t = raw['text']?.toString() ?? '';
      final pos = raw['is_positive'] ?? raw['positive'];
      return CareerRequirement(
        text: t,
        isPositive: pos is bool ? pos : true,
      );
    }
    final s = raw?.toString().trim() ?? '';
    if (s.startsWith('[x] ') || s.startsWith('[X] ')) {
      return CareerRequirement(text: s.substring(4).trim(), isPositive: false);
    }
    if (s.startsWith('[-] ') || s.startsWith('! ') || s.startsWith('✗ ')) {
      return CareerRequirement(text: s.substring(2).trim(), isPositive: false);
    }
    if (s.startsWith('[v] ') || s.startsWith('[V] ') || s.startsWith('[+] ') || s.startsWith('✓ ')) {
      final idx = s.indexOf(' ');
      return CareerRequirement(
        text: idx != -1 ? s.substring(idx + 1).trim() : s,
        isPositive: true,
      );
    }
    return CareerRequirement(text: s, isPositive: true);
  }

  String toRawString() => isPositive ? text : '[x] $text';

  CareerRequirement copyWith({String? text, bool? isPositive}) {
    return CareerRequirement(
      text: text ?? this.text,
      isPositive: isPositive ?? this.isPositive,
    );
  }

  CareerRequirement toggle() => copyWith(isPositive: !isPositive);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CareerRequirement &&
          runtimeType == other.runtimeType &&
          text == other.text &&
          isPositive == other.isPositive;

  @override
  int get hashCode => text.hashCode ^ isPositive.hashCode;
}
