// lib/repositories/admin_repository.dart
// Repository quản trị hệ thống cho Super Admin theo đặc tả §6.1:
// 1. Quản lý user (khóa/mở khóa tài khoản)
// 2. Xem thông tin tất cả cửa hàng
// 3. Tạo/sửa/xóa/khôi phục cửa hàng
// 4. Gán role cho nhân viên, nâng customer -> seller/admin
// 5. Sửa dữ liệu vận hành khi ngoại lệ (break-glass) — mọi hành động ghi audit_logs
// 6. Quản lý cấu hình hệ thống, xem log/audit log

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/audit_log_entry.dart';
import '../models/store_item.dart';
import '../models/store_settings.dart';
import '../models/user_profile.dart';

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepository(FirebaseFirestore.instance);
});

class AdminRepository {
  AdminRepository(this._db);

  final FirebaseFirestore _db;

  // ═══════════════════════════════════════════════════════════════════════════
  // 1 & 4. QUẢN LÝ TÀI KHOẢN & PHÂN QUYỀN (Users & Roles)
  // ═══════════════════════════════════════════════════════════════════════════

  /// Stream toàn bộ danh sách người dùng trong hệ thống (chỉ admin/staff được đọc)
  Stream<List<UserProfile>> allUsersStream() {
    return _db.collection('users').snapshots().map((snap) =>
        snap.docs.map((d) => UserProfile.fromFirestore(d.id, d.data())).toList()
          ..sort((a, b) => a.email.compareTo(b.email)));
  }

  /// Khóa hoặc mở khóa tài khoản người dùng (is_active) + ghi audit_logs
  Future<void> toggleUserActive({
    required String targetUid,
    required String targetEmail,
    required bool currentActive,
    required String reason,
    required String adminUid,
    required String adminEmail,
  }) async {
    final nextActive = !currentActive;
    final action = nextActive ? 'user.unlock' : 'user.lock';

    final batch = _db.batch();
    final userRef = _db.collection('users').doc(targetUid);
    batch.update(userRef, {
      'is_active': nextActive,
      'updated_at': FieldValue.serverTimestamp(),
    });

    final logRef = _db.collection('audit_logs').doc();
    batch.set(logRef, {
      'user_id': adminUid,
      'action': action,
      'target_type': 'user',
      'target_id': targetUid,
      'actor_email': adminEmail,
      'reason': reason.trim().isEmpty ? 'Admin đổi trạng thái tài khoản' : reason.trim(),
      'details': nextActive
          ? 'Mở khóa tài khoản $targetEmail'
          : 'Khóa tài khoản $targetEmail',
      'created_at': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  /// Gán role nhân viên / nâng quyền (customer <-> seller <-> admin) + ghi audit_logs
  Future<void> changeUserRole({
    required String targetUid,
    required String targetEmail,
    required UserRole oldRole,
    required UserRole newRole,
    required String reason,
    required String adminUid,
    required String adminEmail,
  }) async {
    final batch = _db.batch();
    final userRef = _db.collection('users').doc(targetUid);
    batch.update(userRef, {
      'role': newRole.name,
      'updated_at': FieldValue.serverTimestamp(),
    });

    final logRef = _db.collection('audit_logs').doc();
    batch.set(logRef, {
      'user_id': adminUid,
      'action': 'user.role_change',
      'target_type': 'user',
      'target_id': targetUid,
      'actor_email': adminEmail,
      'reason': reason.trim().isEmpty ? 'Admin phân quyền tài khoản' : reason.trim(),
      'details': 'Chuyển vai trò $targetEmail: ${oldRole.name.toUpperCase()} -> ${newRole.name.toUpperCase()}',
      'created_at': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 2 & 3. QUẢN LÝ CỬA HÀNG (Stores & Branches)
  // ═══════════════════════════════════════════════════════════════════════════

  /// Stream danh sách tất cả cửa hàng / chi nhánh
  Stream<List<StoreItem>> allStoresStream() {
    return _db.collection('stores').snapshots().map((snap) =>
        snap.docs.map((d) => StoreItem.fromFirestore(d.id, d.data())).toList()
          ..sort((a, b) => a.name.compareTo(b.name)));
  }

  /// Tạo hoặc sửa thông tin cửa hàng + ghi audit_logs
  Future<void> saveStore({
    required String? storeId,
    required String name,
    required String code,
    required String phone,
    required String address,
    required String openingHours,
    required String managerName,
    required bool isActive,
    required String adminUid,
    required String adminEmail,
  }) async {
    final isNew = storeId == null || storeId.isEmpty;
    final docRef = isNew ? _db.collection('stores').doc() : _db.collection('stores').doc(storeId);
    final sid = docRef.id;

    final batch = _db.batch();
    final data = {
      'name': name.trim(),
      'code': code.trim().toUpperCase(),
      'phone': phone.trim(),
      'address': address.trim(),
      'opening_hours': openingHours.trim(),
      'manager_name': managerName.trim(),
      'is_active': isActive,
      'is_deleted': false,
      'updated_at': FieldValue.serverTimestamp(),
    };
    if (isNew) {
      data['created_at'] = FieldValue.serverTimestamp();
      batch.set(docRef, data);
    } else {
      batch.update(docRef, data);
    }

    final logRef = _db.collection('audit_logs').doc();
    batch.set(logRef, {
      'user_id': adminUid,
      'action': isNew ? 'store.create' : 'store.update',
      'target_type': 'store',
      'target_id': sid,
      'actor_email': adminEmail,
      'details': isNew ? 'Tạo mới chi nhánh $name ($code)' : 'Cập nhật chi nhánh $name',
      'created_at': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  /// Xoá mềm cửa hàng (chuyển vào thùng rác is_deleted = true) + ghi audit_logs
  Future<void> deleteStore({
    required String storeId,
    required String storeName,
    required String adminUid,
    required String adminEmail,
    required String reason,
  }) async {
    final batch = _db.batch();
    final storeRef = _db.collection('stores').doc(storeId);
    batch.update(storeRef, {
      'is_deleted': true,
      'is_active': false,
      'updated_at': FieldValue.serverTimestamp(),
    });

    final logRef = _db.collection('audit_logs').doc();
    batch.set(logRef, {
      'user_id': adminUid,
      'action': 'store.delete',
      'target_type': 'store',
      'target_id': storeId,
      'actor_email': adminEmail,
      'reason': reason.trim().isEmpty ? 'Admin tạm đóng và xoá cửa hàng' : reason.trim(),
      'details': 'Chuyển cửa hàng $storeName vào thùng rác',
      'created_at': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  /// Khôi phục cửa hàng từ thùng rác + ghi audit_logs
  Future<void> restoreStore({
    required String storeId,
    required String storeName,
    required String adminUid,
    required String adminEmail,
  }) async {
    final batch = _db.batch();
    final storeRef = _db.collection('stores').doc(storeId);
    batch.update(storeRef, {
      'is_deleted': false,
      'is_active': true,
      'updated_at': FieldValue.serverTimestamp(),
    });

    final logRef = _db.collection('audit_logs').doc();
    batch.set(logRef, {
      'user_id': adminUid,
      'action': 'store.restore',
      'target_type': 'store',
      'target_id': storeId,
      'actor_email': adminEmail,
      'details': 'Khôi phục hoạt động cho cửa hàng $storeName',
      'created_at': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  /// Khởi tạo dữ liệu mẫu nếu danh sách stores trống
  Future<void> seedInitialStoresIfEmpty(String adminUid, String adminEmail) async {
    final snap = await _db.collection('stores').limit(1).get();
    if (snap.docs.isNotEmpty) return;

    final initialStores = [
      {
        'id': 'store-main',
        'name': 'DHH Shop - Trụ sở chính Hà Nội',
        'code': 'DHH-HN01',
        'phone': '0987654321',
        'address': '123 Đường Cầu Giấy, Phường Quan Hoa, Quận Cầu Giấy, Hà Nội',
        'opening_hours': '08:00 - 21:30 (Thứ 2 - CN)',
        'manager_name': 'Nguyễn Văn Quản Trị',
        'is_active': true,
        'is_deleted': false,
      },
      {
        'id': 'store-hcm',
        'name': 'DHH Shop - Chi nhánh TP. Hồ Chí Minh',
        'code': 'DHH-HCM01',
        'phone': '0912345678',
        'address': '456 Đường Lê Văn Sỹ, Phường 14, Quận 3, TP. Hồ Chí Minh',
        'opening_hours': '08:30 - 21:30 (Thứ 2 - CN)',
        'manager_name': 'Trần Bán Hàng',
        'is_active': true,
        'is_deleted': false,
      },
      {
        'id': 'store-dn',
        'name': 'DHH Shop - Chi nhánh Đà Nẵng',
        'code': 'DHH-DN01',
        'phone': '0934567890',
        'address': '789 Đường Nguyễn Văn Linh, Phường Nam Dương, Quận Hải Châu, Đà Nẵng',
        'opening_hours': '08:00 - 21:00 (Thứ 2 - T7)',
        'manager_name': 'Lê Thủ Kho',
        'is_active': true,
        'is_deleted': false,
      },
    ];

    for (final s in initialStores) {
      final docId = s['id'] as String;
      final copy = Map<String, dynamic>.from(s)..remove('id');
      copy['created_at'] = FieldValue.serverTimestamp();
      copy['updated_at'] = FieldValue.serverTimestamp();
      await _db.collection('stores').doc(docId).set(copy);
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 5. CAN THIỆP NGOẠI LỆ BREAK-GLASS (§6.1)
  // ═══════════════════════════════════════════════════════════════════════════

  /// Sửa giá sản phẩm khẩn cấp khi có ngoại lệ / sai sót niêm yết
  Future<void> overrideProductPrice({
    required String productId,
    required String productName,
    required num oldPrice,
    required num newPrice,
    required String reason,
    required String adminUid,
    required String adminEmail,
  }) async {
    final batch = _db.batch();
    final prodRef = _db.collection('products').doc(productId);
    batch.update(prodRef, {
      'price': newPrice,
      'updated_at': FieldValue.serverTimestamp(),
    });

    final logRef = _db.collection('audit_logs').doc();
    batch.set(logRef, {
      'user_id': adminUid,
      'action': 'break_glass.product_price',
      'target_type': 'product',
      'target_id': productId,
      'actor_email': adminEmail,
      'reason': reason.trim(),
      'details': 'Cưỡng chế giá "$productName": ${oldPrice.toInt()} đ -> ${newPrice.toInt()} đ',
      'created_at': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  /// Cưỡng chế điều chỉnh số lượng tồn kho khẩn cấp khi kiểm kho sai lệch
  Future<void> overrideInventoryStock({
    required String productId,
    required String productName,
    required int oldStock,
    required int newStock,
    required String reason,
    required String adminUid,
    required String adminEmail,
  }) async {
    final batch = _db.batch();
    final invRef = _db.collection('inventory').doc(productId);
    batch.set(
      invRef,
      {
        'product_id': productId,
        'store_id': 'store-main',
        'stock_on_hand': newStock,
        'stock_available': newStock,
        'stock_reserved': 0,
        'updated_at': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    // Ghi stock_movements để đối soát
    final moveRef = _db.collection('stock_movements').doc();
    batch.set(moveRef, {
      'product_id': productId,
      'type': 'audit_override',
      'delta': newStock - oldStock,
      'quantity': newStock,
      'reason': '[Break-Glass §6.1] $reason',
      'actor_id': adminUid,
      'created_at': FieldValue.serverTimestamp(),
    });

    final logRef = _db.collection('audit_logs').doc();
    batch.set(logRef, {
      'user_id': adminUid,
      'action': 'break_glass.inventory_stock',
      'target_type': 'inventory',
      'target_id': productId,
      'actor_email': adminEmail,
      'reason': reason.trim(),
      'details': 'Cưỡng chế tồn kho "$productName": $oldStock -> $newStock cái',
      'created_at': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  /// Can thiệp trạng thái đơn hàng khẩn cấp (xử lý tranh chấp, huỷ cưỡng chế)
  Future<void> overrideOrderStatus({
    required String orderId,
    required String shortCode,
    required String oldStatus,
    required String newStatus,
    required String reason,
    required String adminUid,
    required String adminEmail,
  }) async {
    final batch = _db.batch();
    final orderRef = _db.collection('orders').doc(orderId);
    batch.update(orderRef, {
      'status': newStatus,
      'updated_at': FieldValue.serverTimestamp(),
    });

    final logRef = _db.collection('audit_logs').doc();
    batch.set(logRef, {
      'user_id': adminUid,
      'action': 'break_glass.order_override',
      'target_type': 'order',
      'target_id': orderId,
      'actor_email': adminEmail,
      'reason': reason.trim(),
      'details': 'Cưỡng chế trạng thái đơn $shortCode: $oldStatus -> $newStatus',
      'created_at': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 6. CẤU HÌNH HỆ THỐNG & NHẬT KÝ AUDIT LOG (§6.1)
  // ═══════════════════════════════════════════════════════════════════════════

  /// Stream cấu hình cửa hàng settings/store
  Stream<StoreSettings> storeSettingsStream() {
    return _db.collection('settings').doc('store').snapshots().map((doc) =>
        doc.exists ? StoreSettings.fromFirestore(doc.data()!) : const StoreSettings());
  }

  /// Cập nhật cấu hình cửa hàng + ghi audit_logs
  Future<void> updateStoreSettings({
    required String name,
    required String phone,
    required String address,
    required String openingHours,
    required num deliveryFeeFlat,
    required String bankBin,
    required String bankAccountNo,
    required String bankAccountName,
    required String adminUid,
    required String adminEmail,
    required String reason,
  }) async {
    final batch = _db.batch();
    final settingsRef = _db.collection('settings').doc('store');
    batch.set(
      settingsRef,
      {
        'name': name.trim(),
        'phone': phone.trim(),
        'address': address.trim(),
        'opening_hours': openingHours.trim(),
        'delivery_fee_flat': deliveryFeeFlat,
        'bank_bin': bankBin.trim(),
        'bank_account_no': bankAccountNo.trim(),
        'bank_account_name': bankAccountName.trim().toUpperCase(),
        'updated_at': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    final logRef = _db.collection('audit_logs').doc();
    batch.set(logRef, {
      'user_id': adminUid,
      'action': 'settings.update',
      'target_type': 'settings',
      'target_id': 'store',
      'actor_email': adminEmail,
      'reason': reason.trim().isEmpty ? 'Admin cập nhật cấu hình hệ thống' : reason.trim(),
      'details': 'Cập nhật hotline ($phone), phí ship ($deliveryFeeFlat đ), STK ($bankAccountNo)',
      'created_at': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  /// Stream toàn bộ nhật ký Audit Log (xếp theo thời gian mới nhất lên đầu)
  Stream<List<AuditLogEntry>> auditLogsStream({int limit = 100}) {
    return _db
        .collection('audit_logs')
        .orderBy('created_at', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => AuditLogEntry.fromFirestore(d.id, d.data())).toList());
  }
}
