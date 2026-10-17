// lib/features/cart/cart_controller.dart
// Gio hang phia client — Riverpod Notifier (Riverpod 3 API).
// Map productId -> so luong. Ghi Firestore (`users/{uid}/carts/active`) lam dau vao
// transaction createOrder; hien tai chi nam trong bo nho nen khach chua dang nhap
// van dung duoc, giong ban prototype dung localStorage.

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/firebase_providers.dart';
import '../../models/product.dart';
import '../../repositories/cart_repository.dart';

/// Repository luu tru cart theo user. Guest (chua dang nhap) la no-op — Notifier
/// da giu san ban local trong `cartProvider`.
final cartRepositoryProvider = Provider<CartRepository>((ref) {
  return CartRepository(
    ref.watch(firestoreProvider),
    ref.watch(firebaseAuthProvider),
  );
});

/// Lang nghe authState: dang nhap -> nap cart tu Firestore; dang xuat -> xoa local.
/// `keepAlive` de listener song tron doi voi app.
final cartHydratorProvider = Provider<void>((ref) {
  ref.listen<AsyncValue<User?>>(authStateProvider, (previous, next) {
    final notifier = ref.read(cartProvider.notifier);
    final uid = next.value?.uid;
    if (uid == null) {
      notifier.clear();
      return;
    }
    ref.read(cartRepositoryProvider).entriesStream().first.then((entries) {
      if (entries.isNotEmpty) notifier.replaceAll(entries);
    }).catchError((_) {
      // Rules chan / mang loi: giu nguyen cart local, khong lam sao app.
    });
  });
  return;
});

class CartNotifier extends Notifier<Map<String, int>> {
  @override
  Map<String, int> build() => <String, int>{};

  /// Dong bo Firestore fire-and-forget; loi (guest/test/chua init) bo qua —
  /// gio van dung binh thuong boi vi Notifier giu local.
  void _sync(Future<void> Function() action) {
    try {
      action().catchError((_) {});
    } catch (_) {
      // Provider loi (vd Firebase chua init trong test) — bo qua.
    }
  }

  /// Them 1 don vi — moi lan thao tac nhu the.
  /// Theo yeu cau: them san pham moi -> tick TAT CA gio hang.
  void add(String productId) {
    final next = (state[productId] ?? 0) + 1;
    state = {...state, productId: next};
    _sync(() => ref.read(cartRepositoryProvider).upsertEntry(productId, next));
    // Tick tat ca san pham trong gio (gom dong vua them).
    ref.read(cartSelectionProvider.notifier).selectAll(state.keys.toList());
  }

  void setQuantity(String productId, int quantity) {
    if (quantity <= 0) {
      remove(productId);
      return;
    }
    state = {...state, productId: quantity};
    _sync(() => ref.read(cartRepositoryProvider).upsertEntry(productId, quantity));
  }

  void remove(String productId) {
    state = Map<String, int>.from(state)..remove(productId);
    _sync(() => ref.read(cartRepositoryProvider).removeEntry(productId));
    // Gon selection: bo dong vua xoa khoi tap chon.
    ref.read(cartSelectionProvider.notifier).prune([productId]);
  }

  /// Xoa nhieu dong mot luc (banner het hhang, xoa tat ca).
  void removeAllOutOfStock(List<CartLine> lines) {
    final targets =
        lines.where((l) => !l.inStock).map((l) => l.productId).toList();
    if (targets.isEmpty) return;
    final next = Map<String, int>.from(state)
      ..removeWhere((id, _) => targets.contains(id));
    state = next;
    for (final id in targets) {
      _sync(() => ref.read(cartRepositoryProvider).removeEntry(id));
    }
    ref.read(cartSelectionProvider.notifier).prune(targets);
  }

  void clear() {
    state = <String, int>{};
    _sync(() => ref.read(cartRepositoryProvider).clear());
    ref.read(cartSelectionProvider.notifier).clearSelection();
  }

  /// So luong trong gio <= tien cho badge tren header.
  int get itemCount => state.values.fold(0, (sum, q) => sum + q);

  /// Nap tu Firestore khi vua dang nhap (cart khach luu theo user).
  /// San pham ve tu Firestore cung duoc tick het.
  Future<void> replaceAll(List<CartEntry> entries) async {
    state = {
      for (final e in entries)
        if (e.quantity > 0) e.productId: e.quantity,
    };
    await ref.read(cartSelectionProvider.notifier).selectAll(state.keys.toList());
  }
}

final cartProvider =
    NotifierProvider<CartNotifier, Map<String, int>>(CartNotifier.new);

/// So luong trong gio <= tien cho badge tren header.
final cartCountProvider = Provider<int>((ref) {
  return ref.watch(cartProvider.notifier).itemCount;
});

/// Chon hang mua trong gio — luu de qua F5/reload (SharedPreferences ->
/// localStorage tren web). Them san pham moi -> tick het gio; bo chon 1 dong
/// -> dong do khong duoc tinh vao thanh toan.
const _selectionPrefsKey = 'cart_selection';

class CartSelectionNotifier extends AsyncNotifier<Set<String>> {
  @override
  Future<Set<String>> build() async {
    final prefs = await ref.watch(sharedPrefsProvider.future);
    return prefs.getStringList(_selectionPrefsKey)?.toSet() ?? <String>{};
  }

  Future<void> toggle(String productId) async {
    final current = state.value ?? <String>{};
    final next = Set<String>.from(current);
    if (next.contains(productId)) {
      next.remove(productId);
    } else {
      next.add(productId);
    }
    state = AsyncData(next);
    await _persist(next);
  }

  Future<void> selectAll(List<String> ids) async {
    final next = ids.toSet();
    state = AsyncData(next);
    await _persist(next);
  }

  /// Bo nhung id khong con trong gio khoi tap chon.
  Future<void> prune(List<String> removedIds) async {
    final current = state.value ?? <String>{};
    final next = current.where((id) => !removedIds.contains(id)).toSet();
    state = AsyncData(next);
    await _persist(next);
  }

  Future<void> clearSelection() async {
    state = AsyncData(<String>{});
    final prefs = await ref.read(sharedPrefsProvider.future);
    await prefs.remove(_selectionPrefsKey);
  }

  Future<void> _persist(Set<String> ids) async {
    final prefs = await ref.read(sharedPrefsProvider.future);
    if (ids.isEmpty) {
      await prefs.remove(_selectionPrefsKey);
    } else {
      await prefs.setStringList(_selectionPrefsKey, ids.toList());
    }
  }
}

/// Provider giu instance SharedPreferences cho cac notifier ghi vao.
/// Test override bang `overrideWithValue` / `setMockInitialValues`.
final sharedPrefsProvider = FutureProvider<SharedPreferences>((ref) {
  return SharedPreferences.getInstance();
});

final cartSelectionProvider =
    AsyncNotifierProvider<CartSelectionNotifier, Set<String>>(
        CartSelectionNotifier.new);

/// Mot dong gio hang da phan giai ten/gia/tong — dung chung cho UI va
/// provider tinh tien. Nam o day de selection provider thay duoc khi gio doi.
class CartLine {
  const CartLine({
    required this.productId,
    required this.quantity,
    required this.product,
    required this.stockAvailable,
  });

  final String productId;
  final int quantity;
  final Product? product;
  final int stockAvailable;

  bool get inStock => stockAvailable > 0;

  /// So luong thuc te bi cham boi ton kho.
  int get effectiveQuantity =>
      inStock && quantity > stockAvailable ? stockAvailable : quantity;

  num get lineTotal => (product?.price ?? 0) * effectiveQuantity;
}

/// So luong dang chon tren man chi tiet san pham — tach khoi gio de khach tang
/// giam chua ghi thang vao gio; gio chi nhan gia tri khi bam "Them gio".
class QuantityNotifier extends Notifier<int> {
  QuantityNotifier(this.productId);

  /// Chong gio Riverpod family truyen xuong thanh int.
  final String productId;

  @override
  int build() => 1;

  /// Gia tri duoi 1 bang 1 — khach khong chon so luong khong cho nhan 0.
  void set(int value) => state = value < 1 ? 1 : value;
}

final quantityProvider =
    NotifierProvider.family<QuantityNotifier, int, String>(
  QuantityNotifier.new,
);
