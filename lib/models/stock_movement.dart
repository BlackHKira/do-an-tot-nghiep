// lib/models/stock_movement.dart
// Model biểu diễn một bản ghi biến động tồn kho trong collection `stock_movements`.

import 'package:cloud_firestore/cloud_firestore.dart';

class StockMovement {
  const StockMovement({
    required this.id,
    required this.productId,
    required this.type,
    required this.quantity,
    required this.reason,
    required this.actorId,
    this.referenceId,
    this.requiresAdminReview = false,
    this.createdAt,
  });

  final String id;
  final String productId;
  final String type; // 'purchase' (nhập kho), 'adjustment', 'return', 'order_confirm', 'audit_override'
  final int quantity;
  final String reason;
  final String actorId;
  final String? referenceId;
  final bool requiresAdminReview;
  final DateTime? createdAt;

  factory StockMovement.fromFirestore(String id, Map<String, dynamic> data) {
    DateTime? dt;
    final rawTs = data['created_at'];
    if (rawTs is Timestamp) {
      dt = rawTs.toDate();
    }
    return StockMovement(
      id: id,
      productId: data['product_id'] as String? ?? '',
      type: data['type'] as String? ?? 'adjustment',
      quantity: (data['quantity'] as num?)?.toInt() ?? 0,
      reason: data['reason'] as String? ?? '',
      actorId: data['actor_id'] as String? ?? '',
      referenceId: data['reference_id'] as String?,
      requiresAdminReview: data['requires_admin_review'] as bool? ?? false,
      createdAt: dt,
    );
  }

  String get typeLabel {
    switch (type) {
      case 'purchase':
        return 'Nhập kho';
      case 'adjustment':
        return 'Điều chỉnh kho';
      case 'return':
        return 'Hoàn trả kho';
      case 'reserve':
        return 'Giữ chỗ đơn hàng';
      case 'release':
        return 'Huỷ giữ chỗ';
      case 'sale_online':
      case 'order_confirm':
        return 'Xuất bán đơn hàng';
      case 'audit_override':
        return 'Cưỡng chế kiểm kê';
      default:
        return type;
    }
  }
}
