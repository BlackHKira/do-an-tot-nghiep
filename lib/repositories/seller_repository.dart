// lib/repositories/seller_repository.dart
// Repository quản lý các nghiệp vụ Người bán (Seller):
// - Đơn hàng (duyệt đơn, chuyển trạng thái, trừ kho, xác nhận thanh toán VietQR)
// - Sản phẩm (thêm, sửa, nén ảnh base64, cập nhật thông số specs)
// - Tồn kho (nhập kho, điều chỉnh kho, ghi stock_movements)

import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart' hide Order;

import '../models/order.dart';
import '../models/product.dart';
import '../models/product_spec.dart';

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

  bool get isOutOfStock => stockAvailable <= 0;
  bool get isLowStock => stockAvailable > 0 && stockAvailable <= 5;
}

class SellerRepository {
  SellerRepository(this._db);

  final FirebaseFirestore _db;

  // ═══════════════════════════════════════════════════════════════════════════
  // 1. QUẢN LÝ ĐƠN HÀNG (Order Processing)
  // ═══════════════════════════════════════════════════════════════════════════

  /// Stream toàn bộ danh sách đơn hàng cho Người bán / Admin (isStaff).
  Stream<List<Order>> allOrdersStream() {
    return _db
        .collection('orders')
        .orderBy('created_at', descending: true)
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

    // 3. Trừ kho và ghi stock_movements cho từng sản phẩm
    for (final item in items) {
      final invRef = _db.collection('inventory').doc(item.productId);
      final invDoc = await invRef.get();
      if (invDoc.exists) {
        final data = invDoc.data() ?? {};
        final onHand = (data['stock_on_hand'] as num?)?.toInt() ?? 0;
        final reserved = (data['stock_reserved'] as num?)?.toInt() ?? 0;
        final available = (data['stock_available'] as num?)?.toInt() ?? 0;

        final newOnHand = onHand >= item.quantity ? onHand - item.quantity : 0;
        final newAvailable = available >= item.quantity ? available - item.quantity : 0;

        batch.update(invRef, {
          'stock_on_hand': newOnHand,
          'stock_reserved': reserved,
          'stock_available': newAvailable,
          'updated_at': FieldValue.serverTimestamp(),
        });

        // Ghi stock_movements (loại sale_online)
        batch.set(_db.collection('stock_movements').doc(), {
          'product_id': item.productId,
          'type': 'sale_online',
          'quantity': -item.quantity,
          'reason': 'Xuất kho cho đơn hàng ${order.shortCode}',
          'actor_id': staffUid,
          'created_at': FieldValue.serverTimestamp(),
        });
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

    // Nếu đơn đã confirmed (đã trừ kho), hoàn lại số lượng tồn kho
    if (order.status != OrderStatus.pending) {
      final itemsSnap = await orderRef.collection('items').get();
      for (final doc in itemsSnap.docs) {
        final item = OrderItem.fromFirestore(doc.id, doc.data());
        final invRef = _db.collection('inventory').doc(item.productId);
        final invDoc = await invRef.get();
        if (invDoc.exists) {
          final data = invDoc.data() ?? {};
          final onHand = (data['stock_on_hand'] as num?)?.toInt() ?? 0;
          final available = (data['stock_available'] as num?)?.toInt() ?? 0;
          final reserved = (data['stock_reserved'] as num?)?.toInt() ?? 0;

          batch.update(invRef, {
            'stock_on_hand': onHand + item.quantity,
            'stock_available': available + item.quantity,
            'stock_reserved': reserved,
            'updated_at': FieldValue.serverTimestamp(),
          });

          batch.set(_db.collection('stock_movements').doc(), {
            'product_id': item.productId,
            'type': 'return',
            'quantity': item.quantity,
            'reason': 'Hoàn kho do huỷ đơn ${order.shortCode}',
            'actor_id': staffUid,
            'created_at': FieldValue.serverTimestamp(),
          });
        }
      }
    }

    await batch.commit();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 2. QUẢN LÝ SẢN PHẨM & TỒN KHO (Products & Inventory)
  // ═══════════════════════════════════════════════════════════════════════════

  /// Stream danh sách sản phẩm kèm dữ liệu tồn kho tổng hợp cho người bán
  Stream<List<SellerStockItem>> sellerProductsStream() {
    return _db.collection('products').snapshots().asyncMap((prodSnap) async {
      final invSnap = await _db.collection('inventory').get();
      final invMap = {
        for (final d in invSnap.docs) d.id: d.data(),
      };

      return prodSnap.docs.map((d) {
        final data = d.data();
        final inv = invMap[d.id] ?? {};
        return SellerStockItem(
          productId: d.id,
          productName: data['name'] as String? ?? '',
          sku: data['sku'] as String? ?? '',
          categoryId: data['category_id'] as String? ?? '',
          price: (data['price'] as num?) ?? 0,
          isAvailable: data['is_available'] as bool? ?? true,
          imageData: data['image_data'] as String?,
          stockOnHand: (inv['stock_on_hand'] as num?)?.toInt() ?? 0,
          stockReserved: (inv['stock_reserved'] as num?)?.toInt() ?? 0,
          stockAvailable: (inv['stock_available'] as num?)?.toInt() ?? 0,
        );
      }).toList()
        ..sort((a, b) => a.productName.compareTo(b.productName));
    });
  }

  /// Thêm hoặc sửa sản phẩm và thông số kỹ thuật (Specs)
  Future<void> saveProduct({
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
    if (imageData != null && imageData.isNotEmpty) {
      prodData['image_data'] = imageData;
    }

    batch.set(prodRef, prodData, SetOptions(merge: true));

    // Lưu các specs vào subcollection specs/{specKey}
    for (final entry in specs.entries) {
      if (entry.key.trim().isNotEmpty && entry.value.trim().isNotEmpty) {
        final specRef = prodRef.collection('specs').doc(entry.key.trim());
        batch.set(specRef, {'value': entry.value.trim()});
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
    if (!invDoc.exists) return;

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
}
