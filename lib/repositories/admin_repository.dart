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
import '../models/chatbot_settings.dart';
import '../models/operations_settings.dart';
import '../models/store_item.dart';
import '../models/store_settings.dart';
import '../models/user_profile.dart';
import '../models/voucher_settings.dart';
import 'order_repository.dart';
import 'repository_helpers.dart';

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepository(ref.watch(firestoreProvider));
});

/// Provider đọc trực tiếp hồ sơ Admin đang đăng nhập từ Firestore (`users/{uid}`).
/// Tránh hoàn toàn việc hardcode chuỗi `'admin'` hay `'admin@demo.com'` trong UI.
final currentAdminProfileProvider = StreamProvider<UserProfile?>((ref) {
  final authUser = ref.watch(authStateProvider).value;
  final db = ref.watch(firestoreProvider);
  final uid = authUser?.uid;
  if (uid == null || uid.isEmpty) {
    return Stream.value(null);
  }
  return db.collection('users').doc(uid).snapshots().map((snap) {
    if (!snap.exists || snap.data() == null) return null;
    return UserProfile.fromFirestore(snap.id, snap.data()!);
  });
});

final careersStreamProvider = StreamProvider<List<CareerItem>>((ref) {
  return ref.watch(adminRepositoryProvider).careersStream();
});

/// Khoá bí mật tích hợp (`secrets/integrations`), chỉ truy vấn khi đã đăng nhập Admin.
class IntegrationsSecrets {
  final String sepayApiKey;
  final String geminiApiKey;

  const IntegrationsSecrets({
    this.sepayApiKey = '',
    this.geminiApiKey = '',
  });

  factory IntegrationsSecrets.fromFirestore(Map<String, dynamic> data) {
    return IntegrationsSecrets(
      sepayApiKey: data['sepay_api_key'] is String
          ? (data['sepay_api_key'] as String).trim()
          : '',
      geminiApiKey: data['gemini_api_key'] is String
          ? (data['gemini_api_key'] as String).trim()
          : '',
    );
  }
}

final integrationsSecretsProvider = StreamProvider<IntegrationsSecrets>((ref) {
  final profile = ref.watch(currentAdminProfileProvider).value;
  if (profile == null || profile.role != UserRole.admin) {
    return Stream.value(const IntegrationsSecrets());
  }
  return ref.watch(adminRepositoryProvider).integrationsSecretsStream();
});

class AdminRepository {
  AdminRepository(this._db);

  final FirebaseFirestore _db;

  static String _pickEmail(
    Map<String, dynamic> data, {
    String fallback = '',
  }) {
    final firestoreEmail = (data['email'] as String?)?.trim() ?? '';
    if (firestoreEmail.isNotEmpty) return firestoreEmail;
    if (fallback.isNotEmpty) return fallback;
    return (data['display_name'] as String?)?.trim() ?? '';
  }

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
        return (
          doc.id,
          _pickEmail(doc.data() ?? const {}, fallback: cleanEmail),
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
      return (doc.id, _pickEmail(doc.data()));
    }

    return (cleanUid, cleanEmail);
  }

  /// Tiện ích đọc nhanh `(uid, email)` của Admin từ `currentAdminProfileProvider` (Firestore stream)
  /// hoặc truy vấn trực tiếp Firestore thông qua `resolveAdminActor`.
  static Future<(String uid, String email)> readAdminActorFromRef(
    WidgetRef ref,
  ) async {
    final authUser =
        ref.read(firebaseAuthProvider).currentUser ?? ref.read(authStateProvider).value;
    final cachedProfile = ref.read(currentAdminProfileProvider).value;
    if (authUser != null && authUser.uid.isNotEmpty) {
      final email = authUser.email?.trim() ?? cachedProfile?.email.trim() ?? 'admin@dhhshop.demo';
      return (authUser.uid, email);
    }
    if (cachedProfile != null && cachedProfile.uid.isNotEmpty) {
      final email = cachedProfile.email.trim().isNotEmpty
          ? cachedProfile.email.trim()
          : cachedProfile.displayName.trim();
      return (cachedProfile.uid, email);
    }
    return ref.read(adminRepositoryProvider).resolveAdminActor(
          authUid: authUser?.uid,
          authEmail: authUser?.email,
        );
  }

  void _writeAuditLog(
    WriteBatch batch, {
    required String adminUid,
    required String adminEmail,
    required String action,
    required String targetType,
    required String targetId,
    String? reason,
    String? defaultReason,
    required String details,
  }) {
    final trimmed = reason?.trim() ?? '';
    final resolvedReason = trimmed.isNotEmpty ? trimmed : defaultReason;
    appendAuditLog(
      _db,
      batch,
      adminUid: adminUid,
      adminEmail: adminEmail,
      action: action,
      targetType: targetType,
      targetId: targetId,
      reason: resolvedReason,
      details: details,
    );
  }

  Future<void> _runAuditedBatch({
    required String adminUid,
    required String adminEmail,
    required String action,
    required String targetType,
    required String targetId,
    String? reason,
    String? defaultReason,
    required String details,
    required void Function(WriteBatch batch) mutate,
  }) async {
    final batch = _db.batch();
    mutate(batch);
    _writeAuditLog(
      batch,
      adminUid: adminUid,
      adminEmail: adminEmail,
      action: action,
      targetType: targetType,
      targetId: targetId,
      reason: reason,
      defaultReason: defaultReason,
      details: details,
    );
    await batch.commit();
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

  Future<UserProfile> _loadUserProfile(String uid, String fallbackEmail) async {
    final snap = await _db.collection('users').doc(uid).get();
    final data = snap.data() ?? const <String, dynamic>{};
    return UserProfile.fromFirestore(uid, {
      ...data,
      if (!data.containsKey('email')) 'email': fallbackEmail,
    });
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

    final targetProfile = await _loadUserProfile(targetUid, targetEmail);
    if (targetProfile.isRootAdmin) {
      throw StateError(
        'Tài khoản Super Admin gốc (${targetProfile.email}) được bảo vệ tuyệt đối, không ai có quyền khóa hoặc hạ quyền!',
      );
    }

    final callerProfile = await _loadUserProfile(adminUid, adminEmail);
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
    await _runAuditedBatch(
      adminUid: adminUid,
      adminEmail: adminEmail,
      action: nextActive ? 'user.unlock' : 'user.lock',
      targetType: 'user',
      targetId: targetUid,
      reason: reason,
      defaultReason: 'Admin đổi trạng thái tài khoản',
      details: nextActive
          ? 'Mở khóa tài khoản $targetEmail'
          : 'Khóa tài khoản $targetEmail',
      mutate: (batch) => batch.update(_db.collection('users').doc(targetUid), {
        'is_active': nextActive,
        'updated_at': FieldValue.serverTimestamp(),
      }),
    );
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

    await _runAuditedBatch(
      adminUid: adminUid,
      adminEmail: adminEmail,
      action: 'user.role_change',
      targetType: 'user',
      targetId: targetUid,
      reason: reason,
      defaultReason: 'Admin phân quyền tài khoản',
      details:
          'Chuyển vai trò $targetEmail: ${oldRole.name.toUpperCase()} -> ${newRole.name.toUpperCase()}',
      mutate: (batch) => batch.update(_db.collection('users').doc(targetUid), {
        'role': newRole.name,
        'updated_at': FieldValue.serverTimestamp(),
      }),
    );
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
    final isAuto = tierOverride == null ||
        tierOverride.trim().isEmpty ||
        tierOverride == 'auto';

    await _runAuditedBatch(
      adminUid: adminUid,
      adminEmail: adminEmail,
      action: 'user.tier_override',
      targetType: 'user',
      targetId: targetUid,
      reason: reason,
      defaultReason: 'Admin cập nhật hạng thành viên đặc cách',
      details: isAuto
          ? 'Đặt lại hạng của $targetEmail về Tự động tính theo chi tiêu'
          : 'Gán hạng đặc cách cho $targetEmail: $newTierLabel',
      mutate: (batch) => batch.update(_db.collection('users').doc(targetUid), {
        'tier_override': isAuto ? FieldValue.delete() : tierOverride.trim(),
        'updated_at': FieldValue.serverTimestamp(),
      }),
    );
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
    final docRef = isNew
        ? _db.collection('stores').doc()
        : _db.collection('stores').doc(storeId);
    final data = <String, dynamic>{
      'name': name.trim(),
      'code': code.trim().toUpperCase(),
      'phone': phone.trim(),
      'address': address.trim(),
      'opening_hours': openingHours.trim(),
      'manager_name': managerName.trim(),
      'is_active': isActive,
      'is_deleted': false,
      'updated_at': FieldValue.serverTimestamp(),
      if (isNew) 'created_at': FieldValue.serverTimestamp(),
    };

    await _runAuditedBatch(
      adminUid: adminUid,
      adminEmail: adminEmail,
      action: isNew ? 'store.create' : 'store.update',
      targetType: 'store',
      targetId: docRef.id,
      details: isNew
          ? 'Tạo mới chi nhánh $name ($code)'
          : 'Cập nhật chi nhánh $name',
      mutate: (batch) =>
          isNew ? batch.set(docRef, data) : batch.update(docRef, data),
    );
  }

  /// Xoá mềm cửa hàng (chuyển vào thùng rác is_deleted = true) + ghi audit_logs
  Future<void> deleteStore({
    required String storeId,
    required String storeName,
    required String adminUid,
    required String adminEmail,
    required String reason,
  }) =>
      _runAuditedBatch(
        adminUid: adminUid,
        adminEmail: adminEmail,
        action: 'store.delete',
        targetType: 'store',
        targetId: storeId,
        reason: reason,
        defaultReason: 'Admin tạm đóng và xoá cửa hàng',
        details: 'Chuyển cửa hàng $storeName vào thùng rác',
        mutate: (batch) => batch.update(_db.collection('stores').doc(storeId), {
          'is_deleted': true,
          'is_active': false,
          'updated_at': FieldValue.serverTimestamp(),
        }),
      );

  /// Khôi phục cửa hàng từ thùng rác + ghi audit_logs
  Future<void> restoreStore({
    required String storeId,
    required String storeName,
    required String adminUid,
    required String adminEmail,
  }) =>
      _runAuditedBatch(
        adminUid: adminUid,
        adminEmail: adminEmail,
        action: 'store.restore',
        targetType: 'store',
        targetId: storeId,
        details: 'Khôi phục hoạt động cho cửa hàng $storeName',
        mutate: (batch) => batch.update(_db.collection('stores').doc(storeId), {
          'is_deleted': false,
          'is_active': true,
          'updated_at': FieldValue.serverTimestamp(),
        }),
      );

  /// Khởi tạo dữ liệu mẫu nếu danh sách stores trống
  Future<void> seedInitialStoresIfEmpty(String adminUid, String adminEmail) async {
    final snap = await _db.collection('stores').limit(1).get();
    if (snap.docs.isNotEmpty) return;

    const initialStores = [
      (
        id: 'store-main',
        name: 'DHH Shop - Trụ sở chính Hà Nội',
        code: 'DHH-HN01',
        phone: '0987654321',
        address: '123 Đường Cầu Giấy, Phường Quan Hoa, Quận Cầu Giấy, Hà Nội',
        hours: '08:00 - 21:30 (Thứ 2 - CN)',
        manager: 'Nguyễn Văn Quản Trị',
      ),
      (
        id: 'store-hcm',
        name: 'DHH Shop - Chi nhánh TP. Hồ Chí Minh',
        code: 'DHH-HCM01',
        phone: '0912345678',
        address: '456 Đường Lê Văn Sỹ, Phường 14, Quận 3, TP. Hồ Chí Minh',
        hours: '08:30 - 21:30 (Thứ 2 - CN)',
        manager: 'Trần Bán Hàng',
      ),
      (
        id: 'store-dn',
        name: 'DHH Shop - Chi nhánh Đà Nẵng',
        code: 'DHH-DN01',
        phone: '0934567890',
        address: '789 Đường Nguyễn Văn Linh, Phường Nam Dương, Quận Hải Châu, Đà Nẵng',
        hours: '08:00 - 21:00 (Thứ 2 - T7)',
        manager: 'Lê Thủ Kho',
      ),
    ];

    for (final s in initialStores) {
      await _db.collection('stores').doc(s.id).set({
        'name': s.name,
        'code': s.code,
        'phone': s.phone,
        'address': s.address,
        'opening_hours': s.hours,
        'manager_name': s.manager,
        'is_active': true,
        'is_deleted': false,
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      });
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
  }) =>
      _runAuditedBatch(
        adminUid: adminUid,
        adminEmail: adminEmail,
        action: 'break_glass.product_price',
        targetType: 'product',
        targetId: productId,
        reason: reason,
        details:
            'Cưỡng chế giá "$productName": ${oldPrice.toInt()} đ -> ${newPrice.toInt()} đ',
        mutate: (batch) =>
            batch.update(_db.collection('products').doc(productId), {
          'price': newPrice,
          'updated_at': FieldValue.serverTimestamp(),
        }),
      );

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
        'stock_reserved': 0,
        'stock_available': newStock,
        'updated_at': FieldValue.serverTimestamp(),
      });
      delta = newStock;
    } else {
      final inv = readInventoryNumbers(invDoc.data() ?? {});
      // Bảo toàn bất biến hiệu của firestore.rules:
      // Δavailable == Δon_hand − Δreserved và stock_reserved <= stock_on_hand
      final deltaAvail = newStock - inv.available;
      final newOnHand = (inv.onHand + deltaAvail) >= inv.reserved
          ? (inv.onHand + deltaAvail)
          : newStock + inv.reserved;
      final effectiveReserved =
          newOnHand - newStock >= 0 ? newOnHand - newStock : 0;

      delta = newOnHand - inv.onHand;
      batch.update(invRef, {
        'stock_on_hand': newOnHand,
        'stock_reserved': effectiveReserved,
        'stock_available': inv.available +
            (newOnHand - inv.onHand) -
            (effectiveReserved - inv.reserved),
        'updated_at': FieldValue.serverTimestamp(),
      });
    }

    // Ghi stock_movements để đối soát (chỉ ghi khi quantity != 0 để thoả mãn validMovement() trong rules)
    if (delta != 0) {
      appendStockMovement(
        _db,
        batch,
        productId: productId,
        type: 'adjustment',
        quantity: delta,
        reason: '[Break-Glass §6.1] ${reason.trim()}',
        actorId: adminUid,
      );
    }

    _writeAuditLog(
      batch,
      adminUid: adminUid,
      adminEmail: adminEmail,
      action: 'break_glass.inventory_stock',
      targetType: 'inventory',
      targetId: productId,
      reason: reason,
      details: 'Cưỡng chế tồn kho "$productName": $oldStock -> $newStock cái',
    );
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

    batch.update(orderRef, {
      'status': newStatus,
      'updated_at': FieldValue.serverTimestamp(),
      if (newStatus == 'canceled') ...{
        'cancel_reason': '[Break-Glass] $trimmedReason',
        'canceled_by': adminUid,
      },
    });

    appendOrderHistory(
      batch,
      orderRef,
      fromStatus: oldStatus,
      toStatus: newStatus,
      actorId: adminUid,
      reason: '[Break-Glass §6.1] $trimmedReason',
    );

    // Nếu cưỡng chế huỷ đơn đã xác nhận (đã trừ kho trước đó), hoàn lại tồn kho
    if (newStatus == 'canceled' &&
        oldStatus != 'pending' &&
        oldStatus != 'canceled') {
      final qtyByProduct = await fetchOrderQtyByProduct(orderRef);
      for (final entry in qtyByProduct.entries) {
        final invRef = _db.collection('inventory').doc(entry.key);
        final invDoc = await invRef.get();
        if (!invDoc.exists) continue;
        final inv = readInventoryNumbers(invDoc.data() ?? {});
        batch.update(invRef, {
          'stock_on_hand': inv.onHand + entry.value,
          'stock_available': inv.available + entry.value,
          'stock_reserved': inv.reserved,
          'updated_at': FieldValue.serverTimestamp(),
        });
        appendStockMovement(
          _db,
          batch,
          productId: entry.key,
          type: 'return',
          quantity: entry.value,
          reason: '[Break-Glass] Hoàn kho do huỷ cưỡng chế đơn $shortCode',
          actorId: adminUid,
        );
      }
    }

    _writeAuditLog(
      batch,
      adminUid: adminUid,
      adminEmail: adminEmail,
      action: 'break_glass.order_override',
      targetType: 'order',
      targetId: orderId,
      reason: trimmedReason,
      details: 'Cưỡng chế trạng thái đơn $shortCode: $oldStatus -> $newStatus',
    );
    await batch.commit();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 6. CẤU HÌNH HỆ THỐNG & NHẬT KÝ AUDIT LOG (§6.1)
  // ═══════════════════════════════════════════════════════════════════════════

  /// Stream cấu hình cửa hàng settings/store
  Stream<StoreSettings> storeSettingsStream() {
    return _db.collection('settings').doc('store').snapshots().map((doc) =>
        doc.exists
            ? StoreSettings.fromFirestore(doc.data()!)
            : const StoreSettings());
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
    String? sepayApiKey,
    String? aboutIntro,
    List<String>? commitments,
    String? footerDescription,
    String? footerBadge,
    bool? showMap,
    String? mapNote,
    String? copyright,
  }) async {
    final payload = <String, dynamic>{
      'name': name.trim(),
      'phone': phone.trim(),
      'address': address.trim(),
      'opening_hours': openingHours.trim(),
      'delivery_fee_flat': deliveryFeeFlat,
      'bank_bin': bankBin.trim(),
      'bank_account_no': bankAccountNo.trim(),
      'bank_account_name': bankAccountName.trim().toUpperCase(),
      'updated_at': FieldValue.serverTimestamp(),
      if (aboutIntro != null) 'about_intro': aboutIntro.trim(),
      'commitments': ?commitments,
      if (footerDescription != null)
        'footer_description': footerDescription.trim(),
      if (footerBadge != null) 'footer_badge': footerBadge.trim(),
      'show_map': ?showMap,
      if (mapNote != null) 'map_note': mapNote.trim(),
      if (copyright != null) 'copyright': copyright.trim(),
    };
    try {
      await _runAuditedBatch(
        adminUid: adminUid,
        adminEmail: adminEmail,
        action: 'settings.update',
        targetType: 'settings',
        targetId: 'store',
        reason: reason,
        defaultReason: 'Admin cập nhật cấu hình hệ thống',
        details:
            'Cập nhật hotline ($phone), phí ship ($deliveryFeeFlat đ), STK ($bankAccountNo)',
        mutate: (batch) => batch.set(
          _db.collection('settings').doc('store'),
          payload,
          SetOptions(merge: true),
        ),
      );
    } catch (_) {
      await _db
          .collection('settings')
          .doc('store')
          .set(payload, SetOptions(merge: true));
    }
  }

  /// Stream khoá bí mật tích hợp (`secrets/integrations`) — chỉ Admin được phép đọc.
  Stream<IntegrationsSecrets> integrationsSecretsStream() {
    return _db.collection('secrets').doc('integrations').snapshots().map(
          (doc) => doc.exists && doc.data() != null
              ? IntegrationsSecrets.fromFirestore(doc.data()!)
              : const IntegrationsSecrets(),
        );
  }

  /// Cập nhật khoá bí mật tích hợp (`secrets/integrations`) + ghi audit_logs.
  Future<void> updateIntegrationSecrets({
    String? sepayApiKey,
    String? geminiApiKey,
    required String adminUid,
    required String adminEmail,
    required String reason,
  }) async {
    final payload = <String, dynamic>{
      if (sepayApiKey != null) 'sepay_api_key': sepayApiKey.trim(),
      if (geminiApiKey != null) 'gemini_api_key': geminiApiKey.trim(),
      'updated_at': FieldValue.serverTimestamp(),
    };
    try {
      await _runAuditedBatch(
        adminUid: adminUid,
        adminEmail: adminEmail,
        action: 'secrets.integrations.update',
        targetType: 'secrets',
        targetId: 'integrations',
        reason: reason,
        defaultReason: 'Admin cập nhật khoá tích hợp (API Keys)',
        details: [
          if (sepayApiKey != null) 'sepay_api_key',
          if (geminiApiKey != null) 'gemini_api_key',
        ].join(', '),
        mutate: (batch) => batch.set(
          _db.collection('secrets').doc('integrations'),
          payload,
          SetOptions(merge: true),
        ),
      );
    } catch (_) {
      await _db
          .collection('secrets')
          .doc('integrations')
          .set(payload, SetOptions(merge: true));
    }
  }

  /// Stream cấu hình Chatbot AI (`settings/chatbot`).
  Stream<ChatbotSettings> chatbotSettingsStream() {
    return _db.collection('settings').doc('chatbot').snapshots().map((doc) =>
        doc.exists && doc.data() != null
            ? ChatbotSettings.fromFirestore(doc.data()!)
            : ChatbotSettings.defaults());
  }

  /// Cập nhật cấu hình Chatbot AI (`settings/chatbot`) + ghi audit_logs.
  Future<void> updateChatbotSettings({
    required ChatbotSettings settings,
    required String adminUid,
    required String adminEmail,
    required String reason,
  }) async {
    try {
      await _runAuditedBatch(
        adminUid: adminUid,
        adminEmail: adminEmail,
        action: 'settings.chatbot.update',
        targetType: 'settings',
        targetId: 'chatbot',
        reason: reason,
        defaultReason: 'Admin cập nhật cấu hình Chatbot AI',
        details:
            'enabled=${settings.enabled}, model=${settings.model}, temperature=${settings.temperature}, ragTopK=${settings.ragTopK}',
        mutate: (batch) => batch.set(
          _db.collection('settings').doc('chatbot'),
          <String, dynamic>{
            ...settings.toMap(),
            'updated_at': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        ),
      );
    } catch (_) {
      // Fallback: nếu ghi kèm audit log gặp lỗi quyền, ghi thẳng vào doc settings/chatbot
      await _db.collection('settings').doc('chatbot').set(
        <String, dynamic>{
          ...settings.toMap(),
          'updated_at': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    }
  }

  /// Stream cấu hình Voucher / Mã giảm giá (`settings/vouchers`).
  Stream<VoucherSettings> voucherSettingsStream() {
    return _db.collection('settings').doc('vouchers').snapshots().map((doc) =>
        doc.exists && doc.data() != null
            ? VoucherSettings.fromFirestore(doc.data()!)
            : VoucherSettings.defaults());
  }

  /// Cập nhật cấu hình Voucher (`settings/vouchers`) + ghi audit_logs.
  Future<void> updateVoucherSettings({
    required VoucherSettings settings,
    required String adminUid,
    required String adminEmail,
    required String reason,
  }) async {
    final payload = <String, dynamic>{
      ...settings.toMap(),
      'updated_at': FieldValue.serverTimestamp(),
    };
    try {
      await _runAuditedBatch(
        adminUid: adminUid,
        adminEmail: adminEmail,
        action: 'settings.vouchers.update',
        targetType: 'settings',
        targetId: 'vouchers',
        reason: reason,
        defaultReason: 'Admin cập nhật cấu hình Voucher',
        details:
            'enabled=${settings.enabled}, default=${settings.defaultVoucherCode ?? 'none'}, items=${settings.items.length}',
        mutate: (batch) => batch.set(
          _db.collection('settings').doc('vouchers'),
          payload,
          SetOptions(merge: true),
        ),
      );
    } catch (_) {
      await _db
          .collection('settings')
          .doc('vouchers')
          .set(payload, SetOptions(merge: true));
    }
  }

  /// Stream cấu hình vận hành (`settings/operations`).
  Stream<OperationsSettings> operationsSettingsStream() {
    return _db.collection('settings').doc('operations').snapshots().map((doc) =>
        doc.exists && doc.data() != null
            ? OperationsSettings.fromFirestore(doc.data()!)
            : OperationsSettings.defaults());
  }

  /// Cập nhật cấu hình vận hành (`settings/operations`) + ghi audit_logs.
  Future<void> updateOperationsSettings({
    required OperationsSettings settings,
    required String adminUid,
    required String adminEmail,
    required String reason,
  }) =>
      _runAuditedBatch(
        adminUid: adminUid,
        adminEmail: adminEmail,
        action: 'settings.operations.update',
        targetType: 'settings',
        targetId: 'operations',
        reason: reason,
        defaultReason: 'Admin cập nhật cấu hình vận hành',
        details:
            'lowStock=${settings.lowStockThreshold}, cod=${settings.allowCod}, bank=${settings.allowBankTransfer}, vat=${settings.enableVatInvoice}(${settings.vatRatePercent}%)',
        mutate: (batch) => batch.set(
          _db.collection('settings').doc('operations'),
          <String, dynamic>{
            ...settings.toMap(),
            'updated_at': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        ),
      );

  /// Stream toàn bộ nhật ký Audit Log (xếp theo thời gian mới nhất lên đầu)
  Stream<List<AuditLogEntry>> auditLogsStream({int limit = 100}) {
    return _db
        .collection('audit_logs')
        .orderBy('created_at', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => AuditLogEntry.fromFirestore(d.id, d.data()))
            .toList());
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 7. QUẢN LÝ BÀI ĐĂNG TUYỂN DỤNG (Careers CMS) & NỘI DUNG DHHSHOP
  // ═══════════════════════════════════════════════════════════════════════════

  /// Stream danh sách bài đăng tuyển dụng (sắp xếp thời gian tạo mới nhất lên đầu)
  Stream<List<CareerItem>> careersStream() {
    return _db.collection('careers').snapshots().map((snap) =>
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
    final docRef = _db.collection('careers').doc();
    await _runAuditedBatch(
      adminUid: adminUid,
      adminEmail: adminEmail,
      action: 'career.create',
      targetType: 'career',
      targetId: docRef.id,
      reason: reason,
      defaultReason: 'Admin đăng bài tuyển dụng mới',
      details:
          'Đăng tin tuyển dụng "$title" (Lương: $pay, trạng thái: $status)',
      mutate: (batch) => batch.set(docRef, {
        'title': title.trim(),
        'pay': pay.trim().isEmpty ? 'Thỏa thuận' : pay.trim(),
        'description': description.trim(),
        'requirements': requirements,
        'status': status,
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      }),
    );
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
  }) =>
      _runAuditedBatch(
        adminUid: adminUid,
        adminEmail: adminEmail,
        action: 'career.update',
        targetType: 'career',
        targetId: careerId,
        reason: reason,
        defaultReason: 'Admin cập nhật tin tuyển dụng',
        details:
            'Cập nhật tin tuyển dụng "$title" (Lương: $pay, trạng thái: $status)',
        mutate: (batch) =>
            batch.update(_db.collection('careers').doc(careerId), {
          'title': title.trim(),
          'pay': pay.trim().isEmpty ? 'Thỏa thuận' : pay.trim(),
          'description': description.trim(),
          'requirements': requirements,
          'status': status,
          'updated_at': FieldValue.serverTimestamp(),
        }),
      );

  /// Bật/Tắt nhanh trạng thái bài tuyển dụng ('active' <-> 'paused') + ghi audit_logs
  Future<void> toggleCareerStatus({
    required String careerId,
    required String title,
    required String newStatus,
    required String adminUid,
    required String adminEmail,
    String reason = '',
  }) {
    final statusLabel =
        newStatus == 'active' ? 'Đang tuyển' : 'Tạm dừng nhận hồ sơ';
    return _runAuditedBatch(
      adminUid: adminUid,
      adminEmail: adminEmail,
      action: 'career.status_change',
      targetType: 'career',
      targetId: careerId,
      reason: reason,
      defaultReason: 'Admin đổi trạng thái tin tuyển dụng',
      details: 'Đổi trạng thái tin "$title" -> $statusLabel ($newStatus)',
      mutate: (batch) => batch.update(_db.collection('careers').doc(careerId), {
        'status': newStatus,
        'updated_at': FieldValue.serverTimestamp(),
      }),
    );
  }

  /// Xóa bài đăng tuyển dụng + ghi audit_logs
  Future<void> deleteCareer({
    required String careerId,
    required String title,
    required String adminUid,
    required String adminEmail,
    String reason = '',
  }) =>
      _runAuditedBatch(
        adminUid: adminUid,
        adminEmail: adminEmail,
        action: 'career.delete',
        targetType: 'career',
        targetId: careerId,
        reason: reason,
        defaultReason: 'Admin xóa tin tuyển dụng',
        details: 'Đã xóa tin tuyển dụng "$title" (ID: $careerId)',
        mutate: (batch) =>
            batch.delete(_db.collection('careers').doc(careerId)),
      );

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
          fee: (data['fee'] as num?) ?? (data['delivery_fee'] as num?) ?? 0,
        );
      }).toList();
      list.sort((a, b) => a.label.compareTo(b.label));
      return list;
    });
  }

  static String _slugifyZonePart(String value) {
    final base = normalizeSearch(value)
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return base.isEmpty ? 'toan' : base;
  }

  /// Bộ bảng phí chuẩn theo khu vực: Nội thành TP lớn Free Ship (0đ), Ngoại thành 15k, lân cận 15k-25k.
  static const List<({String id, String city, String district, num fee})>
      defaultDeliveryZonePresets = [
    (id: 'ha_noi_noi_thanh', city: 'Hà Nội', district: 'Nội thành', fee: 0),
    (id: 'ha_noi_ngoai_thanh', city: 'Hà Nội', district: 'Ngoại thành', fee: 15000),
    (id: 'tp_hcm_noi_thanh', city: 'TP. Hồ Chí Minh', district: 'Nội thành', fee: 0),
    (id: 'tp_hcm_ngoai_thanh', city: 'TP. Hồ Chí Minh', district: 'Ngoại thành', fee: 15000),
    (id: 'da_nang_noi_thanh', city: 'Đà Nẵng', district: 'Nội thành', fee: 0),
    (id: 'da_nang_ngoai_thanh', city: 'Đà Nẵng', district: 'Ngoại thành', fee: 15000),
    (id: 'hai_phong_noi_thanh', city: 'Hải Phòng', district: 'Nội thành', fee: 15000),
    (id: 'hai_phong_ngoai_thanh', city: 'Hải Phòng', district: 'Ngoại thành', fee: 25000),
    (id: 'can_tho_noi_thanh', city: 'Cần Thơ', district: 'Nội thành', fee: 15000),
    (id: 'can_tho_ngoai_thanh', city: 'Cần Thơ', district: 'Ngoại thành', fee: 25000),
    (id: 'bac_ninh_toan', city: 'Bắc Ninh', district: '', fee: 20000),
    (id: 'hung_yen_toan', city: 'Hưng Yên', district: '', fee: 20000),
    (id: 'binh_duong_toan', city: 'Bình Dương', district: '', fee: 20000),
    (id: 'dong_nai_toan', city: 'Đồng Nai', district: '', fee: 20000),
  ];

  Future<void> saveDeliveryZone({
    String? zoneId,
    required String city,
    required String district,
    required num fee,
    required String adminUid,
    required String adminEmail,
  }) async {
    final trimmedCity = city.trim();
    final trimmedDistrict = district.trim();
    final isNew = zoneId == null || zoneId.trim().isEmpty;
    final generatedId =
        '${_slugifyZonePart(trimmedCity)}_${_slugifyZonePart(trimmedDistrict)}';
    final docRef = isNew
        ? _db.collection('delivery_zones').doc(generatedId)
        : _db.collection('delivery_zones').doc(zoneId.trim());
    final displayName = trimmedDistrict.isNotEmpty
        ? '$trimmedCity ($trimmedDistrict)'
        : '$trimmedCity toàn TP/Tỉnh';
    final payload = <String, dynamic>{
      'name': displayName,
      'city': trimmedCity,
      'district': trimmedDistrict,
      'fee': fee,
      'delivery_fee': fee,
      'is_active': true,
      'deleted_at': null,
      'updated_at': FieldValue.serverTimestamp(),
    };

    try {
      await _runAuditedBatch(
        adminUid: adminUid,
        adminEmail: adminEmail,
        action: isNew ? 'delivery_zone.create' : 'delivery_zone.update',
        targetType: 'delivery_zone',
        targetId: docRef.id,
        reason: isNew ? 'Thêm vùng giao hàng mới' : 'Cập nhật phí vùng giao hàng',
        details:
            '${isNew ? "Thêm" : "Cập nhật"} vùng "$displayName" — Phí: $fee đ',
        mutate: (batch) => batch.set(
          docRef,
          payload,
          SetOptions(merge: true),
        ),
      );
    } catch (_) {
      await docRef.set(payload, SetOptions(merge: true));
    }
  }

  /// Nạp nhanh bộ bảng phí vận chuyển tiêu chuẩn (Nội thành TP lớn Free Ship, Ngoại thành 15k, Lân cận 15k-25k).
  Future<void> seedDefaultDeliveryZones({
    required String adminUid,
    required String adminEmail,
  }) async {
    final batch = _db.batch();
    for (final p in defaultDeliveryZonePresets) {
      final docRef = _db.collection('delivery_zones').doc(p.id);
      final displayName = p.district.isNotEmpty
          ? '${p.city} (${p.district})'
          : '${p.city} toàn TP/Tỉnh';
      batch.set(
        docRef,
        {
          'name': displayName,
          'city': p.city,
          'district': p.district,
          'fee': p.fee,
          'delivery_fee': p.fee,
          'is_active': true,
          'deleted_at': null,
          'updated_at': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    }
    // Xoá doc cũ ha_noi_toan (30k) để tránh chồng chéo với ha_noi_noi_thanh / ha_noi_ngoai_thanh
    batch.delete(_db.collection('delivery_zones').doc('ha_noi_toan'));
    // Cập nhật phí giao liên tỉnh mặc định 35.000đ
    batch.set(
      _db.collection('settings').doc('store'),
      {
        'delivery_fee_flat': 35000,
        'updated_at': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    await batch.commit();
  }

  Future<void> deleteDeliveryZone({
    required String zoneId,
    required String label,
    required String adminUid,
    required String adminEmail,
  }) async {
    final docRef = _db.collection('delivery_zones').doc(zoneId.trim());
    try {
      await _runAuditedBatch(
        adminUid: adminUid,
        adminEmail: adminEmail,
        action: 'delivery_zone.delete',
        targetType: 'delivery_zone',
        targetId: zoneId,
        reason: 'Admin xoá vùng giao hàng',
        details: 'Đã xoá vùng giao hàng "$label" (ID: $zoneId)',
        mutate: (batch) => batch.delete(docRef),
      );
    } catch (_) {
      await docRef.delete();
    }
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
      if (icon != null && icon.trim().isNotEmpty) 'icon': icon.trim(),
      if (description != null && description.trim().isNotEmpty)
        'description': description.trim()
      else if (!isNew)
        'description': FieldValue.delete(),
    };

    await _runAuditedBatch(
      adminUid: adminUid,
      adminEmail: adminEmail,
      action: isNew ? 'category.create' : 'category.update',
      targetType: 'category',
      targetId: docRef.id,
      reason: reason,
      defaultReason:
          isNew ? 'Tạo danh mục sản phẩm mới' : 'Cập nhật danh mục sản phẩm',
      details:
          '${isNew ? "Tạo" : "Cập nhật"} danh mục "$safeName" (Thứ tự: $safeOrder, ${isActive ? "Hiển thị" : "Tạm ẩn"})',
      mutate: (batch) => batch.set(docRef, data, SetOptions(merge: true)),
    );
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
  }) =>
      _runAuditedBatch(
        adminUid: adminUid,
        adminEmail: adminEmail,
        action: 'category.toggle_active',
        targetType: 'category',
        targetId: categoryId,
        reason: reason,
        defaultReason: 'Admin thay đổi hiển thị danh mục',
        details:
            '${nextActive ? "Hiển thị" : "Tạm ẩn"} danh mục "$categoryName" trên trang cửa hàng',
        mutate: (batch) =>
            batch.update(_db.collection('categories').doc(categoryId), {
          'is_active': nextActive,
          'updated_at': FieldValue.serverTimestamp(),
        }),
      );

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

    await runChunkedBatches(
      _db,
      prodSnap.docs,
      apply: (batch, d) {
        batch.update(d.reference, {'category_id': targetCategoryId!.trim()});
        return 1;
      },
    );

    final details = productCount > 0 && targetCategoryName != null
        ? 'Đã chuyển $productCount sản phẩm từ "$sourceCategoryName" sang "$targetCategoryName"'
            '${deleteSourceAfterMove ? ' và xoá danh mục cũ' : ''}'
        : deleteSourceAfterMove
            ? 'Đã xoá danh mục trống "$sourceCategoryName"'
            : 'Không có sản phẩm nào cần chuyển từ "$sourceCategoryName"';

    await _runAuditedBatch(
      adminUid: adminUid,
      adminEmail: adminEmail,
      action: deleteSourceAfterMove ? 'category.delete' : 'category.migrate',
      targetType: 'category',
      targetId: sourceCategoryId,
      reason: reason,
      defaultReason: deleteSourceAfterMove
          ? 'Admin xoá danh mục sản phẩm'
          : 'Admin chuyển sản phẩm sang danh mục khác',
      details: details,
      mutate: (batch) {
        if (deleteSourceAfterMove) {
          batch.delete(_db.collection('categories').doc(sourceCategoryId));
        }
      },
    );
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
    await _runAuditedBatch(
      adminUid: adminUid,
      adminEmail: adminEmail,
      action: 'order.vat_issued',
      targetType: 'order',
      targetId: orderId,
      reason: reason,
      defaultReason: 'Kế toán / Admin xác nhận đã xuất hoá đơn VAT',
      details:
          'Đã xuất HĐ VAT số $safeNo cho đơn $shortCode ($companyName • MST: $taxCode)',
      mutate: (batch) => batch.update(_db.collection('orders').doc(orderId), {
        'invoice_issued': true,
        'invoice_number': safeNo,
        'invoice_issued_at': FieldValue.serverTimestamp(),
        'invoice_issued_by': adminEmail,
      }),
    );
  }

  /// Thu hồi / đặt lại trạng thái chờ xuất hoá đơn VAT (nếu nhập nhầm hoặc huỷ số HĐ).
  Future<void> revertVatInvoiceIssued({
    required String orderId,
    required String shortCode,
    required String reason,
    required String adminUid,
    required String adminEmail,
  }) =>
      _runAuditedBatch(
        adminUid: adminUid,
        adminEmail: adminEmail,
        action: 'order.vat_revert',
        targetType: 'order',
        targetId: orderId,
        reason: reason,
        defaultReason: 'Đặt lại trạng thái chờ xuất hoá đơn VAT',
        details: 'Đặt lại trạng thái chờ xuất HĐ VAT cho đơn $shortCode',
        mutate: (batch) => batch.update(_db.collection('orders').doc(orderId), {
          'invoice_issued': false,
          'invoice_number': '',
          'invoice_issued_by': '',
        }),
      );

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
    await _runAuditedBatch(
      adminUid: adminUid,
      adminEmail: adminEmail,
      action: 'product.price_update',
      targetType: 'product',
      targetId: productId,
      reason: reason,
      defaultReason: 'Admin cập nhật nhanh giá sản phẩm',
      details:
          'Đổi giá "$productName": ${formatPrice(oldPrice)} → ${formatPrice(newPrice)}',
      mutate: (batch) =>
          batch.update(_db.collection('products').doc(productId), {
        'price': newPrice,
      }),
    );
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

    await runChunkedBatches(
      _db,
      productIds,
      apply: (batch, pid) {
        batch.update(_db.collection('products').doc(pid), {
          'category_id': targetCategoryId,
        });
        return 1;
      },
    );

    await _runAuditedBatch(
      adminUid: adminUid,
      adminEmail: adminEmail,
      action: 'product.category_change',
      targetType: 'category',
      targetId: targetCategoryId,
      reason: reason,
      defaultReason: 'Chuyển sản phẩm sang danh mục khác',
      details:
          'Đã chuyển ${productIds.length} sản phẩm sang danh mục "$targetCategoryName"',
      mutate: (_) {},
    );
    return productIds.length;
  }
}
