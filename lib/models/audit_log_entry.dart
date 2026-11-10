// lib/models/audit_log_entry.dart
// Nhật ký kiểm toán audit_logs/{logId} theo đặc tả §6.1, §12.6.
// Lưu trữ bằng chứng mọi can thiệp ngoại lệ, phân quyền, sửa giá, kho, huỷ đơn.
// Không sửa, không xoá được bởi bất kỳ ai (kể cả admin) theo Security Rules.

class AuditLogEntry {
  final String id;
  final String userId;
  final String action;
  final String targetType;
  final String targetId;
  final String? reason;
  final String? details;
  final String? actorEmail;
  final DateTime? createdAt;

  const AuditLogEntry({
    required this.id,
    required this.userId,
    required this.action,
    required this.targetType,
    required this.targetId,
    this.reason,
    this.details,
    this.actorEmail,
    this.createdAt,
  });

  factory AuditLogEntry.fromFirestore(String id, Map<String, dynamic> data) {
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

    return AuditLogEntry(
      id: id,
      userId: data['user_id'] as String? ?? '',
      action: data['action'] as String? ?? 'unknown',
      targetType: data['target_type'] as String? ?? 'system',
      targetId: data['target_id'] as String? ?? '',
      reason: data['reason'] as String?,
      details: data['details'] as String?,
      actorEmail: data['actor_email'] as String?,
      createdAt: parseDate(data['created_at']),
    );
  }
}
