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
  bool get isLowStock => stockAvailable > 0 && stockAvailable <= 5;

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

  /// Duyệt đơn hàng: chuyển status từ pending -> confirmed
  /// Đồng thời thực hiện trừ tồn kho theo số lượng sản phẩm trong đơn và ghi nhật ký stock_movements.
  Future<void> confirmOrder({
    required Order order,
    required String staffUid,
  }) async {
    final orderRef = _db.collection('orders').doc(order.id);

    // Đọc danh sách items của đơn hàng
    final itemsSnap = await orderRef.collection('items').get();
    final items = itemsSnap.docs
        .map((d) => OrderItem.fromFirestore(d.id, d.data()))
        .toList();

    // Dùng WriteBatch để cập nhật đồng thời đơn hàng và tồn kho
    final batch = _db.batch();

    // 1. Cập nhật trạng thái đơn sang confirmed
    batch.update(orderRef, {
      'status': OrderStatus.confirmed.name,
    });

    // 2. Ghi nhật ký chuyển trạng thái vào subcollection history
    batch.set(orderRef.collection('history').doc(), {
      'from_status': OrderStatus.pending.name,
      'to_status': OrderStatus.confirmed.name,
      'actor_id': staffUid,
      'created_at': FieldValue.serverTimestamp(),
    });

    // 3. Giữ chỗ kho (reserve) và ghi stock_movements cho từng sản phẩm (gộp số lượng theo productId nếu đơn có nhiều biến thể cùng SP)
    final qtyByProduct = <String, int>{};
    for (final item in items) {
      qtyByProduct[item.productId] =
          (qtyByProduct[item.productId] ?? 0) + item.quantity;
    }

    for (final entry in qtyByProduct.entries) {
      final productId = entry.key;
      final totalQty = entry.value;
      final invRef = _db.collection('inventory').doc(productId);
      final invDoc = await invRef.get();
      if (invDoc.exists) {
        final data = invDoc.data() ?? {};
        final onHand = (data['stock_on_hand'] as num?)?.toInt() ?? 0;
        final reserved = (data['stock_reserved'] as num?)?.toInt() ?? 0;
        final available = (data['stock_available'] as num?)?.toInt() ?? 0;

        final maxByOnHand = (onHand - reserved) > 0 ? (onHand - reserved) : 0;
        final maxReservable = available < maxByOnHand ? available : maxByOnHand;
        final reservedQty = totalQty <= maxReservable ? totalQty : maxReservable;

        if (reservedQty > 0) {
          final newReserved = reserved + reservedQty;
          final newAvailable = available - reservedQty;

          batch.update(invRef, {
            'stock_on_hand': onHand,
            'stock_reserved': newReserved,
            'stock_available': newAvailable,
            'updated_at': FieldValue.serverTimestamp(),
          });

          // Ghi stock_movements (loại reserve)
          batch.set(_db.collection('stock_movements').doc(), {
            'product_id': productId,
            'type': 'reserve',
            'quantity': reservedQty,
            'reason': 'Giữ chỗ tồn kho cho đơn hàng ${order.shortCode}',
            'actor_id': staffUid,
            'created_at': FieldValue.serverTimestamp(),
          });
        }
      }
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
    });

    batch.set(orderRef.collection('history').doc(), {
      'from_status': order.status.name,
      'to_status': nextStatus.name,
      'actor_id': staffUid,
      'created_at': FieldValue.serverTimestamp(),
    });

    // Khi đơn hàng chuyển từ trạng thái đang xử lý (confirmed/packing/shipped) sang đã giao (delivered/completed):
    // Khấu trừ chính thức vào stock_on_hand và giải phóng stock_reserved (Δavailable = 0).
    final wasReservedStage = order.status == OrderStatus.confirmed ||
        order.status == OrderStatus.packing ||
        order.status == OrderStatus.shipped;
    final isDeliveredStage =
        nextStatus == OrderStatus.delivered || nextStatus == OrderStatus.completed;

    if (wasReservedStage && isDeliveredStage) {
      final itemsSnap = await orderRef.collection('items').get();
      final qtyByProduct = <String, int>{};
      for (final itemDoc in itemsSnap.docs) {
        final itemData = itemDoc.data();
        final rawPid = (itemData['product_id'] as String?) ?? itemDoc.id;
        final productId = rawPid.contains('::') ? rawPid.split('::').first : rawPid;
        final qty = (itemData['quantity'] as num?)?.toInt() ?? 0;
        if (qty > 0) {
          qtyByProduct[productId] = (qtyByProduct[productId] ?? 0) + qty;
        }
      }

      for (final entry in qtyByProduct.entries) {
        final productId = entry.key;
        final totalQty = entry.value;
        final invRef = _db.collection('inventory').doc(productId);
        final invDoc = await invRef.get();
        if (invDoc.exists && totalQty > 0) {
          final data = invDoc.data() ?? {};
          final onHand = (data['stock_on_hand'] as num?)?.toInt() ?? 0;
          final reserved = (data['stock_reserved'] as num?)?.toInt() ?? 0;
          final available = (data['stock_available'] as num?)?.toInt() ?? 0;

          final maxDeduct = reserved < onHand ? reserved : onHand;
          final deducted = totalQty <= maxDeduct ? totalQty : maxDeduct;

          if (deducted > 0) {
            batch.update(invRef, {
              'stock_on_hand': onHand - deducted,
              'stock_reserved': reserved - deducted,
              'stock_available': available,
              'updated_at': FieldValue.serverTimestamp(),
            });

            batch.set(_db.collection('stock_movements').doc(), {
              'product_id': productId,
              'type': 'sale_online',
              'quantity': -deducted,
              'reason': 'Xuất kho hoàn tất giao đơn ${order.shortCode}',
              'actor_id': staffUid,
              'created_at': FieldValue.serverTimestamp(),
            });
          }
        }
      }
    }

    // Nếu đơn giao thành công (delivered / completed) và là COD mà chưa thu tiền:
    // Tự động ghi nhận thanh toán tiền mặt theo quy tắc codHasProof() trong rules.
    if ((nextStatus == OrderStatus.delivered || nextStatus == OrderStatus.completed) &&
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
    final orderRef = _db.collection('orders').doc(order.id);
    final batch = _db.batch();

    // Cập nhật trạng thái payment_status trong order
    batch.update(orderRef, {
      'payment_status': PaymentStatus.paid.name,
    });

    // Tạo bản ghi trong collection payments/{orderId}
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

    batch.set(orderRef.collection('history').doc(), {
      'from_status': order.status.name,
      'to_status': OrderStatus.canceled.name,
      'actor_id': staffUid,
      'reason': reason,
      'created_at': FieldValue.serverTimestamp(),
    });

    // Nếu đơn đã confirmed (đã trừ kho), hoàn lại số lượng tồn kho (gộp theo productId)
    if (order.status != OrderStatus.pending) {
      final itemsSnap = await orderRef.collection('items').get();
      final qtyByProduct = <String, int>{};
      for (final doc in itemsSnap.docs) {
        final item = OrderItem.fromFirestore(doc.id, doc.data());
        qtyByProduct[item.productId] =
            (qtyByProduct[item.productId] ?? 0) + item.quantity;
      }

      for (final entry in qtyByProduct.entries) {
        final productId = entry.key;
        final totalQty = entry.value;
        final invRef = _db.collection('inventory').doc(productId);
        final invDoc = await invRef.get();
        if (invDoc.exists && totalQty > 0) {
          final data = invDoc.data() ?? {};
          final onHand = (data['stock_on_hand'] as num?)?.toInt() ?? 0;
          final available = (data['stock_available'] as num?)?.toInt() ?? 0;
          final reserved = (data['stock_reserved'] as num?)?.toInt() ?? 0;

          final isReservedStage = order.status == OrderStatus.confirmed ||
              order.status == OrderStatus.packing ||
              order.status == OrderStatus.shipped;

          if (isReservedStage && reserved > 0) {
            final released = totalQty <= reserved ? totalQty : reserved;
            batch.update(invRef, {
              'stock_on_hand': onHand,
              'stock_available': available + released,
              'stock_reserved': reserved - released,
              'updated_at': FieldValue.serverTimestamp(),
            });

            batch.set(_db.collection('stock_movements').doc(), {
              'product_id': productId,
              'type': 'release',
              'quantity': released,
              'reason': 'Giải phóng giữ chỗ do huỷ đơn ${order.shortCode}',
              'actor_id': staffUid,
              'created_at': FieldValue.serverTimestamp(),
            });
          } else {
            batch.update(invRef, {
              'stock_on_hand': onHand + totalQty,
              'stock_available': available + totalQty,
              'stock_reserved': reserved,
              'updated_at': FieldValue.serverTimestamp(),
            });

            batch.set(_db.collection('stock_movements').doc(), {
              'product_id': productId,
              'type': 'return',
              'quantity': totalQty,
              'reason': 'Hoàn kho do huỷ đơn ${order.shortCode}',
              'actor_id': staffUid,
              'created_at': FieldValue.serverTimestamp(),
            });
          }
        }
      }
    }

    await batch.commit();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 2. QUẢN LÝ SẢN PHẨM & TỒN KHO (Products & Inventory)
  // ═══════════════════════════════════════════════════════════════════════════

  /// Stream danh sách sản phẩm kèm dữ liệu tồn kho tổng hợp cho người bán.
  /// Kết hợp 2 luồng realtime độc lập (`products` và `inventory`) để:
  /// 1. Không phải gọi `.get()` tải lại 200+ doc `inventory` mỗi khi 1 sản phẩm đổi.
  /// 2. Tự động cập nhật tức thì trên UI ngay khi `inventory` biến động (duyệt đơn, nhập kho, huỷ đơn).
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
          final inv = latestInvMap[d.id] ?? const <String, dynamic>{};
          final rawImg = (data['image_data'] as String?) ??
              ((data['images'] is List && (data['images'] as List).isNotEmpty)
                  ? (data['images'] as List).first as String
                  : null);

          final optionsList = <ProductOption>[];
          if (data['options'] is List) {
            for (final item in data['options'] as List) {
              if (item is Map<String, dynamic>) {
                optionsList.add(ProductOption.fromMap(item));
              } else if (item is Map) {
                optionsList.add(ProductOption.fromMap(Map<String, dynamic>.from(item)));
              }
            }
          }

          final imagesList = <String>[];
          if (rawImg != null && rawImg.isNotEmpty) imagesList.add(rawImg);
          if (data['images'] is List) {
            for (final item in data['images'] as List) {
              if (item is String && item.isNotEmpty && !imagesList.contains(item)) {
                imagesList.add(item);
              }
            }
          }

          return SellerStockItem(
            productId: d.id,
            productName: data['name'] as String? ?? '',
            sku: data['sku'] as String? ?? '',
            categoryId: data['category_id'] as String? ?? '',
            price: (data['price'] as num?) ?? 0,
            isAvailable: data['is_available'] as bool? ?? true,
            imageData: rawImg,
            images: imagesList,
            options: optionsList,
            description: data['description'] as String?,
            stockOnHand: (inv['stock_on_hand'] as num?)?.toInt() ?? 0,
            stockReserved: (inv['stock_reserved'] as num?)?.toInt() ?? 0,
            stockAvailable: (inv['stock_available'] as num?)?.toInt() ?? 0,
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
          latestInvMap = {
            for (final d in snap.docs) d.id: d.data(),
          };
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
    required String? productId, // null nếu tạo mới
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
    if (options != null) {
      prodData['options'] = options.map((o) => o.toMap()).toList();
    }

    batch.set(prodRef, prodData, SetOptions(merge: true));

    // Lưu các specs vào subcollection specs/{specKey}
    for (final entry in specs.entries) {
      final key = entry.key.trim();
      final val = entry.value.trim();
      if (key.isNotEmpty) {
        final specRef = prodRef.collection('specs').doc(key);
        if (val.isNotEmpty) {
          batch.set(specRef, {'value': val});
        } else if (!isNew) {
          batch.delete(specRef);
        }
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

    // Nếu là sản phẩm mới: khởi tạo tài liệu inventory riêng biệt
    if (isNew) {
      final invRef = _db.collection('inventory').doc(id);
      batch.set(invRef, {
        'stock_on_hand': initialStock,
        'stock_reserved': 0,
        'stock_available': initialStock,
        'updated_at': FieldValue.serverTimestamp(),
      });

      if (initialStock > 0) {
        batch.set(_db.collection('stock_movements').doc(), {
          'product_id': id,
          'type': 'purchase',
          'quantity': initialStock,
          'reason': 'Khởi tạo tồn kho ban đầu',
          'actor_id': staffUid,
          'created_at': FieldValue.serverTimestamp(),
        });
      }
    }

    await batch.commit();
    return id;
  }

  /// Điều chỉnh số lượng nhập kho / xuất kho
  Future<void> adjustStock({
    required String productId,
    required int deltaQuantity, // > 0 là nhập kho, < 0 là xuất kiểm kê
    required String reason,
    required String staffUid,
  }) async {
    final invRef = _db.collection('inventory').doc(productId);
    final invDoc = await invRef.get();
    if (!invDoc.exists) {
      final initial = deltaQuantity > 0 ? deltaQuantity : 0;
      final batch = _db.batch();
      batch.set(invRef, {
        'stock_on_hand': initial,
        'stock_reserved': 0,
        'stock_available': initial,
        'updated_at': FieldValue.serverTimestamp(),
      });
      batch.set(_db.collection('stock_movements').doc(), {
        'product_id': productId,
        'type': 'purchase',
        'quantity': initial,
        'reason': reason.trim().isNotEmpty ? reason.trim() : 'Khởi tạo tồn kho ban đầu',
        'actor_id': staffUid,
        'created_at': FieldValue.serverTimestamp(),
      });
      await batch.commit();
      return;
    }

    final data = invDoc.data() ?? {};
    final onHand = (data['stock_on_hand'] as num?)?.toInt() ?? 0;
    final reserved = (data['stock_reserved'] as num?)?.toInt() ?? 0;
    final available = (data['stock_available'] as num?)?.toInt() ?? 0;

    final newOnHand = onHand + deltaQuantity;
    final newAvailable = available + deltaQuantity;

    if (newOnHand < 0 || newAvailable < 0) {
      throw StateError('Số lượng tồn kho không thể âm');
    }

    final batch = _db.batch();
    batch.update(invRef, {
      'stock_on_hand': newOnHand,
      'stock_reserved': reserved,
      'stock_available': newAvailable,
      'updated_at': FieldValue.serverTimestamp(),
    });

    batch.set(_db.collection('stock_movements').doc(), {
      'product_id': productId,
      'type': deltaQuantity > 0 ? 'purchase' : 'adjustment',
      'quantity': deltaQuantity,
      'reason': reason.trim(),
      'actor_id': staffUid,
      'created_at': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  /// Nhập / điều chỉnh tồn kho hàng loạt cho nhiều mặt hàng cùng lúc (dùng cho Bù hàng nhanh 1-click & Nhập từ CSV).
  /// Trả về số lượng mặt hàng đã được cập nhật thành công.
  Future<int> batchAdjustStock({
    required List<({String productId, int deltaQuantity, String? customReason})> items,
    required String defaultReason,
    required String staffUid,
  }) async {
    final validItems = items.where((i) => i.deltaQuantity != 0).toList();
    if (validItems.isEmpty) return 0;

    final invSnap = await _db.collection('inventory').get();
    final invMap = {
      for (final d in invSnap.docs) d.id: d.data(),
    };

    var batch = _db.batch();
    var opCount = 0;
    var updatedCount = 0;

    for (final entry in validItems) {
      final invRef = _db.collection('inventory').doc(entry.productId);
      final existing = invMap[entry.productId];
      final delta = entry.deltaQuantity;
      final reasonText = (entry.customReason != null && entry.customReason!.trim().isNotEmpty)
          ? entry.customReason!.trim()
          : defaultReason.trim();

      if (existing == null) {
        if (delta <= 0) continue;
        batch.set(invRef, {
          'stock_on_hand': delta,
          'stock_reserved': 0,
          'stock_available': delta,
          'updated_at': FieldValue.serverTimestamp(),
        });
      } else {
        final onHand = (existing['stock_on_hand'] as num?)?.toInt() ?? 0;
        final reserved = (existing['stock_reserved'] as num?)?.toInt() ?? 0;
        final available = (existing['stock_available'] as num?)?.toInt() ?? 0;
        final newOnHand = onHand + delta;
        final newAvailable = available + delta;
        if (newOnHand < 0 || newAvailable < 0) continue;

        batch.update(invRef, {
          'stock_on_hand': newOnHand,
          'stock_reserved': reserved,
          'stock_available': newAvailable,
          'updated_at': FieldValue.serverTimestamp(),
        });
      }

      batch.set(_db.collection('stock_movements').doc(), {
        'product_id': entry.productId,
        'type': delta > 0 ? 'purchase' : 'adjustment',
        'quantity': delta,
        'reason': reasonText,
        'actor_id': staffUid,
        'created_at': FieldValue.serverTimestamp(),
      });

      updatedCount++;
      opCount += 2;
      // Giới hạn tối đa 500 thao tác của Firestore WriteBatch
      if (opCount >= 400) {
        await batch.commit();
        batch = _db.batch();
        opCount = 0;
      }
    }

    if (opCount > 0) {
      await batch.commit();
    }
    return updatedCount;
  }

  /// Bật / Tắt trạng thái bán của sản phẩm (is_available) trực tiếp
  Future<void> toggleProductAvailability({
    required String productId,
    required bool isAvailable,
  }) async {
    await _db.collection('products').doc(productId).update({
      'is_available': isAvailable,
    });
  }

  /// Bật / Tắt trạng thái bán hàng loạt cho nhiều sản phẩm cùng lúc
  Future<int> batchToggleAvailability({
    required List<String> productIds,
    required bool isAvailable,
  }) async {
    if (productIds.isEmpty) return 0;
    var batch = _db.batch();
    var count = 0;
    var totalUpdated = 0;
    for (final id in productIds) {
      batch.update(_db.collection('products').doc(id), {
        'is_available': isAvailable,
      });
      count++;
      totalUpdated++;
      if (count >= 400) {
        await batch.commit();
        batch = _db.batch();
        count = 0;
      }
    }
    if (count > 0) {
      await batch.commit();
    }
    return totalUpdated;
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
    var batch = _db.batch();
    var count = 0;
    var totalImported = 0;

    for (final item in items) {
      final docId = _db.collection('products').doc().id;
      final prodRef = _db.collection('products').doc(docId);
      final invRef = _db.collection('inventory').doc(docId);
      final movRef = _db.collection('stock_movements').doc();

      final prodData = <String, dynamic>{
        'name': item.name.trim(),
        'sku': item.sku.trim(),
        'category_id': item.categoryId.trim(),
        'price': item.price,
        'is_available': true,
        'description': item.description?.trim() ?? '',
      };
      if (item.imageData != null && item.imageData!.trim().isNotEmpty) {
        prodData['image_data'] = item.imageData!.trim();
        prodData['images'] = [item.imageData!.trim()];
      }

      batch.set(prodRef, prodData);
      batch.set(invRef, {
        'stock_on_hand': item.stock,
        'stock_reserved': 0,
        'stock_available': item.stock,
        'updated_at': FieldValue.serverTimestamp(),
      });
      if (item.stock > 0) {
        batch.set(movRef, {
          'product_id': docId,
          'type': 'purchase',
          'quantity': item.stock,
          'reason': 'Khởi tạo tồn kho ban đầu từ file Excel',
          'actor_id': staffUid,
          'created_at': FieldValue.serverTimestamp(),
        });
      }

      count += 3;
      totalImported++;

      if (count >= 300) {
        await batch.commit();
        batch = _db.batch();
        count = 0;
      }
    }

    if (count > 0) {
      await batch.commit();
    }
    return totalImported;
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
      final reserved = (invSnap.data()?['stock_reserved'] as num?)?.toInt() ?? 0;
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

    batch.set(_db.collection('audit_logs').doc(), {
      'user_id': adminUid,
      if (adminEmail != null && adminEmail.isNotEmpty) 'actor_email': adminEmail,
      'action': 'product.delete',
      'target_type': 'product',
      'target_id': item.productId,
      'reason': 'Quản trị viên xoá vĩnh viễn sản phẩm khỏi danh mục',
      'details':
          'Đã xoá sản phẩm "${item.productName}" (SKU: ${item.sku.isNotEmpty ? item.sku : item.productId}, Giá: ${item.price}₫, Tồn kho lúc xoá: ${item.stockOnHand})',
      'created_at': FieldValue.serverTimestamp(),
    });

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
    final data = <String, dynamic>{
      'name': safeName,
      'sort_order': sortOrder < 0 ? 0 : sortOrder,
    };
    if (icon != null && icon.trim().isNotEmpty) {
      data['icon'] = icon.trim();
    }
    await docRef.set(data, SetOptions(merge: true));
    return docRef.id;
  }

  /// Xoá danh mục sản phẩm
  Future<void> deleteCategory(String categoryId) async {
    await _db.collection('categories').doc(categoryId).delete();
  }
}
