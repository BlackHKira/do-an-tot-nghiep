part of 'admin_repository.dart';

extension AdminRepositoryOps on AdminRepository {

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
    for (final p in AdminRepository.defaultDeliveryZonePresets) {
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
