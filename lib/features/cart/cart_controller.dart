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
    final isNew = !state.containsKey(productId);
    state = {...state, productId: quantity};
    _sync(() => ref.read(cartRepositoryProvider).upsertEntry(productId, quantity));
    if (isNew) {
      ref.read(cartSelectionProvider.notifier).toggleGroup([productId], select: true);
    }
  }

  void remove(String productId) {
    state = Map<String, int>.from(state)..remove(productId);
    _sync(() => ref.read(cartRepositoryProvider).removeEntry(productId));
    // Gon selection: bo dong vua xoa khoi tap chon.
    ref.read(cartSelectionProvider.notifier).prune([productId]);
  }

  /// Xoá nhiều dòng được chọn (ví dụ: Xoá các mục đã chọn trong giỏ)
  void removeMultiple(List<String> targets) {
    if (targets.isEmpty) return;
    final next = Map<String, int>.from(state)
      ..removeWhere((id, _) => targets.contains(id));
    state = next;
    for (final id in targets) {
      _sync(() => ref.read(cartRepositoryProvider).removeEntry(id));
    }
    ref.read(cartSelectionProvider.notifier).prune(targets);
  }

  /// Xoa nhieu dong mot luc (banner het hhang, xoa tat ca).
  void removeAllOutOfStock(List<CartLine> lines) {
    final targets =
        lines.where((l) => !l.inStock).map((l) => l.cartKey).toList();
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
  final cart = ref.watch(cartProvider);
  return cart.values.fold(0, (sum, q) => sum + q);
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

  /// Chọn hoặc bỏ chọn đồng thời một nhóm cartKey (ví dụ: tất cả biến thể thuộc cùng 1 sản phẩm cha).
  Future<void> toggleGroup(List<String> keys, {required bool select}) async {
    final current = state.value ?? <String>{};
    final next = Set<String>.from(current);
    if (select) {
      next.addAll(keys);
    } else {
      next.removeAll(keys);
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

/// Build cart key cho san pham voi cac bien the/tuy chon duoc chon.
String buildCartKey(String productId, [Map<String, String>? options]) {
  if (options == null || options.isEmpty) return productId;
  final sortedKeys = options.keys.toList()..sort();
  final parts = sortedKeys
      .where((k) => options[k] != null && options[k]!.trim().isNotEmpty)
      .map((k) => '${Uri.encodeComponent(k)}=${Uri.encodeComponent(options[k]!.trim())}')
      .join('&');
  return parts.isEmpty ? productId : '$productId::$parts';
}

/// Trich xuat productId goc tu cartKey.
String getBaseProductId(String cartKey) {
  final idx = cartKey.indexOf('::');
  return idx == -1 ? cartKey : cartKey.substring(0, idx);
}

/// Trich xuat danh sach options tu cartKey.
Map<String, String> getCartKeyOptions(String cartKey) {
  final idx = cartKey.indexOf('::');
  if (idx == -1) return const <String, String>{};
  final raw = cartKey.substring(idx + 2);
  final map = <String, String>{};
  for (final part in raw.split('&')) {
    final eq = part.indexOf('=');
    if (eq != -1) {
      try {
        final k = Uri.decodeComponent(part.substring(0, eq));
        final v = Uri.decodeComponent(part.substring(eq + 1));
        map[k] = v;
      } catch (_) {}
    }
  }
  return map;
}

/// Mot dong gio hang da phan giai ten/gia/tong — dung chung cho UI va
/// provider tinh tien. Nam o day de selection provider thay duoc khi gio doi.
class CartLine {
  const CartLine({
    String? cartKey,
    required this.productId,
    required this.quantity,
    required this.product,
    required this.stockAvailable,
    this.selectedOptions = const <String, String>{},
    this.priceDiff = 0,
    this.customImageData,
  }) : cartKey = cartKey ?? productId;

  final String cartKey;
  final String productId;
  final int quantity;
  final Product? product;
  final int stockAvailable;
  final Map<String, String> selectedOptions;
  final double priceDiff;
  final String? customImageData;

  bool get inStock => stockAvailable > 0;

  /// So luong thuc te bi cham boi ton kho.
  int get effectiveQuantity =>
      inStock && quantity > stockAvailable ? stockAvailable : quantity;

  double get unitPrice => (product?.price ?? 0) + priceDiff;

  num get lineTotal => unitPrice * effectiveQuantity;

  String get selectedOptionsSummary => selectedOptions.values.join(' • ');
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

/// Mô hình Mã giảm giá / Voucher DHHShop để khách hàng chọn trực tiếp bằng ô chọn.
class ShopVoucher {
  const ShopVoucher({
    required this.code,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.discountAmount,
    required this.minOrderAmount,
  });

  final String code;
  final String title;
  final String subtitle;
  final String badge;
  final num discountAmount;
  final num minOrderAmount;

  bool isEligible(num subtotal) => subtotal > 0 && subtotal >= minOrderAmount;

  num remainingToUnlock(num subtotal) =>
      subtotal >= minOrderAmount ? 0 : (minOrderAmount - subtotal);

  num calculateDiscount(num subtotal) {
    if (!isEligible(subtotal)) return 0;
    return discountAmount > subtotal ? subtotal : discountAmount;
  }
}

const List<ShopVoucher> kAvailableShopVouchers = [
  ShopVoucher(
    code: 'DHHFLASH2026',
    title: 'Giảm 100.000₫',
    subtitle: 'Áp dụng cho mọi đơn hàng linh kiện & thiết bị',
    badge: 'Flash Sale',
    discountAmount: 100000,
    minOrderAmount: 0,
  ),
  ShopVoucher(
    code: 'DHHTECH250K',
    title: 'Giảm 250.000₫',
    subtitle: 'Đơn hàng tối thiểu từ 10.000.000₫',
    badge: 'Đơn từ 10Tr',
    discountAmount: 250000,
    minOrderAmount: 10000000,
  ),
  ShopVoucher(
    code: 'DHHPRO500K',
    title: 'Giảm 500.000₫',
    subtitle: 'Đơn hàng tối thiểu từ 25.000.000₫',
    badge: 'Đơn từ 25Tr',
    discountAmount: 500000,
    minOrderAmount: 25000000,
  ),
  ShopVoucher(
    code: 'DHHVIP1TR',
    title: 'Giảm 1.000.000₫',
    subtitle: 'Đơn hàng tối thiểu từ 50.000.000₫',
    badge: 'Siêu ưu đãi',
    discountAmount: 1000000,
    minOrderAmount: 50000000,
  ),
];

ShopVoucher? findShopVoucherByCode(String? code) {
  if (code == null || code.isEmpty) return null;
  for (final v in kAvailableShopVouchers) {
    if (v.code == code) return v;
  }
  return null;
}

class SelectedVoucherNotifier extends Notifier<String?> {
  @override
  String? build() => 'DHHFLASH2026';

  void select(String? code) => state = code;

  void toggle(String code) {
    state = (state == code) ? null : code;
  }
}

final selectedVoucherCodeProvider =
    NotifierProvider<SelectedVoucherNotifier, String?>(
  SelectedVoucherNotifier.new,
);

/// Sản phẩm đặt qua nút "Mua ngay" (tách biệt hoàn toàn với Giỏ hàng để không
/// cộng dồn hoặc làm ảnh hưởng các món đã thêm trong Giỏ hàng).
class BuyNowItemNotifier extends Notifier<CartLine?> {
  @override
  CartLine? build() => null;

  void setItem(CartLine item) => state = item;

  void clear() => state = null;
}

final buyNowItemProvider = NotifierProvider<BuyNowItemNotifier, CartLine?>(
  BuyNowItemNotifier.new,
);

