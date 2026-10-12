// lib/features/cart/cart_controller.dart
// Giỏ hàng phía client — Riverpod Notifier (Riverpod 3 API).
// Map productId -> số lượng. Ghi Firestore (`users/{uid}/carts/active`) làm ở
// GĐ3 cùng transaction createOrder; hiện giỏ chỉ nằm trong bộ nhớ nên khách
// chưa đăng nhập vẫn dùng được, giống bản prototype dùng localStorage.

import 'package:flutter_riverpod/flutter_riverpod.dart';

class CartNotifier extends Notifier<Map<String, int>> {
  @override
  Map<String, int> build() => <String, int>{};

  /// Thêm 1 đơn vị — bấm nhiều lần thì tăng dần.
  void add(String productId) {
    state = {...state, productId: (state[productId] ?? 0) + 1};
  }

  void setQuantity(String productId, int quantity) {
    if (quantity <= 0) {
      remove(productId);
      return;
    }
    state = {...state, productId: quantity};
  }

  void remove(String productId) {
    state = Map<String, int>.from(state)..remove(productId);
  }

  void clear() => state = <String, int>{};

  /// Tổng số lượng — dùng cho badge trên nút giỏ hàng ở header.
  int get itemCount => state.values.fold(0, (sum, q) => sum + q);
}

final cartProvider =
    NotifierProvider<CartNotifier, Map<String, int>>(CartNotifier.new);

/// Số lượng trong giỏ — tiện cho header badge.
final cartCountProvider = Provider<int>((ref) {
  return ref.watch(cartProvider.notifier).itemCount;
});

/// Số lượng đang chọn ở màn chi tiết sản phẩm — tách khỏi giỏ để khách tăng
/// giảm chưa ghi thẳng vào giỏ; giỏ chỉ nhận giá trị khi bấm "Thêm giỏ".
class QuantityNotifier extends Notifier<int> {
  QuantityNotifier(this.productId);

  /// Chỉ giữ để Riverpod family truyền khoá xuống; bản thân state là int.
  final String productId;

  @override
  int build() => 1;

  /// Giá trị dưới 1 bị kéo về 1 — bộ chọn số lượng không cho nhập 0.
  void set(int value) => state = value < 1 ? 1 : value;
}

final quantityProvider =
    NotifierProvider.family<QuantityNotifier, int, String>(
  QuantityNotifier.new,
);
