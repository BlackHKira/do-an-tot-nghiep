// lib/features/cart/cart_screen.dart
// Giỏ hàng (Cart Screen) — Danh sách sản phẩm, tăng/giảm số lượng, chọn sản phẩm,
// mã giảm giá voucher, và Cột Tóm tắt đơn hàng / Thanh toán hiển thị bên phải (2 cột trên Web).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../catalog/catalog_providers.dart';
import '../catalog/widgets/product_card.dart';
import '../shell/web_footer.dart';
import 'cart_controller.dart';

class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({super.key});

  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends ConsumerState<CartScreen> {
  final TextEditingController _voucherController =
      TextEditingController(text: 'DHHFLASH2026');
  bool _isVoucherApplied = true;
  final num _voucherDiscountAmount = 100000; // Giảm 100.000₫ khi áp dụng mã

  @override
  void dispose() {
    _voucherController.dispose();
    super.dispose();
  }

  void _applyVoucher() {
    final code = _voucherController.text.trim();
    if (code.isEmpty) {
      setState(() => _isVoucherApplied = false);
      return;
    }
    setState(() => _isVoucherApplied = true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Đã áp dụng mã giảm giá "$code" (-${formatPrice(_voucherDiscountAmount)}) thành công!'),
        backgroundColor: const Color(0xFF16A34A),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _removeVoucher() {
    setState(() {
      _isVoucherApplied = false;
      _voucherController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final linesAsync = ref.watch(cartLinesProvider);
    final isWide = MediaQuery.sizeOf(context).width >= 960;

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: linesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _CartError(detail: '$e'),
        data: (lines) {
          if (lines.isEmpty) {
            return ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              children: const [
                SizedBox(height: 480, child: _EmptyCart()),
                SizedBox(height: 24),
                WebFooter(),
              ],
            );
          }

          final selectedSubtotal = ref.watch(cartSelectedSubtotalProvider);
          final selectedCount = ref.watch(cartSelectedCountProvider);

          final discount = _isVoucherApplied && selectedCount > 0
              ? (_voucherDiscountAmount > selectedSubtotal ? selectedSubtotal : _voucherDiscountAmount)
              : 0;

          // Phí giao hàng ước tính (Mặc định 30.000₫ nếu có chọn mua, đơn trên 5tr miễn phí ship)
          final estimatedShipping = selectedCount == 0
              ? 0
              : (selectedSubtotal >= 5000000 ? 0 : 30000);

          final finalTotal = (selectedSubtotal - discount + estimatedShipping) < 0
              ? 0
              : (selectedSubtotal - discount + estimatedShipping);

          return ListView(
            padding: EdgeInsets.zero,
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1240),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. Breadcrumb dẫn hướng
                        _buildBreadcrumb(lines.length),
                        const SizedBox(height: 16),

                        // 2. Nội dung chính: 2 Cột trên màn hình rộng / 1 Cột trên màn hình nhỏ
                        if (isWide)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Cột TRÁI (Danh sách sản phẩm + Voucher)
                              Expanded(
                                flex: 7,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildSelectAllHeader(lines),
                                    const SizedBox(height: 12),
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
                                      const SizedBox(height: 12),
                                    ],
                                    ...lines.map((line) {
                                      final isSelected = (ref.watch(cartSelectionProvider).value ?? const <String>{})
                                          .contains(line.cartKey);
                                      return Padding(
                                        padding: const EdgeInsets.only(bottom: 12),
                                        child: _CartItemCard(line: line, selected: isSelected),
                                      );
                                    }),
                                    const SizedBox(height: 4),
                                    _buildVoucherCard(),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 20),

                              // Cột PHẢI (Tóm tắt đơn hàng & Nút Thanh toán cố định bên phải)
                              Expanded(
                                flex: 4,
                                child: _buildSummarySidebar(
                                  selectedCount: selectedCount,
                                  subtotal: selectedSubtotal,
                                  discount: discount,
                                  shipping: estimatedShipping,
                                  total: finalTotal,
                                ),
                              ),
                            ],
                          )
                        else
                          // Giao diện điện thoại / màn hình hẹp
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildSelectAllHeader(lines),
                              const SizedBox(height: 12),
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
                                const SizedBox(height: 12),
                              ],
                              ...lines.map((line) {
                                final isSelected = (ref.watch(cartSelectionProvider).value ?? const <String>{})
                                    .contains(line.cartKey);
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: _CartItemCard(line: line, selected: isSelected),
                                );
                              }),
                              const SizedBox(height: 4),
                              _buildVoucherCard(),
                              const SizedBox(height: 16),
                              _buildSummarySidebar(
                                selectedCount: selectedCount,
                                subtotal: selectedSubtotal,
                                discount: discount,
                                shipping: estimatedShipping,
                                total: finalTotal,
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const WebFooter(),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBreadcrumb(int totalCount) {
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        InkWell(
          onTap: () => context.go('/'),
          child: const Text(
            'Trang chủ',
            style: TextStyle(fontSize: 13.5, color: Color(0xFF2563EB), fontWeight: FontWeight.w500),
          ),
        ),
        const Text(' / ', style: TextStyle(fontSize: 13.5, color: Color(0xFF94A3B8))),
        Text(
          'Giỏ hàng của tôi ($totalCount sản phẩm)',
          style: const TextStyle(fontSize: 13.5, color: Color(0xFF0F172A), fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildSelectAllHeader(List<CartLine> lines) {
    final selection = ref.watch(cartSelectionProvider).value ?? const <String>{};
    final selectableIds = lines
        .where((l) => l.inStock && l.product != null)
        .map((l) => l.cartKey)
        .toList();
    final selectedCount = selectableIds.where(selection.contains).length;

    final bool? triState;
    if (selectableIds.isEmpty) {
      triState = false;
    } else if (selectedCount == selectableIds.length) {
      triState = true;
    } else if (selectedCount == 0) {
      triState = false;
    } else {
      triState = null;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: selectableIds.isEmpty
                ? null
                : () => ref
                    .read(cartSelectionProvider.notifier)
                    .selectAll(triState == true ? const [] : selectableIds),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Checkbox(
                  value: triState,
                  tristate: true,
                  activeColor: const Color(0xFF1D4ED8),
                  onChanged: selectableIds.isEmpty
                      ? null
                      : (_) => ref
                          .read(cartSelectionProvider.notifier)
                          .selectAll(triState == true ? const [] : selectableIds),
                ),
                Text(
                  'Chọn tất cả (${lines.length} sản phẩm)',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: selectedCount == 0
                ? null
                : () {
                    final selectedTargets = selection.toList();
                    ref.read(cartProvider.notifier).removeMultiple(selectedTargets);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Đã xoá ${selectedTargets.length} mục đã chọn khỏi giỏ hàng'),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
            child: const Text(
              'Xóa các mục đã chọn',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFFDC2626),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVoucherCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 480;

          final labelWidget = Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Text('🎟️', style: TextStyle(fontSize: 18)),
              SizedBox(width: 8),
              Text(
                'Mã giảm giá DHHShop:',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
              ),
            ],
          );

          final inputWidget = Expanded(
            child: TextField(
              controller: _voucherController,
              decoration: InputDecoration(
                hintText: 'Nhập mã giảm giá...',
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                ),
              ),
            ),
          );

          final buttonWidget = ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: _isVoucherApplied ? const Color(0xFF1D4ED8) : const Color(0xFF0F172A),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: _isVoucherApplied ? _removeVoucher : _applyVoucher,
            icon: Icon(_isVoucherApplied ? Icons.check : Icons.local_offer_outlined, size: 16),
            label: Text(
              _isVoucherApplied ? 'Đã áp dụng ✔' : 'Áp dụng',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
          );

          if (isCompact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                labelWidget,
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: TextField(
                      controller: _voucherController,
                      decoration: InputDecoration(
                        hintText: 'Nhập mã...',
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    )),
                    const SizedBox(width: 8),
                    buttonWidget,
                  ],
                ),
              ],
            );
          }

          return Row(
            children: [
              labelWidget,
              const SizedBox(width: 12),
              inputWidget,
              const SizedBox(width: 10),
              buttonWidget,
            ],
          );
        },
      ),
    );
  }

  Widget _buildSummarySidebar({
    required int selectedCount,
    required num subtotal,
    required num discount,
    required num shipping,
    required num total,
  }) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tóm tắt đơn hàng',
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 16),

          // Tạm tính
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Tạm tính ($selectedCount sản phẩm đã chọn)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
                ),
              ),
              const SizedBox(width: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  formatPrice(subtotal),
                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Giảm giá voucher
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Giảm giá voucher',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
                ),
              ),
              const SizedBox(width: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  discount > 0 ? '- ${formatPrice(discount)}' : '0₫',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: discount > 0 ? const Color(0xFF16A34A) : const Color(0xFF64748B),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Phí giao hàng
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Ước tính phí giao hàng',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
                ),
              ),
              const SizedBox(width: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  selectedCount == 0
                      ? '0₫'
                      : (shipping == 0 ? 'Miễn phí' : formatPrice(shipping)),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: shipping == 0 && selectedCount > 0 ? const Color(0xFF16A34A) : const Color(0xFF0F172A),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: Color(0xFFE2E8F0)),
          const SizedBox(height: 16),

          // Tổng thanh toán
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: Text(
                  'Tổng thanh toán',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        formatPrice(total),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1D4ED8),
                        ),
                      ),
                    ),
                    if (discount > 0)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '(Tiết kiệm ${formatPrice(discount)} so với giá gốc)',
                          style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Nút TIẾN HÀNH ĐẶT HÀNG
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              key: const ValueKey('cart-checkout-button'),
              onPressed: selectedCount > 0
                  ? () => context.push('/checkout')
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1D4ED8),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                elevation: 2,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Text(
                    'TIẾN HÀNH ĐẶT HÀNG',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, letterSpacing: 0.3),
                  ),
                  SizedBox(width: 8),
                  Icon(Icons.arrow_forward_rounded, size: 18),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Cam kết / Tiêu chuẩn mua sắm
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.check_circle_outline, size: 16, color: Color(0xFF16A34A)),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Được kiểm tra hàng trước khi nhận',
                      style: TextStyle(fontSize: 12.5, color: Color(0xFF15803D), fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.check_circle_outline, size: 16, color: Color(0xFF16A34A)),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Hỗ trợ thanh toán VietQR hoặc COD tại nhà',
                      style: TextStyle(fontSize: 12.5, color: Color(0xFF15803D), fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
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
          const Icon(Icons.shopping_cart_outlined, size: 64, color: Color(0xFF94A3B8)),
          const SizedBox(height: 14),
          const Text(
            'Giỏ hàng của bạn đang trống',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
          ),
          const SizedBox(height: 6),
          const Text(
            'Chưa có sản phẩm nào được thêm vào giỏ hàng.',
            style: TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1D4ED8),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => context.go('/'),
            icon: const Icon(Icons.storefront_outlined, size: 18),
            label: const Text('Mua sắm ngay'),
          ),
        ],
      ),
    );
  }
}

/// Provider gộp cart với thông tin sản phẩm + tồn kho.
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

final selectedCartLinesProvider = Provider<List<CartLine>>((ref) {
  final lines = ref.watch(cartLinesProvider).value ?? const <CartLine>[];
  final selection = ref.watch(cartSelectionProvider).value ?? const <String>{};
  return lines
      .where((line) => selection.contains(line.cartKey) && line.inStock)
      .toList();
});

final cartSelectedSubtotalProvider = Provider<num>((ref) {
  return ref
      .watch(selectedCartLinesProvider)
      .fold<num>(0, (sum, line) => sum + line.lineTotal);
});

/// Tạm tính toàn bộ giỏ hàng (chưa trừ voucher / phí ship).
final cartSubtotalProvider = Provider<num>((ref) {
  return ref.watch(cartLinesProvider).value?.fold<num>(
          0, (sum, line) => sum + line.lineTotal) ??
      0;
});

final cartSelectedCountProvider = Provider<int>((ref) {
  final lines = ref.watch(cartLinesProvider).value ?? const <CartLine>[];
  final selection = ref.watch(cartSelectionProvider).value ?? const <String>{};
  return lines
      .where((l) => selection.contains(l.cartKey) && l.inStock)
      .length;
});

class _CartItemCard extends ConsumerWidget {
  const _CartItemCard({required this.line, required this.selected});

  final CartLine line;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final product = line.product;
    final outOfStock = !line.inStock;

    // Giả định giá niêm yết cũ để hiển thị gạch ngang tham khảo nếu có
    final originalPrice = (line.unitPrice * 1.15).round();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: outOfStock ? const Color(0xFFF8FAFC) : Colors.white,
        border: Border.all(color: const Color(0xFFE2E8F0)),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.015),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Checkbox chọn mua
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Checkbox(
              key: ValueKey('cart-checkbox-${line.cartKey}'),
              value: selected && !outOfStock,
              tristate: false,
              activeColor: const Color(0xFF1D4ED8),
              onChanged: outOfStock
                  ? null
                  : (_) => ref.read(cartSelectionProvider.notifier).toggle(line.cartKey),
            ),
          ),

          // Ảnh sản phẩm thumbnail
          GestureDetector(
            onTap: outOfStock
                ? null
                : () => ref.read(cartSelectionProvider.notifier).toggle(line.cartKey),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: product == null
                    ? const ColoredBox(color: Color(0xFFF1F5F9))
                    : ProductImage(
                        product: product,
                        customImageData: line.customImageData,
                        cacheWidth: 160,
                      ),
              ),
            ),
          ),
          const SizedBox(width: 14),

          // Thông tin sản phẩm & Biến thể & Giá
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product?.name ?? 'Sản phẩm không còn tồn tại',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 4),
                if (line.selectedOptions.isNotEmpty)
                  Text(
                    'Phân loại: ${line.selectedOptionsSummary}',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  )
                else
                  const Text(
                    'Phân loại: Tiêu chuẩn • Bảo hành chính hãng',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                const SizedBox(height: 8),

                // Dòng giá
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      product == null ? '---' : formatPrice(line.unitPrice),
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1D4ED8),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      formatPrice(originalPrice),
                      style: const TextStyle(
                        fontSize: 12,
                        decoration: TextDecoration.lineThrough,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                  ],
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
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Bộ tăng giảm số lượng & Nút Xoá
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _Stepper(
                  quantity: line.effectiveQuantity,
                  enabledDecrease: line.quantity > 1,
                  enabledIncrease: line.inStock && line.quantity < line.stockAvailable,
                  onDecrease: () => ref
                      .read(cartProvider.notifier)
                      .setQuantity(line.cartKey, line.quantity - 1),
                  onIncrease: () => ref
                      .read(cartProvider.notifier)
                      .setQuantity(line.cartKey, line.quantity + 1),
                ),
                const SizedBox(width: 12),
                IconButton(
                  key: ValueKey('cart-delete-${line.cartKey}'),
                  onPressed: () => ref.read(cartProvider.notifier).remove(line.cartKey),
                  icon: const Icon(Icons.delete_outline, size: 21),
                  color: const Color(0xFF94A3B8),
                  tooltip: 'Xoá khỏi giỏ',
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
        color: const Color(0xFFF8FAFC),
        border: Border.all(color: const Color(0xFFCBD5E1)),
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
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: Text(
              '$quantity',
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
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
      borderRadius: BorderRadius.circular(6),
      onTap: enabled ? onPressed : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Icon(
          icon,
          size: 15,
          color: enabled ? const Color(0xFF0F172A) : const Color(0xFFCBD5E1),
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
