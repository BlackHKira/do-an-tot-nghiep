// lib/repositories/cart_repository.dart
// Cart theo user (Firestore `users/{uid}/carts/active`) hoặc local cho guest.
//
// Rules:
//   match /users/{uid}/carts/active        read: self/staff, write: self customer
//   match /items/{productId}                quantity int > 0, created_at == now()
//
// Luu y: Firestore chi la nguon that khi user dang nhap; guest chiuu tren
// StateProvider `localCartProvider` cua Notifier de khong mat du lieu khi thoat app.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CartEntry {
  const CartEntry({
    required this.productId,
    required this.quantity,
  });

  final String productId;
  final int quantity;
}

class CartRepository {
  CartRepository([this._firestore, this._auth]);

  final FirebaseFirestore? _firestore;
  final FirebaseAuth? _auth;

  String? get _uid => _auth?.currentUser?.uid;

  /// Doc goc cart cua user (guest = null, khong ghi Firestore).
  DocumentReference<Map<String, dynamic>>? get _cartDoc {
    final uid = _uid;
    if (uid == null || _firestore == null) return null;
    return _firestore.collection('users').doc(uid).collection('carts').doc('active');
  }

  /// Stream entries cho user hien tai. Guest -> Stream.value([]) (local cart duoc
  /// Notifier phat rieng qua `cartProvider`).
  Stream<List<CartEntry>> entriesStream() {
    final uid = _uid;
    if (uid == null || _firestore == null) return Stream.value(const []);
    return _firestore
        .collection('users')
        .doc(uid)
        .collection('carts')
        .doc('active')
        .collection('items')
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => CartEntry(
                  productId: d.id,
                  quantity: (d.data()['quantity'] as num?)?.toInt() ?? 0,
                ))
            .toList());
  }

  /// Ghi mot entry. Guest khong ghi — Notifier da giu local.
  Future<void> upsertEntry(String productId, int quantity) async {
    final uid = _uid;
    if (uid == null) return;
    if (quantity <= 0) {
      await _cartDoc?.collection('items').doc(productId).delete();
      return;
    }
    await _cartDoc?.collection('items').doc(productId).set({
      'quantity': quantity,
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  /// Xoa mot entry (bat ke guest).
  Future<void> removeEntry(String productId) async {
    final uid = _uid;
    if (uid == null) return;
    await _cartDoc?.collection('items').doc(productId).delete();
  }

  /// Xoa toan bo cart user (guest: khong co gi de xoa).
  Future<void> clear() async {
    final uid = _uid;
    if (uid == null) return;
    final items = await _cartDoc?.collection('items').get();
    if (items == null) return;
    final batch = _firestore!.batch();
    for (final doc in items.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }
}
