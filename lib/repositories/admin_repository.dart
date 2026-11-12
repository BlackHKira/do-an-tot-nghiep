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

import '../core/firebase_providers.dart';
import '../core/format.dart';
import '../models/audit_log_entry.dart';
import '../models/career_item.dart';
import '../models/store_item.dart';
import '../models/store_settings.dart';
import '../models/user_profile.dart';
import 'order_repository.dart';

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepository(ref.watch(firestoreProvider));
});

/// Provider đọc trực tiếp hồ sơ Admin đang đăng nhập từ Firestore (`users/{uid}`).
/// Tránh hoàn toàn việc hardcode chuỗi `'admin'` hay `'admin@demo.com'` trong UI.
final currentAdminProfileProvider = StreamProvider<UserProfile?>((ref) {
  final authUser = ref.watch(authStateProvider).value;
  final db = ref.watch(firestoreProvider);
  final uid = authUser?.uid;
  if (uid != null && uid.isNotEmpty) {
    return db.collection('users').doc(uid).snapshots().map((snap) {
      if (!snap.exists || snap.data() == null) return null;
      return UserProfile.fromFirestore(snap.id, snap.data()!);
    });
  }
  return db
      .collection('users')
      .where('role', isEqualTo: 'admin')
      .limit(1)
      .snapshots()
      .map((snap) {
    if (snap.docs.isEmpty) return null;
    final doc = snap.docs.first;
    return UserProfile.fromFirestore(doc.id, doc.data());
  });
});

final careersStreamProvider = StreamProvider<List<CareerItem>>((ref) {
  return ref.watch(adminRepositoryProvider).careersStream();
});

class AdminRepository {
  AdminRepository(this._db);

  final FirebaseFirestore _db;

  /// Đọc thông tin định danh `(uid, email)` của Quản trị viên trực tiếp từ Firestore (`users/{uid}`).
  /// Nếu chưa có `authUid` hoặc tài liệu chưa kịp tải trên phiên hiện tại, hệ thống truy vấn
  /// collection `users` có `role == 'admin'` trong Firestore thay vì hardcode chuỗi tĩnh.
  Future<(String uid, String email)> resolveAdminActor({
    String? authUid,
    String? authEmail,
  }) async {
    final cleanUid = authUid?.trim() ?? '';
    final cleanEmail = authEmail?.trim() ?? '';

    if (cleanUid.isNotEmpty) {
      final doc = await _db.collection('users').doc(cleanUid).get();
      if (doc.exists) {
        final data = doc.data() ?? const <String, dynamic>{};
        final firestoreEmail = (data['email'] as String?)?.trim() ?? '';
        final displayName = (data['display_name'] as String?)?.trim() ?? '';
        return (
          doc.id,
          firestoreEmail.isNotEmpty
              ? firestoreEmail
              : (cleanEmail.isNotEmpty ? cleanEmail : displayName),
        );
      }
      return (cleanUid, cleanEmail);
    }

    final adminQuery = await _db
        .collection('users')
        .where('role', isEqualTo: 'admin')
        .limit(1)
        .get();
    if (adminQuery.docs.isNotEmpty) {
      final doc = adminQuery.docs.first;
      final data = doc.data();
      final firestoreEmail = (data['email'] as String?)?.trim() ?? '';
      final displayName = (data['display_name'] as String?)?.trim() ?? '';
      return (
        doc.id,
        firestoreEmail.isNotEmpty ? firestoreEmail : displayName,
      );
    }

    return (cleanUid, cleanEmail);
  }

  /// Tiện ích đọc nhanh `(uid, email)` của Admin từ `currentAdminProfileProvider` (Firestore stream)
  /// hoặc truy vấn trực tiếp Firestore thông qua `resolveAdminActor`.
  static Future<(String uid, String email)> readAdminActorFromRef(
    WidgetRef ref,
  ) async {
    final cachedProfile = ref.read(currentAdminProfileProvider).value;
    final authUser = ref.read(authStateProvider).value;
    if (cachedProfile != null && cachedProfile.uid.isNotEmpty) {
      final email = cachedProfile.email.trim().isNotEmpty
          ? cachedProfile.email.trim()
          : (authUser?.email?.trim() ?? cachedProfile.displayName.trim());
      return (cachedProfile.uid, email);
    }
    return ref.read(adminRepositoryProvider).resolveAdminActor(
          authUid: authUser?.uid,
          authEmail: authUser?.email,
        );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 1 & 4. QUẢN LÝ TÀI KHOẢN & PHÂN QUYỀN (Users & Roles)
  // ═══════════════════════════════════════════════════════════════════════════

  /// Stream toàn bộ danh sách người dùng trong hệ thống (chỉ admin/staff được đọc)
  Stream<List<UserProfile>> allUsersStream() {
    return _db.collection('users').snapshots().map((snap) =>
        snap.docs.map((d) => UserProfile.fromFirestore(d.id, d.data())).toList()
          ..sort((a, b) => a.email.compareTo(b.email)));
  }

  /// Kiểm tra phân cấp bảo vệ tài khoản Quản trị viên:
  /// 1. Không Admin nào được phép tự khóa hoặc tự hạ quyền của chính mình.
  /// 2. Tài khoản Super Admin gốc (`is_super_admin: true` trên Firestore) là bất khả xâm phạm.
  /// 3. Một Admin phụ (Admin 2, Admin 3...) KHÔNG được phép khóa hay đổi quyền của một Admin khác,
  ///    và chỉ Super Admin gốc mới được phép cấp hoặc thu hồi quyền `admin`.
  Future<void> _verifyAdminHierarchyPermission({
    required String targetUid,
    required String targetEmail,
    required String adminUid,
    required String adminEmail,
    UserRole? newRole,
  }) async {
    if (targetUid == adminUid) {
      throw StateError(
        'Bạn không thể tự khóa hoặc tự thay đổi vai trò của chính tài khoản đang đăng nhập!',
      );
    }

    final targetSnap = await _db.collection('users').doc(targetUid).get();
    final targetData = targetSnap.data() ?? const <String, dynamic>{};
    final targetProfile = UserProfile.fromFirestore(
      targetUid,
      {
        ...targetData,
        if (!targetData.containsKey('email')) 'email': targetEmail,
      },
    );

    if (targetProfile.isRootAdmin) {
      throw StateError(
        'Tài khoản Super Admin gốc (${targetProfile.email}) được bảo vệ tuyệt đối, không ai có quyền khóa hoặc hạ quyền!',
      );
    }

    final callerSnap = await _db.collection('users').doc(adminUid).get();
    final callerData = callerSnap.data() ?? const <String, dynamic>{};
    final callerProfile = UserProfile.fromFirestore(
      adminUid,
      {
        ...callerData,
        if (!callerData.containsKey('email')) 'email': adminEmail,
      },
    );

    if (targetProfile.role == UserRole.admin && !callerProfile.isRootAdmin) {
      throw StateError(
        'Bạn là Quản trị viên được cấp quyền nên không được phép khóa hoặc thay đổi quyền của Quản trị viên khác (${targetProfile.email}). Chỉ Super Admin gốc mới có quyền này!',
      );
    }

    if (newRole == UserRole.admin && !callerProfile.isRootAdmin) {
      throw StateError(
        'Chỉ Super Admin gốc mới có thẩm quyền bổ nhiệm thêm Quản trị viên (Admin) mới!',
      );
    }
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
    await _verifyAdminHierarchyPermission(
      targetUid: targetUid,
      targetEmail: targetEmail,
      adminUid: adminUid,
      adminEmail: adminEmail,
    );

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
    await _verifyAdminHierarchyPermission(
      targetUid: targetUid,
      targetEmail: targetEmail,
      adminUid: adminUid,
      adminEmail: adminEmail,
      newRole: newRole,
    );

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

  /// Đặc cách nâng/gán Hạng thành viên (VIP Override) hoặc trả về tính tự động theo chi tiêu + ghi audit_logs
  Future<void> updateUserTierOverride({
    required String targetUid,
    required String targetEmail,
    required String? tierOverride,
    required String newTierLabel,
    required String reason,
    required String adminUid,
    required String adminEmail,
  }) async {
    final batch = _db.batch();
    final userRef = _db.collection('users').doc(targetUid);
    final isAuto = tierOverride == null ||
        tierOverride.trim().isEmpty ||
        tierOverride == 'auto';

    batch.update(userRef, {
      'tier_override': isAuto ? FieldValue.delete() : tierOverride.trim(),
      'updated_at': FieldValue.serverTimestamp(),
    });

    final logRef = _db.collection('audit_logs').doc();
    batch.set(logRef, {
      'user_id': adminUid,
      'action': 'user.tier_override',
      'target_type': 'user',
      'target_id': targetUid,
      'actor_email': adminEmail,
      'reason': reason.trim().isEmpty
          ? 'Admin cập nhật hạng thành viên đặc cách'
          : reason.trim(),
      'details': isAuto
          ? 'Đặt lại hạng của $targetEmail về Tự động tính theo chi tiêu'
          : 'Gán hạng đặc cách cho $targetEmail: $newTierLabel',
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
    final invDoc = await invRef.get();

    int delta = newStock - oldStock;
    if (!invDoc.exists) {
      batch.set(invRef, {
        'product_id': productId,
        'store_id': 'store-main',
        'stock_on_hand': newStock,
        'stock_available': newStock,
        'stock_reserved': 0,
        'updated_at': FieldValue.serverTimestamp(),
      });
      delta = newStock;
    } else {
      final data = invDoc.data() ?? {};
      final curOnHand = (data['stock_on_hand'] as num?)?.toInt() ?? 0;
      final curReserved = (data['stock_reserved'] as num?)?.toInt() ?? 0;
      final curAvailable = (data['stock_available'] as num?)?.toInt() ?? 0;

      // Bảo toàn bất biến hiệu của firestore.rules:
      // Δavailable == Δon_hand − Δreserved và stock_reserved <= stock_on_hand
      final newAvailable = newStock;
      final deltaAvail = newAvailable - curAvailable;
      final newReserved = curReserved;
      final newOnHand = (curOnHand + deltaAvail) >= newReserved
          ? (curOnHand + deltaAvail)
          : newAvailable + newReserved;
      final effectiveReserved = newOnHand - newAvailable >= 0 ? newOnHand - newAvailable : 0;

      delta = newOnHand - curOnHand;
      batch.update(invRef, {
        'stock_on_hand': newOnHand,
        'stock_reserved': effectiveReserved,
        'stock_available': curAvailable + (newOnHand - curOnHand) - (effectiveReserved - curReserved),
        'updated_at': FieldValue.serverTimestamp(),
      });
    }

    // Ghi stock_movements để đối soát (chỉ ghi khi quantity != 0 để thoả mãn validMovement() trong rules)
    if (delta != 0) {
      final moveRef = _db.collection('stock_movements').doc();
      batch.set(moveRef, {
        'product_id': productId,
        'type': 'adjustment',
        'quantity': delta,
        'reason': '[Break-Glass §6.1] ${reason.trim()}',
        'actor_id': adminUid,
        'created_at': FieldValue.serverTimestamp(),
      });
    }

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
    final trimmedReason = reason.trim();

    final updateData = <String, dynamic>{
      'status': newStatus,
      'updated_at': FieldValue.serverTimestamp(),
    };
    if (newStatus == 'canceled') {
      updateData['cancel_reason'] = '[Break-Glass] $trimmedReason';
      updateData['canceled_by'] = adminUid;
    }

    batch.update(orderRef, updateData);

    // Ghi lịch sử chuyển trạng thái vào subcollection history
    batch.set(orderRef.collection('history').doc(), {
      'from_status': oldStatus,
      'to_status': newStatus,
      'actor_id': adminUid,
      'reason': '[Break-Glass §6.1] $trimmedReason',
      'created_at': FieldValue.serverTimestamp(),
    });

    // Nếu cưỡng chế huỷ đơn đã xác nhận (đã trừ kho trước đó), hoàn lại tồn kho
    if (newStatus == 'canceled' && oldStatus != 'pending' && oldStatus != 'canceled') {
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

      for (final entry in qtyByProduct.entries) {
        final invRef = _db.collection('inventory').doc(entry.key);
        final invDoc = await invRef.get();
        if (invDoc.exists) {
          final invData = invDoc.data() ?? {};
          final onHand = (invData['stock_on_hand'] as num?)?.toInt() ?? 0;
          final available = (invData['stock_available'] as num?)?.toInt() ?? 0;
          final reserved = (invData['stock_reserved'] as num?)?.toInt() ?? 0;

          batch.update(invRef, {
            'stock_on_hand': onHand + entry.value,
            'stock_available': available + entry.value,
            'stock_reserved': reserved,
            'updated_at': FieldValue.serverTimestamp(),
          });

          batch.set(_db.collection('stock_movements').doc(), {
            'product_id': entry.key,
            'type': 'return',
            'quantity': entry.value,
            'reason': '[Break-Glass] Hoàn kho do huỷ cưỡng chế đơn $shortCode',
            'actor_id': adminUid,
            'created_at': FieldValue.serverTimestamp(),
          });
        }
      }
    }

    final logRef = _db.collection('audit_logs').doc();
    batch.set(logRef, {
      'user_id': adminUid,
      'action': 'break_glass.order_override',
      'target_type': 'order',
      'target_id': orderId,
      'actor_email': adminEmail,
      'reason': trimmedReason,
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
    String? aboutIntro,
    List<String>? commitments,
    String? footerDescription,
    String? footerBadge,
    bool? showMap,
    String? mapNote,
    String? copyright,
  }) async {
    final batch = _db.batch();
    final settingsRef = _db.collection('settings').doc('store');
    final data = <String, dynamic>{
      'name': name.trim(),
      'phone': phone.trim(),
      'address': address.trim(),
      'opening_hours': openingHours.trim(),
      'delivery_fee_flat': deliveryFeeFlat,
      'bank_bin': bankBin.trim(),
      'bank_account_no': bankAccountNo.trim(),
      'bank_account_name': bankAccountName.trim().toUpperCase(),
      'updated_at': FieldValue.serverTimestamp(),
    };
    if (aboutIntro != null) {
      data['about_intro'] = aboutIntro.trim();
    }
    if (commitments != null) {
      data['commitments'] = commitments;
    }
    if (footerDescription != null) {
      data['footer_description'] = footerDescription.trim();
    }
    if (footerBadge != null) {
      data['footer_badge'] = footerBadge.trim();
    }
    if (showMap != null) {
      data['show_map'] = showMap;
    }
    if (mapNote != null) {
      data['map_note'] = mapNote.trim();
    }
    if (copyright != null) {
      data['copyright'] = copyright.trim();
    }

    batch.set(
      settingsRef,
      data,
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

  // ═══════════════════════════════════════════════════════════════════════════
  // 7. QUẢN LÝ BÀI ĐĂNG TUYỂN DỤNG (Careers CMS) & NỘI DUNG DHHSHOP
  // ═══════════════════════════════════════════════════════════════════════════

  /// Stream danh sách bài đăng tuyển dụng (sắp xếp thời gian tạo mới nhất lên đầu)
  Stream<List<CareerItem>> careersStream() {
    return _db
        .collection('careers')
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => CareerItem.fromFirestore(d.id, d.data())).toList()
              ..sort((a, b) {
                final at = a.createdAt?.millisecondsSinceEpoch ?? 0;
                final bt = b.createdAt?.millisecondsSinceEpoch ?? 0;
                return bt.compareTo(at);
              }));
  }

  /// Đăng bài tuyển dụng mới + ghi audit_logs
  Future<String> createCareer({
    required String title,
    required String pay,
    required String description,
    required List<String> requirements,
    required String status,
    required String adminUid,
    required String adminEmail,
    String reason = '',
  }) async {
    final batch = _db.batch();
    final docRef = _db.collection('careers').doc();

    batch.set(docRef, {
      'title': title.trim(),
      'pay': pay.trim().isEmpty ? 'Thỏa thuận' : pay.trim(),
      'description': description.trim(),
      'requirements': requirements,
      'status': status,
      'created_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    });

    final logRef = _db.collection('audit_logs').doc();
    batch.set(logRef, {
      'user_id': adminUid,
      'action': 'career.create',
      'target_type': 'career',
      'target_id': docRef.id,
      'actor_email': adminEmail,
      'reason': reason.trim().isEmpty ? 'Admin đăng bài tuyển dụng mới' : reason.trim(),
      'details': 'Đăng tin tuyển dụng "$title" (Lương: $pay, trạng thái: $status)',
      'created_at': FieldValue.serverTimestamp(),
    });

    await batch.commit();
    return docRef.id;
  }

  /// Cập nhật nội dung bài đăng tuyển dụng + ghi audit_logs
  Future<void> updateCareer({
    required String careerId,
    required String title,
    required String pay,
    required String description,
    required List<String> requirements,
    required String status,
    required String adminUid,
    required String adminEmail,
    String reason = '',
  }) async {
    final batch = _db.batch();
    final docRef = _db.collection('careers').doc(careerId);

    batch.update(docRef, {
      'title': title.trim(),
      'pay': pay.trim().isEmpty ? 'Thỏa thuận' : pay.trim(),
      'description': description.trim(),
      'requirements': requirements,
      'status': status,
      'updated_at': FieldValue.serverTimestamp(),
    });

    final logRef = _db.collection('audit_logs').doc();
    batch.set(logRef, {
      'user_id': adminUid,
      'action': 'career.update',
      'target_type': 'career',
      'target_id': careerId,
      'actor_email': adminEmail,
      'reason': reason.trim().isEmpty ? 'Admin cập nhật tin tuyển dụng' : reason.trim(),
      'details': 'Cập nhật tin tuyển dụng "$title" (Lương: $pay, trạng thái: $status)',
      'created_at': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  /// Bật/Tắt nhanh trạng thái bài tuyển dụng ('active' <-> 'paused') + ghi audit_logs
  Future<void> toggleCareerStatus({
    required String careerId,
    required String title,
    required String newStatus,
    required String adminUid,
    required String adminEmail,
    String reason = '',
  }) async {
    final batch = _db.batch();
    final docRef = _db.collection('careers').doc(careerId);

    batch.update(docRef, {
      'status': newStatus,
      'updated_at': FieldValue.serverTimestamp(),
    });

    final statusLabel = newStatus == 'active' ? 'Đang tuyển' : 'Tạm dừng nhận hồ sơ';

    final logRef = _db.collection('audit_logs').doc();
    batch.set(logRef, {
      'user_id': adminUid,
      'action': 'career.status_change',
      'target_type': 'career',
      'target_id': careerId,
      'actor_email': adminEmail,
      'reason': reason.trim().isEmpty ? 'Admin đổi trạng thái tin tuyển dụng' : reason.trim(),
      'details': 'Đổi trạng thái tin "$title" -> $statusLabel ($newStatus)',
      'created_at': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  /// Xóa bài đăng tuyển dụng + ghi audit_logs
  Future<void> deleteCareer({
    required String careerId,
    required String title,
    required String adminUid,
    required String adminEmail,
    String reason = '',
  }) async {
    final batch = _db.batch();
    final docRef = _db.collection('careers').doc(careerId);

    batch.delete(docRef);

    final logRef = _db.collection('audit_logs').doc();
    batch.set(logRef, {
      'user_id': adminUid,
      'action': 'career.delete',
      'target_type': 'career',
      'target_id': careerId,
      'actor_email': adminEmail,
      'reason': reason.trim().isEmpty ? 'Admin xóa tin tuyển dụng' : reason.trim(),
      'details': 'Đã xóa tin tuyển dụng "$title" (ID: $careerId)',
      'created_at': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 8. QUẢN LÝ VÙNG GIAO HÀNG (delivery_zones)
  // ═══════════════════════════════════════════════════════════════════════════

  Stream<List<DeliveryZone>> deliveryZonesStream() {
    return _db.collection('delivery_zones').snapshots().map((snap) {
      final list = snap.docs.map((d) {
        final data = d.data();
        return DeliveryZone(
          id: d.id,
          city: data['city'] as String? ?? '',
          district: data['district'] as String? ?? '',
          fee: (data['fee'] as num?) ?? 0,
        );
      }).toList();
      list.sort((a, b) => a.label.compareTo(b.label));
      return list;
    });
  }

  Future<void> saveDeliveryZone({
    String? zoneId,
    required String city,
    required String district,
    required num fee,
    required String adminUid,
    required String adminEmail,
  }) async {
    final isNew = zoneId == null || zoneId.trim().isEmpty;
    final docRef = isNew
        ? _db.collection('delivery_zones').doc()
        : _db.collection('delivery_zones').doc(zoneId.trim());

    final batch = _db.batch();
    batch.set(
      docRef,
      {
        'city': city.trim(),
        'district': district.trim(),
        'fee': fee,
        'updated_at': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    final logRef = _db.collection('audit_logs').doc();
    batch.set(logRef, {
      'user_id': adminUid,
      'action': isNew ? 'delivery_zone.create' : 'delivery_zone.update',
      'target_type': 'delivery_zone',
      'target_id': docRef.id,
      'actor_email': adminEmail,
      'reason': isNew ? 'Thêm vùng giao hàng mới' : 'Cập nhật phí vùng giao hàng',
      'details': '${isNew ? "Thêm" : "Cập nhật"} vùng "$district, $city" — Phí: $fee đ',
      'created_at': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  Future<void> deleteDeliveryZone({
    required String zoneId,
    required String label,
    required String adminUid,
    required String adminEmail,
  }) async {
    final batch = _db.batch();
    batch.delete(_db.collection('delivery_zones').doc(zoneId));

    final logRef = _db.collection('audit_logs').doc();
    batch.set(logRef, {
      'user_id': adminUid,
      'action': 'delivery_zone.delete',
      'target_type': 'delivery_zone',
      'target_id': zoneId,
      'actor_email': adminEmail,
      'reason': 'Admin xoá vùng giao hàng',
      'details': 'Đã xoá vùng giao hàng "$label" (ID: $zoneId)',
      'created_at': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  void _addAuditLog(
    WriteBatch batch, {
    required String adminUid,
    required String adminEmail,
    required String action,
    required String targetType,
    required String targetId,
    required String reason,
    required String details,
  }) {
    final logRef = _db.collection('audit_logs').doc();
    batch.set(logRef, {
      'user_id': adminUid,
      'action': action,
      'target_type': targetType,
      'target_id': targetId,
      'actor_email': adminEmail,
      'reason': reason,
      'details': details,
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  static String _slugifyCategory(String name) {
    final base = normalizeSearch(name)
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return base.isEmpty ? 'danh-muc' : base;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 9. QUẢN LÝ DANH MỤC SẢN PHẨM NÂNG CAO (Categories + Audit Logs)
  // ═══════════════════════════════════════════════════════════════════════════

  /// Tạo mới hoặc cập nhật danh mục sản phẩm kèm trạng thái ẩn/hiện, mô tả và audit log.
  Future<String> saveCategoryAdmin({
    String? categoryId,
    required String name,
    required int sortOrder,
    String? icon,
    String? slug,
    String? description,
    bool isActive = true,
    required String adminUid,
    required String adminEmail,
    String reason = '',
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw StateError('Tên danh mục không được để trống');
    }
    final safeName =
        trimmedName.length > 60 ? trimmedName.substring(0, 60) : trimmedName;
    final safeOrder = sortOrder < 0 ? 0 : sortOrder;
    final cleanSlug = (slug != null && slug.trim().isNotEmpty)
        ? _slugifyCategory(slug.trim())
        : _slugifyCategory(safeName);

    final isNew = categoryId == null || categoryId.trim().isEmpty;
    final docRef = isNew
        ? _db.collection('categories').doc()
        : _db.collection('categories').doc(categoryId.trim());

    final data = <String, dynamic>{
      'name': safeName,
      'sort_order': safeOrder,
      'slug': cleanSlug,
      'is_active': isActive,
      'updated_at': FieldValue.serverTimestamp(),
    };
    if (icon != null && icon.trim().isNotEmpty) {
      data['icon'] = icon.trim();
    }
    if (description != null && description.trim().isNotEmpty) {
      data['description'] = description.trim();
    } else if (!isNew) {
      data['description'] = FieldValue.delete();
    }

    final batch = _db.batch();
    batch.set(docRef, data, SetOptions(merge: true));
    _addAuditLog(
      batch,
      adminUid: adminUid,
      adminEmail: adminEmail,
      action: isNew ? 'category.create' : 'category.update',
      targetType: 'category',
      targetId: docRef.id,
      reason: reason.trim().isEmpty
          ? (isNew ? 'Tạo danh mục sản phẩm mới' : 'Cập nhật danh mục sản phẩm')
          : reason.trim(),
      details:
          '${isNew ? "Tạo" : "Cập nhật"} danh mục "$safeName" (Thứ tự: $safeOrder, ${isActive ? "Hiển thị" : "Tạm ẩn"})',
    );

    await batch.commit();
    return docRef.id;
  }

  /// Bật/tắt nhanh trạng thái hiển thị của danh mục trên cửa hàng + ghi audit log.
  Future<void> toggleCategoryActive({
    required String categoryId,
    required String categoryName,
    required bool nextActive,
    required String adminUid,
    required String adminEmail,
    String reason = '',
  }) async {
    final batch = _db.batch();
    batch.update(_db.collection('categories').doc(categoryId), {
      'is_active': nextActive,
      'updated_at': FieldValue.serverTimestamp(),
    });
    _addAuditLog(
      batch,
      adminUid: adminUid,
      adminEmail: adminEmail,
      action: 'category.toggle_active',
      targetType: 'category',
      targetId: categoryId,
      reason: reason.trim().isEmpty
          ? 'Admin thay đổi hiển thị danh mục'
          : reason.trim(),
      details:
          '${nextActive ? "Hiển thị" : "Tạm ẩn"} danh mục "$categoryName" trên trang cửa hàng',
    );
    await batch.commit();
  }

  /// Chuyển toàn bộ sản phẩm từ [sourceCategoryId] sang [targetCategoryId] (nếu có),
  /// tuỳ chọn xoá danh mục nguồn sau khi chuyển và ghi nhận audit log.
  Future<int> migrateProductsAndDeleteCategory({
    required String sourceCategoryId,
    required String sourceCategoryName,
    String? targetCategoryId,
    String? targetCategoryName,
    required bool deleteSourceAfterMove,
    required String adminUid,
    required String adminEmail,
    String reason = '',
  }) async {
    final prodSnap = await _db
        .collection('products')
        .where('category_id', isEqualTo: sourceCategoryId)
        .get();

    final productCount = prodSnap.docs.length;
    if (productCount > 0 &&
        (targetCategoryId == null ||
            targetCategoryId.trim().isEmpty ||
            targetCategoryId == sourceCategoryId)) {
      throw StateError(
        'Danh mục "$sourceCategoryName" đang chứa $productCount sản phẩm. Vui lòng chọn một danh mục đích khác để chuyển sản phẩm sang trước khi xoá!',
      );
    }

    // Firestore giới hạn 500 thao tác/batch: tách nhỏ nếu có nhiều sản phẩm.
    const chunkSize = 400;
    final docs = prodSnap.docs;
    for (int i = 0; i < docs.length; i += chunkSize) {
      final chunk = docs.skip(i).take(chunkSize);
      final moveBatch = _db.batch();
      for (final d in chunk) {
        moveBatch.update(d.reference, {'category_id': targetCategoryId!.trim()});
      }
      await moveBatch.commit();
    }

    final finalBatch = _db.batch();
    if (deleteSourceAfterMove) {
      finalBatch.delete(_db.collection('categories').doc(sourceCategoryId));
    }

    final action =
        deleteSourceAfterMove ? 'category.delete' : 'category.migrate';
    final detailBuffer = StringBuffer();
    if (productCount > 0 && targetCategoryName != null) {
      detailBuffer.write(
        'Đã chuyển $productCount sản phẩm từ "$sourceCategoryName" sang "$targetCategoryName"',
      );
      if (deleteSourceAfterMove) {
        detailBuffer.write(' và xoá danh mục cũ');
      }
    } else if (deleteSourceAfterMove) {
      detailBuffer.write('Đã xoá danh mục trống "$sourceCategoryName"');
    } else {
      detailBuffer.write('Không có sản phẩm nào cần chuyển từ "$sourceCategoryName"');
    }

    _addAuditLog(
      finalBatch,
      adminUid: adminUid,
      adminEmail: adminEmail,
      action: action,
      targetType: 'category',
      targetId: sourceCategoryId,
      reason: reason.trim().isEmpty
          ? (deleteSourceAfterMove
              ? 'Admin xoá danh mục sản phẩm'
              : 'Admin chuyển sản phẩm sang danh mục khác')
          : reason.trim(),
      details: detailBuffer.toString(),
    );

    await finalBatch.commit();
    return productCount;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 10. QUẢN LÝ HOÁ ĐƠN GTGT (VAT) CHO KẾ TOÁN & ADMIN
  // ═══════════════════════════════════════════════════════════════════════════

  /// Đánh dấu đơn hàng đã xuất hoá đơn VAT điện tử + lưu số hoá đơn + ghi audit log.
  Future<void> markVatInvoiceIssued({
    required String orderId,
    required String shortCode,
    required String invoiceNumber,
    required String companyName,
    required String taxCode,
    required String adminUid,
    required String adminEmail,
    String reason = '',
  }) async {
    final safeNo = invoiceNumber.trim();
    if (safeNo.isEmpty) {
      throw StateError('Vui lòng nhập số hoá đơn điện tử');
    }
    final batch = _db.batch();
    batch.update(_db.collection('orders').doc(orderId), {
      'invoice_issued': true,
      'invoice_number': safeNo,
      'invoice_issued_at': FieldValue.serverTimestamp(),
      'invoice_issued_by': adminEmail,
    });
    _addAuditLog(
      batch,
      adminUid: adminUid,
      adminEmail: adminEmail,
      action: 'order.vat_issued',
      targetType: 'order',
      targetId: orderId,
      reason: reason.trim().isEmpty
          ? 'Kế toán / Admin xác nhận đã xuất hoá đơn VAT'
          : reason.trim(),
      details:
          'Đã xuất HĐ VAT số $safeNo cho đơn $shortCode ($companyName • MST: $taxCode)',
    );
    await batch.commit();
  }

  /// Thu hồi / đặt lại trạng thái chờ xuất hoá đơn VAT (nếu nhập nhầm hoặc huỷ số HĐ).
  Future<void> revertVatInvoiceIssued({
    required String orderId,
    required String shortCode,
    required String reason,
    required String adminUid,
    required String adminEmail,
  }) async {
    final batch = _db.batch();
    batch.update(_db.collection('orders').doc(orderId), {
      'invoice_issued': false,
      'invoice_number': '',
      'invoice_issued_by': '',
    });
    _addAuditLog(
      batch,
      adminUid: adminUid,
      adminEmail: adminEmail,
      action: 'order.vat_revert',
      targetType: 'order',
      targetId: orderId,
      reason: reason.trim().isEmpty
          ? 'Đặt lại trạng thái chờ xuất hoá đơn VAT'
          : reason.trim(),
      details: 'Đặt lại trạng thái chờ xuất HĐ VAT cho đơn $shortCode',
    );
    await batch.commit();
  }

  /// Cập nhật nhanh đơn giá sản phẩm + ghi audit log.
  Future<void> quickUpdateProductPrice({
    required String productId,
    required String productName,
    required num oldPrice,
    required num newPrice,
    required String adminUid,
    required String adminEmail,
    String reason = '',
  }) async {
    if (newPrice < 0) {
      throw StateError('Giá sản phẩm không được âm');
    }
    final batch = _db.batch();
    batch.update(_db.collection('products').doc(productId), {
      'price': newPrice,
    });
    _addAuditLog(
      batch,
      adminUid: adminUid,
      adminEmail: adminEmail,
      action: 'product.price_update',
      targetType: 'product',
      targetId: productId,
      reason: reason.trim().isEmpty
          ? 'Admin cập nhật nhanh giá sản phẩm'
          : reason.trim(),
      details:
          'Đổi giá "$productName": ${formatPrice(oldPrice)} → ${formatPrice(newPrice)}',
    );
    await batch.commit();
  }

  /// Chuyển một hoặc nhiều sản phẩm sang danh mục khác + ghi audit log.
  Future<int> moveSelectedProductsCategory({
    required List<String> productIds,
    required String targetCategoryId,
    required String targetCategoryName,
    required String adminUid,
    required String adminEmail,
    String reason = '',
  }) async {
    if (productIds.isEmpty) return 0;
    const chunkSize = 400;
    for (int i = 0; i < productIds.length; i += chunkSize) {
      final chunk = productIds.skip(i).take(chunkSize);
      final batch = _db.batch();
      for (final pid in chunk) {
        batch.update(_db.collection('products').doc(pid), {
          'category_id': targetCategoryId,
        });
      }
      await batch.commit();
    }

    final logBatch = _db.batch();
    _addAuditLog(
      logBatch,
      adminUid: adminUid,
      adminEmail: adminEmail,
      action: 'product.category_change',
      targetType: 'category',
      targetId: targetCategoryId,
      reason: reason.trim().isEmpty
          ? 'Chuyển sản phẩm sang danh mục khác'
          : reason.trim(),
      details:
          'Đã chuyển ${productIds.length} sản phẩm sang danh mục "$targetCategoryName"',
    );
    await logBatch.commit();
    return productIds.length;
  }
}
