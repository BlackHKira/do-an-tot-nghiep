// lib/repositories/repository_helpers.dart
// Các helper dùng chung trong tầng Repository cho batch chunking,
// audit_logs, stock_movements, lịch sử đơn hàng và đọc tồn kho an toàn.

import 'package:cloud_firestore/cloud_firestore.dart';

/// Ghi một bản ghi bất biến vào `audit_logs` trong cùng [WriteBatch].
void appendAuditLog(
  FirebaseFirestore db,
  WriteBatch batch, {
  required String adminUid,
  String? adminEmail,
  required String action,
  required String targetType,
  required String targetId,
  String? reason,
  required String details,
}) {
  final trimmedReason = reason?.trim();
  batch.set(db.collection('audit_logs').doc(), {
    'user_id': adminUid,
    'actor_email': ?adminEmail,
    'action': action,
    'target_type': targetType,
    'target_id': targetId,
    if (trimmedReason != null && trimmedReason.isNotEmpty)
      'reason': trimmedReason,
    'details': details,
    'created_at': FieldValue.serverTimestamp(),
  });
}

/// Ghi một dòng nhật ký biến động tồn kho vào `stock_movements`.
void appendStockMovement(
  FirebaseFirestore db,
  WriteBatch batch, {
  required String productId,
  required String type,
  required int quantity,
  required String reason,
  required String actorId,
  bool requiresAdminReview = false,
}) {
  batch.set(db.collection('stock_movements').doc(), {
    'product_id': productId,
    'type': type,
    'quantity': quantity,
    'reason': reason,
    'actor_id': actorId,
    if (requiresAdminReview) 'requires_admin_review': true,
    'created_at': FieldValue.serverTimestamp(),
  });
}

/// Ghi một dòng lịch sử chuyển trạng thái vào `orders/{id}/history`.
void appendOrderHistory(
  WriteBatch batch,
  DocumentReference<Map<String, dynamic>> orderRef, {
  required String fromStatus,
  required String toStatus,
  required String actorId,
  String? reason,
}) {
  batch.set(orderRef.collection('history').doc(), {
    'from_status': fromStatus,
    'to_status': toStatus,
    'actor_id': actorId,
    if (reason != null && reason.isNotEmpty) 'reason': reason,
    'created_at': FieldValue.serverTimestamp(),
  });
}

/// Đọc và gộp tổng số lượng theo `productId` từ subcollection `orders/{id}/items`.
Future<Map<String, int>> fetchOrderQtyByProduct(
  DocumentReference<Map<String, dynamic>> orderRef,
) async {
  final itemsSnap = await orderRef.collection('items').get();
  final qtyByProduct = <String, int>{};
  for (final doc in itemsSnap.docs) {
    final data = doc.data();
    final rawPid = data['product_id'] as String?;
    final pid = (rawPid != null && rawPid.isNotEmpty)
        ? rawPid
        : (doc.id.contains('::') ? doc.id.split('::').first : doc.id);
    final qty = (data['quantity'] as num?)?.toInt() ?? 0;
    if (qty > 0) {
      qtyByProduct[pid] = (qtyByProduct[pid] ?? 0) + qty;
    }
  }
  return qtyByProduct;
}

/// Đọc các trường tồn kho chuẩn từ document `inventory/{productId}`.
({int onHand, int reserved, int available}) readInventoryNumbers(
  Map<String, dynamic> data,
) {
  return (
    onHand: (data['stock_on_hand'] as num?)?.toInt() ?? 0,
    reserved: (data['stock_reserved'] as num?)?.toInt() ?? 0,
    available: (data['stock_available'] as num?)?.toInt() ?? 0,
  );
}

/// Thực thi danh sách thao tác ghi trên Firestore theo từng batch an toàn (< 500 ops).
/// [apply] trả về số thao tác đã thêm vào `batch` cho mỗi phần tử (0 nếu bỏ qua).
Future<int> runChunkedBatches<T>(
  FirebaseFirestore db,
  Iterable<T> items, {
  int maxOpsPerBatch = 400,
  required int Function(WriteBatch batch, T item) apply,
}) async {
  var batch = db.batch();
  var opCount = 0;
  var appliedItems = 0;

  for (final item in items) {
    final ops = apply(batch, item);
    if (ops <= 0) continue;
    opCount += ops;
    appliedItems++;
    if (opCount >= maxOpsPerBatch) {
      await batch.commit();
      batch = db.batch();
      opCount = 0;
    }
  }

  if (opCount > 0) {
    await batch.commit();
  }
  return appliedItems;
}
