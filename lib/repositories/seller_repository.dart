// lib/repositories/seller_repository.dart
// Repository quản lý các nghiệp vụ Người bán (Seller):
// - Đơn hàng (duyệt đơn, chuyển trạng thái, trừ kho, xác nhận thanh toán VietQR)
// - Sản phẩm (thêm, sửa, nén ảnh base64, cập nhật thông số specs)
// - Tồn kho (nhập kho, điều chỉnh kho, ghi stock_movements)

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;

import '../models/order.dart';
import '../models/product.dart';
import '../models/stock_movement.dart';
import 'repository_helpers.dart';

class SellerStockItem {
  const SellerStockItem({
    required this.productId,
    required this.productName,
    required this.sku,
    required this.categoryId,
    required this.price,
    required this.isAvailable,
    required this.stockOnHand,
    required this.stockReserved,
    required this.stockAvailable,
    this.imageData,
    this.images = const <String>[],
    this.options = const <ProductOption>[],
    this.description,
  });

  final String productId;
  final String productName;
  final String sku;
  final String categoryId;
  final num price;
  final bool isAvailable;
  final int stockOnHand;
  final int stockReserved;
  final int stockAvailable;
  final String? imageData;
  final List<String> images;
  final List<ProductOption> options;
  final String? description;

  bool get isOutOfStock => stockAvailable <= 0;
  bool isLowStockWith(int threshold) =>
      stockAvailable > 0 && stockAvailable <= threshold;
  bool get isLowStock => isLowStockWith(5);

  /// Khoảng giá (min - max) nếu sản phẩm có các tuỳ chọn biến thể chênh lệch giá.
  ({num minPrice, num maxPrice}) get priceRange {
    if (options.isEmpty) return (minPrice: price, maxPrice: price);
    num minDiff = 0;
    num maxDiff = 0;
    for (final opt in options) {
      if (opt.choices.isEmpty) continue;
      num optMin = 0;
      num optMax = 0;
      for (final c in opt.choices) {
        if (c.priceDiff < optMin) optMin = c.priceDiff;
        if (c.priceDiff > optMax) optMax = c.priceDiff;
      }
      minDiff += optMin;
      maxDiff += optMax;
    }
    final min = price + minDiff;
    final max = price + maxDiff;
    return (
      minPrice: min < 0 ? 0 : min,
      maxPrice: max < 0 ? 0 : max,
    );
  }
}

class SellerRepository {
  SellerRepository(this._db);

  final FirebaseFirestore _db;

  // ═══════════════════════════════════════════════════════════════════════════
  // 1. QUẢN LÝ ĐƠN HÀNG (Order Processing)
  // ═══════════════════════════════════════════════════════════════════════════

  /// Stream toàn bộ danh sách đơn hàng cho Người bán / Admin (isStaff).
  /// Giới hạn mặc định [limit] = 200 đơn mới nhất để tránh đọc quá tải khi dữ liệu lớn.
  Stream<List<Order>> allOrdersStream({int limit = 200}) {
    return _db
        .collection('orders')
        .orderBy('created_at', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => Order.fromFirestore(d.id, d.data()))
            .toList());
  }

  /// Kiểm tra tồn kho có thể giữ chỗ (Anti-Overselling tầng 2) trước khi duyệt đơn.
  static void validateReservableStock({
    required String orderShortCode,
    required String productId,
    required int requestedQty,
    required int onHand,
    required int reserved,
    required int available,
  }) {
    final maxByOnHand = (onHand - reserved) > 0 ? (onHand - reserved) : 0;
    final maxReservable = available < maxByOnHand ? available : maxByOnHand;
    if (maxReservable < requestedQty) {
      throw StateError(
        'Không đủ tồn kho khả dụng để xác nhận đơn $orderShortCode: '
        'sản phẩm $productId chỉ còn $maxReservable khả dụng (đơn yêu cầu $requestedQty). '
        'Vui lòng nhập thêm kho hoặc huỷ đơn hàng.',
      );
    }
  }

  /// Duyệt đơn hàng: chuyển status từ pending -> confirmed
  /// Đồng thời thực hiện trừ tồn kho theo số lượng sản phẩm trong đơn và ghi nhật ký stock_movements.
  Future<void> confirmOrder({
    required Order order,
    required String staffUid,
  }) async {
    final orderRef = _db.collection('orders').doc(order.id);
    final qtyByProduct = await fetchOrderQtyByProduct(orderRef);

    final batch = _db.batch();
    batch.update(orderRef, {'status': OrderStatus.confirmed.name});
    appendOrderHistory(
      batch,
      orderRef,
      fromStatus: OrderStatus.pending.name,
      toStatus: OrderStatus.confirmed.name,
      actorId: staffUid,
    );

    for (final entry in qtyByProduct.entries) {
      final invRef = _db.collection('inventory').doc(entry.key);
      final invDoc = await invRef.get();
      if (!invDoc.exists) {
        throw StateError(
          'Không tìm thấy bản ghi tồn kho cho sản phẩm ${entry.key} trong đơn ${order.shortCode}.',
        );
      }
      final inv = readInventoryNumbers(invDoc.data() ?? {});

      // Chống bán vượt tồn kho (Anti-Overselling tầng 2): tuyệt đối không duyệt
      // đơn sang confirmed nếu tồn kho khả dụng không đủ cho số lượng đơn đặt.
      validateReservableStock(
        orderShortCode: order.shortCode,
        productId: entry.key,
        requestedQty: entry.value,
        onHand: inv.onHand,
        reserved: inv.reserved,
        available: inv.available,
      );

      batch.update(invRef, {
        'stock_on_hand': inv.onHand,
        'stock_reserved': inv.reserved + entry.value,
        'stock_available': inv.available - entry.value,
        'updated_at': FieldValue.serverTimestamp(),
      });
      appendStockMovement(
        _db,
        batch,
        productId: entry.key,
        type: 'reserve',
        quantity: entry.value,
        reason: 'Giữ chỗ tồn kho cho đơn hàng ${order.shortCode}',
        actorId: staffUid,
      );
    }

    await batch.commit();
  }

  /// Chuyển bước trạng thái đơn hàng (packing, shipped, delivered, completed)
  Future<void> updateOrderStatus({
    required Order order,
    required OrderStatus nextStatus,
    required String staffUid,
  }) async {
    final orderRef = _db.collection('orders').doc(order.id);
    final batch = _db.batch();

    batch.update(orderRef, {
      'status': nextStatus.name,
      if (nextStatus == OrderStatus.delivered)
        'delivered_at': FieldValue.serverTimestamp(),
    });
    appendOrderHistory(
      batch,
      orderRef,
      fromStatus: order.status.name,
      toStatus: nextStatus.name,
      actorId: staffUid,
    );

    final wasReservedStage = order.status == OrderStatus.confirmed ||
        order.status == OrderStatus.packing ||
        order.status == OrderStatus.shipped;
    final isDeliveredStage = nextStatus == OrderStatus.delivered ||
        nextStatus == OrderStatus.completed;

    // Khấu trừ chính thức vào stock_on_hand và giải phóng stock_reserved (Δavailable = 0).
    if (wasReservedStage && isDeliveredStage) {
      final qtyByProduct = await fetchOrderQtyByProduct(orderRef);
      for (final entry in qtyByProduct.entries) {
        final invRef = _db.collection('inventory').doc(entry.key);
        final invDoc = await invRef.get();
        if (!invDoc.exists) continue;
        final inv = readInventoryNumbers(invDoc.data() ?? {});
        final maxDeduct =
            inv.reserved < inv.onHand ? inv.reserved : inv.onHand;
        final deducted = entry.value <= maxDeduct ? entry.value : maxDeduct;

        if (deducted > 0) {
          batch.update(invRef, {
            'stock_on_hand': inv.onHand - deducted,
            'stock_reserved': inv.reserved - deducted,
            'stock_available': inv.available,
            'updated_at': FieldValue.serverTimestamp(),
          });
          appendStockMovement(
            _db,
            batch,
            productId: entry.key,
            type: 'sale_online',
            quantity: -deducted,
            reason: 'Xuất kho hoàn tất giao đơn ${order.shortCode}',
            actorId: staffUid,
          );
        }
      }
    }

    // Nếu đơn giao thành công (delivered / completed) và là COD mà chưa thu tiền:
    // Tự động ghi nhận thanh toán tiền mặt theo quy tắc codHasProof() trong rules.
    if (isDeliveredStage &&
        order.paymentMethod == PaymentMethod.cod &&
        order.paymentStatus != PaymentStatus.paid) {
      batch.update(orderRef, {'payment_status': PaymentStatus.paid.name});
      batch.set(_db.collection('payments').doc(order.id), {
        'order_id': order.id,
        'method': 'cod',
        'status': 'paid',
        'amount': order.total,
        'cod_collected_amount': order.total,
        'collected_by': staffUid,
        'collected_at': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();
  }

  /// Xác nhận đã nhận tiền thanh toán (dành cho đơn chuyển khoản VietQR)
  Future<void> confirmBankTransferPayment({
    required Order order,
    required String staffUid,
  }) async {
    final batch = _db.batch();
    batch.update(_db.collection('orders').doc(order.id), {
      'payment_status': PaymentStatus.paid.name,
    });
    batch.set(_db.collection('payments').doc(order.id), {
      'order_id': order.id,
      'method': 'bank_transfer',
      'status': 'paid',
      'amount': order.total,
      'verified_by': staffUid,
      'created_at': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  /// Người bán huỷ đơn hàng (kèm lý do huỷ)
  Future<void> cancelOrderByStaff({
    required Order order,
    required String reason,
    required String staffUid,
  }) async {
    final orderRef = _db.collection('orders').doc(order.id);
    final batch = _db.batch();

    batch.update(orderRef, {
      'status': OrderStatus.canceled.name,
      'cancel_reason': reason,
      'canceled_by': staffUid,
    });
    appendOrderHistory(
      batch,
      orderRef,
      fromStatus: order.status.name,
      toStatus: OrderStatus.canceled.name,
      actorId: staffUid,
      reason: reason,
    );

    if (order.status != OrderStatus.pending) {
      final qtyByProduct = await fetchOrderQtyByProduct(orderRef);
      final isReservedStage = order.status == OrderStatus.confirmed ||
          order.status == OrderStatus.packing ||
          order.status == OrderStatus.shipped;

      for (final entry in qtyByProduct.entries) {
        final invRef = _db.collection('inventory').doc(entry.key);
        final invDoc = await invRef.get();
        if (!invDoc.exists) continue;
        final inv = readInventoryNumbers(invDoc.data() ?? {});

        if (isReservedStage && inv.reserved > 0) {
          final released =
              entry.value <= inv.reserved ? entry.value : inv.reserved;
          batch.update(invRef, {
            'stock_on_hand': inv.onHand,
            'stock_available': inv.available + released,
            'stock_reserved': inv.reserved - released,
            'updated_at': FieldValue.serverTimestamp(),
          });
          appendStockMovement(
            _db,
            batch,
            productId: entry.key,
            type: 'release',
            quantity: released,
            reason: 'Giải phóng giữ chỗ do huỷ đơn ${order.shortCode}',
            actorId: staffUid,
          );
        } else {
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
            reason: 'Hoàn kho do huỷ đơn ${order.shortCode}',
            actorId: staffUid,
          );
        }
      }
    }

    await batch.commit();
  }

  /// Hoàn tiền cho khách (đơn đã huỷ sau khi thanh toán hoặc đơn khách yêu cầu trả hàng trong 7 ngày).
  /// Nếu là đơn trả hàng sau khi giao/hoàn tất, tự động nhập hoàn kho và ghi nhận `stock_movements`.
  Future<void> refundOrderPayment({
    required Order order,
    required String refundNote,
    required String staffUid,
  }) async {
    final orderRef = _db.collection('orders').doc(order.id);
    final payRef = _db.collection('payments').doc(order.id);
    final paySnap = await payRef.get();

    final trimmedNote = refundNote.trim();
    final effectiveNote =
        trimmedNote.isEmpty ? 'Hoàn tiền cho khách' : trimmedNote;

    final batch = _db.batch();

    final orderUpdates = <String, dynamic>{
      'payment_status': PaymentStatus.refunded.name,
      'updated_at': FieldValue.serverTimestamp(),
    };
    if (order.status == OrderStatus.canceled) {
      orderUpdates['canceled_by'] = staffUid;
      if (order.cancelReason == null || order.cancelReason!.isEmpty) {
        orderUpdates['cancel_reason'] = effectiveNote;
      }
    }
    batch.update(orderRef, orderUpdates);

    if (paySnap.exists) {
      if (paySnap.data()?['status'] == 'paid') {
        batch.update(payRef, {
          'status': 'refunded',
          'refund_reason': effectiveNote,
          'refunded_by': staffUid,
          'refunded_at': FieldValue.serverTimestamp(),
        });
      }
    } else {
      batch.set(payRef, {
        'order_id': order.id,
        'method': order.paymentMethod.value,
        'status': 'refunded',
        'amount': order.total,
        'refund_reason': effectiveNote,
        'refunded_by': staffUid,
        'refunded_at': FieldValue.serverTimestamp(),
        'created_at': FieldValue.serverTimestamp(),
      });
    }

    if (order.returnRequested && order.isDeliveredOrCompleted) {
      final qtyByProduct = await fetchOrderQtyByProduct(orderRef);
      for (final entry in qtyByProduct.entries) {
        final invRef = _db.collection('inventory').doc(entry.key);
        final invDoc = await invRef.get();
        if (!invDoc.exists) continue;
        final inv = readInventoryNumbers(invDoc.data() ?? {});
        final qty = entry.value;
        batch.update(invRef, {
          'stock_on_hand': inv.onHand + qty,
          'stock_available': inv.available + qty,
          'stock_reserved': inv.reserved,
          'updated_at': FieldValue.serverTimestamp(),
        });
        appendStockMovement(
          _db,
          batch,
          productId: entry.key,
          type: 'return',
          quantity: qty,
          reason: 'Nhập hoàn trả hàng đơn ${order.shortCode}: $effectiveNote',
          actorId: staffUid,
        );
      }
    }

    appendOrderHistory(
      batch,
      orderRef,
      fromStatus: order.status.name,
      toStatus: order.status.name,
      actorId: staffUid,
      reason: order.returnRequested
          ? 'Đã nhận hàng trả & hoàn tiền: $effectiveNote'
          : 'Đã hoàn tiền cho khách: $effectiveNote',
    );

    await batch.commit();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 2. QUẢN LÝ SẢN PHẨM & TỒN KHO (Products & Inventory)
  // ═══════════════════════════════════════════════════════════════════════════

  static List<ProductOption> _parseOptions(dynamic rawOptions) {
    if (rawOptions is! List) return const [];
    return [
      for (final item in rawOptions)
        if (item is Map<String, dynamic>)
          ProductOption.fromMap(item)
        else if (item is Map)
          ProductOption.fromMap(Map<String, dynamic>.from(item)),
    ];
  }

  static List<String> _parseImages(String? primaryImg, dynamic rawImages) {
    final images = <String>[];
    if (primaryImg != null && primaryImg.isNotEmpty) images.add(primaryImg);
    if (rawImages is List) {
      for (final item in rawImages) {
        if (item is String && item.isNotEmpty && !images.contains(item)) {
          images.add(item);
        }
      }
    }
    return images;
  }

  /// Stream danh sách sản phẩm kèm dữ liệu tồn kho tổng hợp cho người bán.
  /// Kết hợp 2 luồng realtime độc lập (`products` và `inventory`).
  Stream<List<SellerStockItem>> sellerProductsStream() {
    return Stream.multi((controller) {
      QuerySnapshot<Map<String, dynamic>>? latestProds;
      Map<String, Map<String, dynamic>> latestInvMap = const {};
      bool hasProds = false;
      bool hasInv = false;

      void emitIfReady() {
        if (!hasProds || !hasInv || latestProds == null) return;
        final items = latestProds!.docs.map((d) {
          final data = d.data();
          final inv = readInventoryNumbers(latestInvMap[d.id] ?? const {});
          final rawImages = data['images'];
          final rawImg = (data['image_data'] as String?) ??
              ((rawImages is List && rawImages.isNotEmpty)
                  ? rawImages.first as String
                  : null);

          return SellerStockItem(
            productId: d.id,
            productName: data['name'] as String? ?? '',
            sku: data['sku'] as String? ?? '',
            categoryId: data['category_id'] as String? ?? '',
            price: (data['price'] as num?) ?? 0,
            isAvailable: data['is_available'] as bool? ?? true,
            imageData: rawImg,
            images: _parseImages(rawImg, rawImages),
            options: _parseOptions(data['options']),
            description: data['description'] as String?,
            stockOnHand: inv.onHand,
            stockReserved: inv.reserved,
            stockAvailable: inv.available,
          );
        }).toList()
          ..sort((a, b) => a.productName.compareTo(b.productName));

        controller.add(items);
      }

      final prodSub = _db.collection('products').snapshots().listen(
        (snap) {
          latestProds = snap;
          hasProds = true;
          emitIfReady();
        },
        onError: controller.addError,
      );

      final invSub = _db.collection('inventory').snapshots().listen(
        (snap) {
          latestInvMap = {for (final d in snap.docs) d.id: d.data()};
          hasInv = true;
          emitIfReady();
        },
        onError: controller.addError,
      );

      controller.onCancel = () async {
        await prodSub.cancel();
        await invSub.cancel();
      };
    });
  }

  /// Thêm hoặc sửa sản phẩm và thông số kỹ thuật (Specs)
  Future<String> saveProduct({
    required String? productId,
    required String name,
    required String sku,
    required String categoryId,
    required num price,
    required bool isAvailable,
    required String description,
    required String? imageData,
    required Map<String, String> specs,
    required int initialStock,
    required String staffUid,
    List<ProductOption>? options,
    Set<String>? removedSpecKeys,
    List<String>? images,
  }) async {
    final isNew = productId == null || productId.isEmpty;
    final id = isNew ? _db.collection('products').doc().id : productId;

    final batch = _db.batch();
    final prodRef = _db.collection('products').doc(id);

    final prodData = <String, dynamic>{
      'name': name.trim(),
      'sku': sku.trim(),
      'category_id': categoryId,
      'price': price,
      'is_available': isAvailable,
      'description': description.trim(),
      if (options != null) 'options': options.map((o) => o.toMap()).toList(),
    };
    if (images != null && images.isNotEmpty) {
      prodData['images'] = images;
      prodData['image_data'] = images.first;
      if (images.length > 1) {
        prodData['image_data_2'] = images[1];
      } else if (!isNew) {
        prodData['image_data_2'] = FieldValue.delete();
      }
    } else if (imageData != null && imageData.isNotEmpty) {
      prodData['image_data'] = imageData;
      prodData['images'] = [imageData];
    } else if (!isNew) {
      prodData['image_data'] = FieldValue.delete();
      prodData['image_data_2'] = FieldValue.delete();
      prodData['images'] = FieldValue.delete();
    }

    batch.set(prodRef, prodData, SetOptions(merge: true));

    for (final entry in specs.entries) {
      final key = entry.key.trim();
      final val = entry.value.trim();
      if (key.isEmpty) continue;
      final specRef = prodRef.collection('specs').doc(key);
      if (val.isNotEmpty) {
        batch.set(specRef, {'value': val});
      } else if (!isNew) {
        batch.delete(specRef);
      }
    }
    if (!isNew && removedSpecKeys != null) {
      for (final removedKey in removedSpecKeys) {
        final k = removedKey.trim();
        if (k.isNotEmpty && !specs.containsKey(k)) {
          batch.delete(prodRef.collection('specs').doc(k));
        }
      }
    }

    if (isNew) {
      batch.set(_db.collection('inventory').doc(id), {
        'stock_on_hand': initialStock,
        'stock_reserved': 0,
        'stock_available': initialStock,
        'updated_at': FieldValue.serverTimestamp(),
      });
      if (initialStock > 0) {
        appendStockMovement(
          _db,
          batch,
          productId: id,
          type: 'purchase',
          quantity: initialStock,
          reason: 'Khởi tạo tồn kho ban đầu',
          actorId: staffUid,
        );
      }
    }

    await batch.commit();
    return id;
  }

  /// Ngưỡng kiểm soát nội bộ 2 lớp (Maker-Checker): biến động kho thủ công
  /// có biên độ >= 20 sản phẩm hoặc giảm kho thủ công sẽ tự động gắn cờ cần Admin hậu kiểm.
  static const int highDeltaAuditThreshold = 20;

  static bool shouldFlagAdminReview(int deltaQuantity) =>
      deltaQuantity < 0 || deltaQuantity.abs() >= highDeltaAuditThreshold;

  /// Điều chỉnh số lượng nhập kho / xuất kho
  Future<void> adjustStock({
    required String productId,
    required int deltaQuantity,
    required String reason,
    required String staffUid,
  }) async {
    final invRef = _db.collection('inventory').doc(productId);
    final invDoc = await invRef.get();
    final batch = _db.batch();
    final flagReview = shouldFlagAdminReview(deltaQuantity);

    if (!invDoc.exists) {
      final initial = deltaQuantity > 0 ? deltaQuantity : 0;
      batch.set(invRef, {
        'stock_on_hand': initial,
        'stock_reserved': 0,
        'stock_available': initial,
        'updated_at': FieldValue.serverTimestamp(),
      });
      appendStockMovement(
        _db,
        batch,
        productId: productId,
        type: 'purchase',
        quantity: initial,
        reason:
            reason.trim().isNotEmpty ? reason.trim() : 'Khởi tạo tồn kho ban đầu',
        actorId: staffUid,
        requiresAdminReview: flagReview,
      );
      await batch.commit();
      return;
    }

    final inv = readInventoryNumbers(invDoc.data() ?? {});
    final newOnHand = inv.onHand + deltaQuantity;
    final newAvailable = inv.available + deltaQuantity;
    if (newOnHand < 0 || newAvailable < 0) {
      throw StateError('Số lượng tồn kho không thể âm');
    }

    batch.update(invRef, {
      'stock_on_hand': newOnHand,
      'stock_reserved': inv.reserved,
      'stock_available': newAvailable,
      'updated_at': FieldValue.serverTimestamp(),
    });
    appendStockMovement(
      _db,
      batch,
      productId: productId,
      type: deltaQuantity > 0 ? 'purchase' : 'adjustment',
      quantity: deltaQuantity,
      reason: reason.trim().length >= 3
          ? reason.trim()
          : 'Điều chỉnh tồn kho ($deltaQuantity)',
      actorId: staffUid,
      requiresAdminReview: flagReview,
    );
    await batch.commit();
  }

  /// Nhập / điều chỉnh tồn kho hàng loạt cho nhiều mặt hàng cùng lúc (dùng cho Bù hàng nhanh 1-click & Nhập từ CSV).
  /// Trả về số lượng mặt hàng đã được cập nhật thành công.
  Future<int> batchAdjustStock({
    required List<({String productId, int deltaQuantity, String? customReason})>
        items,
    required String defaultReason,
    required String staffUid,
  }) async {
    final validItems = items.where((i) => i.deltaQuantity != 0).toList();
    if (validItems.isEmpty) return 0;

    final invSnap = await _db.collection('inventory').get();
    final invMap = {for (final d in invSnap.docs) d.id: d.data()};

    return runChunkedBatches(
      _db,
      validItems,
      apply: (batch, entry) {
        final invRef = _db.collection('inventory').doc(entry.productId);
        final existing = invMap[entry.productId];
        final delta = entry.deltaQuantity;
        final reasonText = (entry.customReason != null &&
                entry.customReason!.trim().isNotEmpty)
            ? entry.customReason!.trim()
            : defaultReason.trim();

        if (existing == null) {
          if (delta <= 0) return 0;
          batch.set(invRef, {
            'stock_on_hand': delta,
            'stock_reserved': 0,
            'stock_available': delta,
            'updated_at': FieldValue.serverTimestamp(),
          });
        } else {
          final inv = readInventoryNumbers(existing);
          final newOnHand = inv.onHand + delta;
          final newAvailable = inv.available + delta;
          if (newOnHand < 0 || newAvailable < 0) return 0;
          batch.update(invRef, {
            'stock_on_hand': newOnHand,
            'stock_reserved': inv.reserved,
            'stock_available': newAvailable,
            'updated_at': FieldValue.serverTimestamp(),
          });
        }

        appendStockMovement(
          _db,
          batch,
          productId: entry.productId,
          type: delta > 0 ? 'purchase' : 'adjustment',
          quantity: delta,
          reason: reasonText.length >= 3
              ? reasonText
              : 'Điều chỉnh tồn kho ($delta)',
          actorId: staffUid,
          requiresAdminReview: shouldFlagAdminReview(delta),
        );
        return 2;
      },
    );
  }

  /// Bật / Tắt trạng thái bán của sản phẩm (is_available) trực tiếp
  Future<void> toggleProductAvailability({
    required String productId,
    required bool isAvailable,
  }) =>
      _db
          .collection('products')
          .doc(productId)
          .update({'is_available': isAvailable});

  /// Bật / Tắt trạng thái bán hàng loạt cho nhiều sản phẩm cùng lúc
  Future<int> batchToggleAvailability({
    required List<String> productIds,
    required bool isAvailable,
  }) async {
    if (productIds.isEmpty) return 0;
    return runChunkedBatches(
      _db,
      productIds,
      apply: (batch, id) {
        batch.update(
            _db.collection('products').doc(id), {'is_available': isAvailable});
        return 1;
      },
    );
  }

  /// Xoá hàng loạt nhiều sản phẩm
  Future<({int deletedCount, List<String> skippedNames})> batchDeleteProducts({
    required List<SellerStockItem> items,
    required String staffUid,
    String? staffEmail,
  }) async {
    final skippedNames = <String>[];
    final itemsToDelete = <SellerStockItem>[];

    for (final item in items) {
      if (item.stockReserved > 0) {
        skippedNames.add(item.productName);
      } else {
        itemsToDelete.add(item);
      }
    }

    for (final item in itemsToDelete) {
      await deleteProduct(
        item: item,
        adminUid: staffUid,
        adminEmail: staffEmail,
      );
    }

    return (deletedCount: itemsToDelete.length, skippedNames: skippedNames);
  }

  /// Nhập danh sách sản phẩm từ file Excel/CSV vào hệ thống
  Future<int> batchImportProducts({
    required List<({
      String name,
      String sku,
      String categoryId,
      num price,
      int stock,
      String? description,
      String? imageData,
    })> items,
    required String staffUid,
  }) async {
    if (items.isEmpty) return 0;
    return runChunkedBatches(
      _db,
      items,
      maxOpsPerBatch: 300,
      apply: (batch, item) {
        final docId = _db.collection('products').doc().id;
        final img = item.imageData?.trim();
        batch.set(_db.collection('products').doc(docId), {
          'name': item.name.trim(),
          'sku': item.sku.trim(),
          'category_id': item.categoryId.trim(),
          'price': item.price,
          'is_available': true,
          'description': item.description?.trim() ?? '',
          if (img != null && img.isNotEmpty) ...{
            'image_data': img,
            'images': [img],
          },
        });
        batch.set(_db.collection('inventory').doc(docId), {
          'stock_on_hand': item.stock,
          'stock_reserved': 0,
          'stock_available': item.stock,
          'updated_at': FieldValue.serverTimestamp(),
        });
        if (item.stock > 0) {
          appendStockMovement(
            _db,
            batch,
            productId: docId,
            type: 'purchase',
            quantity: item.stock,
            reason: 'Khởi tạo tồn kho ban đầu từ file Excel',
            actorId: staffUid,
          );
        }
        return 3;
      },
    );
  }

  /// Xoá vĩnh viễn sản phẩm khỏi hệ thống (Dành cho Quản trị viên & Nhà bán).
  /// - Chặn xoá nếu sản phẩm đang có hàng giữ chỗ trong đơn chưa hoàn tất (stock_reserved > 0).
  /// - Xoá subcollection specs, xoá inventory/{productId}, xoá products/{productId}.
  /// - Bắt buộc ghi dấu vết vào audit_logs (action: 'product.delete').
  Future<void> deleteProduct({
    required SellerStockItem item,
    required String adminUid,
    String? adminEmail,
  }) async {
    final invRef = _db.collection('inventory').doc(item.productId);
    final invSnap = await invRef.get();
    if (invSnap.exists) {
      final reserved = readInventoryNumbers(invSnap.data() ?? {}).reserved;
      if (reserved > 0) {
        throw StateError(
          'Không thể xoá sản phẩm "${item.productName}" vì đang có $reserved sản phẩm giữ chỗ trong các đơn hàng đang xử lý. Vui lòng dùng tính năng "Tạm ẩn" thay thế.',
        );
      }
    }

    final prodRef = _db.collection('products').doc(item.productId);
    final specsSnap = await prodRef.collection('specs').get();

    final batch = _db.batch();
    for (final specDoc in specsSnap.docs) {
      batch.delete(specDoc.reference);
    }
    if (invSnap.exists) {
      batch.delete(invRef);
    }
    batch.delete(prodRef);

    appendAuditLog(
      _db,
      batch,
      adminUid: adminUid,
      adminEmail: (adminEmail != null && adminEmail.isNotEmpty)
          ? adminEmail
          : null,
      action: 'product.delete',
      targetType: 'product',
      targetId: item.productId,
      reason: 'Quản trị viên xoá vĩnh viễn sản phẩm khỏi danh mục',
      details:
          'Đã xoá sản phẩm "${item.productName}" (SKU: ${item.sku.isNotEmpty ? item.sku : item.productId}, Giá: ${item.price}₫, Tồn kho lúc xoá: ${item.stockOnHand})',
    );

    await batch.commit();
  }

  /// Stream danh sách phiếu nhập xuất kho (stock_movements)
  Stream<List<StockMovement>> stockMovementsStream({int limit = 200}) {
    return _db
        .collection('stock_movements')
        .orderBy('created_at', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => StockMovement.fromFirestore(d.id, d.data()))
            .toList());
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 3. QUẢN LÝ DANH MỤC SẢN PHẨM (Categories)
  // ═══════════════════════════════════════════════════════════════════════════

  /// Thêm hoặc cập nhật danh mục sản phẩm (categories/{catId})
  Future<String> saveCategory({
    String? categoryId,
    required String name,
    required int sortOrder,
    String? icon,
  }) async {
    final trimmedName = name.trim();
    final safeName =
        trimmedName.length > 60 ? trimmedName.substring(0, 60) : trimmedName;
    final isNew = categoryId == null || categoryId.trim().isEmpty;
    final docRef = isNew
        ? _db.collection('categories').doc()
        : _db.collection('categories').doc(categoryId.trim());
    await docRef.set(
      {
        'name': safeName,
        'sort_order': sortOrder < 0 ? 0 : sortOrder,
        if (icon != null && icon.trim().isNotEmpty) 'icon': icon.trim(),
      },
      SetOptions(merge: true),
    );
    return docRef.id;
  }

  /// Xoá danh mục sản phẩm
  Future<void> deleteCategory(String categoryId) =>
      _db.collection('categories').doc(categoryId).delete();
}
