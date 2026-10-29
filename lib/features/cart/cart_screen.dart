// lib/features/cart/cart_screen.dart
// Gio hang: danh sach san pham, tang/giam so luong (cham tran kho), xoa,
// tam tien + nut "Thanh toan" sang /checkout.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../catalog/catalog_providers.dart';
import '../catalog/widgets/product_card.dart';
import '../shell/web_footer.dart';
import 'cart_controller.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lines = ref.watch(cartLinesProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: lines.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _CartError(detail: '$e'),
        data: (lines) => ListView(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
          children: [
            if (lines.isEmpty)
              const SizedBox(height: 420, child: _EmptyCart())
            else ...[
              const _SelectAllHeader(),
              if (lines.any((l) => !l.inStock)) ...[
                _OutOfStockBanner(
                  names: lines
                      .where((l) => !l.inStock)
                      .map((l) => l.product?.name ?? l.productId)
                      .toList(),
                  onRemoveAll: () => ref
                      .read(cartProvider.notifier)
                      .removeAllOutOfStock(lines),
                ),
                const SizedBox(height: 10),
              ],
              for (final line in lines) ...[
                _CartRow(
                  line: line,
                  selected: (ref.watch(cartSelectionProvider).value ??
                          const <String>{})
                      .contains(line.cartKey),
                ),
                const SizedBox(height: 12),
              ],
              _CartSummary(lines: lines),
            ],
            const SizedBox(height: 20),
            const WebFooter(),
          ],
        ),
      ),
    );
  }
}

class _CartError extends StatelessWidget {
  const _CartError({required this.detail});

  final String detail;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'Không tải được giỏ hàng: $detail',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Color(0xFFB91C1C)),
        ),
      ),
    );
  }
}

class _EmptyCart extends StatelessWidget {
  const _EmptyCart();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.shopping_cart_outlined, size: 56, color: Color(0xFF94A3B8)),
          const SizedBox(height: 12),
          const Text(
            'Giỏ hàng của bạn đang trống',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          const Text(
            'Thêm sản phẩm để bắt đầu mua sắm',
            style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 18),
          ElevatedButton(
            onPressed: () => context.go('/'),
            child: const Text('Mua sắm ngay'),
          ),
        ],
      ),
    );
  }
}

/// Provider gop cart voi thong tin san pham + ton kho (doc 1 doc/productId).
final cartLinesProvider = Provider<AsyncValue<List<CartLine>>>((ref) {
  final cart = ref.watch(cartProvider);
  if (cart.isEmpty) return AsyncValue.data(const <CartLine>[]);

  final lines = <CartLine>[];
  for (final entry in cart.entries) {
    final cartKey = entry.key;
    final productId = getBaseProductId(cartKey);
    final selectedOptions = getCartKeyOptions(cartKey);

    final product = ref.watch(productProvider(productId));
    final stock = ref.watch(productStockProvider(productId));
    if (product.isLoading || stock.isLoading) {
      return const AsyncValue.loading();
    }
    if (product.hasError || stock.hasError) {
      return AsyncValue.error(
        product.error ?? stock.error!,
        StackTrace.current,
      );
    }

    final p = product.value;
    double priceDiff = 0.0;
    String? customImage;
    if (p != null && selectedOptions.isNotEmpty) {
      for (final opt in p.options) {
        final val = selectedOptions[opt.name];
        if (val != null) {
          final choice = opt.choices.firstWhere(
            (c) => c.label == val,
            orElse: () => opt.choices.first,
          );
          priceDiff += choice.priceDiff;
          if (choice.imageData != null && choice.imageData!.isNotEmpty) {
            customImage = choice.imageData;
          }
        }
      }
    }

    lines.add(CartLine(
      cartKey: cartKey,
      productId: productId,
      quantity: entry.value,
      product: p,
      stockAvailable: stock.value?.stockAvailable ?? 0,
      selectedOptions: selectedOptions,
      priceDiff: priceDiff,
      customImageData: customImage,
    ));
  }
  return AsyncValue.data(lines);
});

/// Tam tien = tong lineTotal (chua phi van chuyen — tinh o /checkout).
final cartSubtotalProvider = Provider<num>((ref) {
  return ref.watch(cartLinesProvider).value?.fold<num>(
          0, (sum, line) => sum + line.lineTotal) ??
      0;
});

/// Cac dong duoc chon (chap nhan trang thai loading cua selection provider).
final selectedCartLinesProvider = Provider<List<CartLine>>((ref) {
  final lines = ref.watch(cartLinesProvider).value ?? const <CartLine>[];
  final selection = ref.watch(cartSelectionProvider).value ?? const <String>{};
  return lines
      .where((line) => selection.contains(line.cartKey) && line.inStock)
      .toList();
});

/// Tam tien CHI tinh phan da chon — so sanh voi subtotal cu (tat ca dong).
final cartSelectedSubtotalProvider = Provider<num>((ref) {
  return ref
      .watch(selectedCartLinesProvider)
      .fold<num>(0, (sum, line) => sum + line.lineTotal);
});

/// So san pham dang chon (de hien "Da chon x/y").
final cartSelectedCountProvider = Provider<int>((ref) {
  final lines = ref.watch(cartLinesProvider).value ?? const <CartLine>[];
  final selection = ref.watch(cartSelectionProvider).value ?? const <String>{};
  return lines
      .where((l) => selection.contains(l.cartKey) && l.inStock)
      .length;
});

class _CartRow extends ConsumerWidget {
  const _CartRow({required this.line, required this.selected});

  final CartLine line;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final product = line.product;
    final outOfStock = !line.inStock;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: outOfStock ? const Color(0xFFF8FAFC) : Colors.white,
        border: Border.all(color: const Color(0xFFE2E8F0)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Checkbox chon mua — het hhang khong cho tick.
          Checkbox(
            key: ValueKey('cart-checkbox-${line.cartKey}'),
            value: selected && !outOfStock,
            tristate: false,
            onChanged: outOfStock
                ? null
                : (_) =>
                    ref.read(cartSelectionProvider.notifier).toggle(line.cartKey),
          ),
          GestureDetector(
            onTap: outOfStock
                ? null
                : () =>
                    ref.read(cartSelectionProvider.notifier).toggle(line.cartKey),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 72,
                height: 72,
                child: product == null
                    ? const ColoredBox(color: Color(0xFFF1F5F9))
                    : ProductImage(
                        product: product,
                        customImageData: line.customImageData,
                      ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product?.name ?? 'Sản phẩm không còn tồn tại',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0F172A),
                  ),
                ),
                if (line.selectedOptions.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Text(
                      line.selectedOptionsSummary,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF475569),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  product == null
                      ? 'Vui lòng xóa sản phẩm này khỏi giỏ'
                      : formatPrice(line.unitPrice),
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF64748B),
                  ),
                ),
                if (!line.inStock && product != null) ...[
                  const SizedBox(height: 4),
                  const Text(
                    'Hết hàng',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFB91C1C),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    _Stepper(
                      quantity: line.effectiveQuantity,
                      enabledDecrease: line.quantity > 1,
                      enabledIncrease: line.inStock &&
                          line.quantity < line.stockAvailable,
                      onDecrease: () => ref
                          .read(cartProvider.notifier)
                          .setQuantity(line.cartKey, line.quantity - 1),
                      onIncrease: () => ref
                          .read(cartProvider.notifier)
                          .setQuantity(line.cartKey, line.quantity + 1),
                    ),
                    const Spacer(),
                    Text(
                      formatPrice(line.lineTotal),
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFB91C1C),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      key: ValueKey('cart-delete-${line.cartKey}'),
                      onPressed: () =>
                          ref.read(cartProvider.notifier).remove(line.cartKey),
                      icon: const Icon(Icons.delete_outline, size: 20),
                      color: const Color(0xFF94A3B8),
                      tooltip: 'Xoá',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.quantity,
    required this.enabledDecrease,
    required this.enabledIncrease,
    required this.onDecrease,
    required this.onIncrease,
  });

  final int quantity;
  final bool enabledDecrease;
  final bool enabledIncrease;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFE2E8F0)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepButton(
            icon: Icons.remove,
            enabled: enabledDecrease,
            onPressed: onDecrease,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              '$quantity',
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
          ),
          _StepButton(
            icon: Icons.add,
            enabled: enabledIncrease,
            onPressed: onIncrease,
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.enabled,
    required this.onPressed,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onPressed : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Icon(
          icon,
          size: 16,
          color: enabled ? const Color(0xFF1D4ED8) : const Color(0xFFCBD5E1),
        ),
      ),
    );
  }
}

class _CartSummary extends ConsumerWidget {
  const _CartSummary({required this.lines});

  final List<CartLine> lines;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Chi tinh phan da chon — khong tinh dong bo chon / het hang.
    final subtotal = ref.watch(cartSelectedSubtotalProvider);
    final selectedCount = ref.watch(cartSelectedCountProvider);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE2E8F0)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          if (lines.isNotEmpty) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                selectedCount == 0
                    ? 'Chưa chọn sản phẩm nào'
                    : 'Đã chọn $selectedCount/${lines.length} sản phẩm',
                style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
              ),
            ),
            const SizedBox(height: 6),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Tạm tính',
                style: TextStyle(fontSize: 14, color: Color(0xFF64748B)),
              ),
              Text(
                formatPrice(subtotal),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Phí vận chuyển được tính ở bước thanh toán',
              style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              // Het hhang khong the tick — chi can kiem tra da chon gi chua.
              onPressed: selectedCount > 0
                  ? () => context.push('/checkout')
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1D4ED8),
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
              child: const Text(
                'Thanh toán',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          if (lines.isNotEmpty) ...[
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => ref.read(cartProvider.notifier).clear(),
              child: const Text(
                'Xoá tất cả',
                style: TextStyle(fontSize: 13, color: Color(0xFFB91C1C)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Hang "Chon tat ca" voi checkbox 3 trang thai (day / mot phan / trong).
class _SelectAllHeader extends ConsumerWidget {
  const _SelectAllHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lines = ref.watch(cartLinesProvider).value ?? const <CartLine>[];
    final selection = ref.watch(cartSelectionProvider).value ?? const <String>{};
    // Chi nhung dong con hang moi duoc tick — het hang luon bo qua.
    final selectableIds = lines
        .where((l) => l.inStock && l.product != null)
        .map((l) => l.cartKey)
        .toList();
    final selectedSelectable =
        selectableIds.where(selection.contains).length;

    final bool? triState;
    if (selectableIds.isEmpty) {
      triState = false;
    } else if (selectedSelectable == selectableIds.length) {
      triState = true;
    } else if (selectedSelectable == 0) {
      triState = false;
    } else {
      triState = null; // indeterminate
    }

    return InkWell(
      onTap: selectableIds.isEmpty
          ? null
          : () => ref
              .read(cartSelectionProvider.notifier)
              .selectAll(triState == true ? const [] : selectableIds),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Checkbox(
              value: triState,
              tristate: true,
              onChanged: selectableIds.isEmpty
                  ? null
                  : (_) => ref
                      .read(cartSelectionProvider.notifier)
                      .selectAll(triState == true ? const [] : selectableIds),
            ),
            Text(
              'Chọn tất cả (${selectableIds.length})',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Banner hết hàng kiểu Shopee: báo tên sản phẩm + nút xoá gọn.
class _OutOfStockBanner extends StatelessWidget {
  const _OutOfStockBanner({
    required this.names,
    required this.onRemoveAll,
  });

  final List<String> names;
  final VoidCallback onRemoveAll;

  @override
  Widget build(BuildContext context) {
    final preview = names.take(2).join(', ');
    final extra = names.length > 2 ? '…' : '';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        border: Border.all(color: const Color(0xFFFECACA)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.error_outline, size: 18, color: Color(0xFFB91C1C)),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Sản phẩm đã hết hàng, không thể thanh toán',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFB91C1C),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '$preview$extra',
            style: const TextStyle(fontSize: 12.5, color: Color(0xFF7F1D1D)),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: onRemoveAll,
            icon: const Icon(Icons.delete_sweep_outlined, size: 16),
            label: const Text('Xoá hết sản phẩm hết hàng'),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFB91C1C),
              side: const BorderSide(color: Color(0xFFFECACA)),
              minimumSize: const Size(0, 34),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
        ],
      ),
    );
  }
}
