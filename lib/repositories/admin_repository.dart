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
part 'admin_repository_ops.dart';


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
}
