// lib/features/cart/cart_screen.dart
// Giỏ hàng (Cart Screen) — Gom nhóm sản phẩm cha - biến thể con, tăng/giảm/nhập
// trực tiếp số lượng có kiểm soát tồn kho, chọn sản phẩm 2 chiều, mã giảm giá
// voucher, cột Tóm tắt đơn hàng bên phải (Desktop) và Thanh thanh toán cố định
// dưới đáy (Mobile Sticky Bottom Bar).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/customer_tier.dart';
import '../../core/format.dart';
import '../../models/product.dart';
import '../catalog/catalog_providers.dart';
import '../catalog/widgets/product_card.dart';
import '../shell/web_footer.dart';
import 'cart_controller.dart';

/// Mô hình nhóm sản phẩm cha (gom các biến thể/SKU có cùng `productId`).
class CartProductGroup {
  const CartProductGroup({
    required this.productId,
    required this.product,
    required this.lines,
  });

  final String productId;
  final Product? product;
  final List<CartLine> lines;

  List<String> get selectableKeys =>
      lines.where((l) => l.inStock).map((l) => l.cartKey).toList();

  num get groupSubtotal =>
      lines.fold<num>(0, (sum, line) => sum + line.lineTotal);

  int get totalEffectiveQuantity =>
      lines.fold<int>(0, (sum, line) => sum + line.effectiveQuantity);
}

/// Gom danh sách CartLine theo `productId` nhưng giữ nguyên thứ tự xuất hiện.
List<CartProductGroup> groupCartLinesByProduct(List<CartLine> lines) {
  final map = <String, List<CartLine>>{};
  for (final line in lines) {
    map.putIfAbsent(line.productId, () => <CartLine>[]).add(line);
  }
  return map.entries
      .map(
        (e) => CartProductGroup(
          productId: e.key,
          product: e.value.first.product,
          lines: e.value,
        ),
      )
      .toList();
}

class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({super.key});

  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends ConsumerState<CartScreen> {
  void _selectVoucher(ShopVoucher voucher, num selectedSubtotal) {
    final currentCode = ref.read(selectedVoucherCodeProvider);
    if (currentCode == voucher.code) {
      ref.read(selectedVoucherCodeProvider.notifier).select(null);
      return;
    }
    if (!voucher.isEligible(selectedSubtotal)) {
      final needed = voucher.remainingToUnlock(selectedSubtotal);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            selectedSubtotal <= 0
                ? 'Vui lòng chọn ít nhất 1 sản phẩm trong giỏ hàng để dùng mã ${voucher.code}.'
                : 'Đơn hàng cần mua thêm ${formatPrice(needed)} để áp dụng mã ${voucher.code} (Tối thiểu ${formatPrice(voucher.minOrderAmount)}).',
          ),
          backgroundColor: const Color(0xFFD97706),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }
    ref.read(selectedVoucherCodeProvider.notifier).select(voucher.code);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Đã chọn mã "${voucher.code}" — ${voucher.title} thành công!',
        ),
        backgroundColor: const Color(0xFF16A34A),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _removeVoucher() {
    ref.read(selectedVoucherCodeProvider.notifier).select(null);
  }

  Future<void> _confirmRemoveSelected(List<String> keysToRemove) async {
    if (keysToRemove.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text(
          'Xoá sản phẩm đã chọn?',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Bạn có chắc muốn xoá ${keysToRemove.length} sản phẩm đã chọn khỏi giỏ hàng không?',
          style: const TextStyle(fontSize: 13.5, color: Color(0xFF475569)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Giữ lại'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Xoá đã chọn'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      ref.read(cartProvider.notifier).removeMultiple(keysToRemove);
      await ref.read(cartSelectionProvider.notifier).prune(keysToRemove);
    }
  }

  @override
  Widget build(BuildContext context) {
    final linesAsync = ref.watch(cartLinesProvider);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isWide = screenWidth >= 960;
    final isMobile = screenWidth < 600;

    final loadedLines = linesAsync.value ?? const <CartLine>[];
    final selectedSubtotal = ref.watch(cartSelectedSubtotalProvider);
    final selectedCount = ref.watch(cartSelectedCountProvider);
    final loyalty = ref.watch(currentCustomerLoyaltyProvider);
    final tier = loyalty.currentTier;

    final selectedVoucherCode = ref.watch(selectedVoucherCodeProvider);
    final activeVoucher = findShopVoucherByCode(selectedVoucherCode);
    final voucherDiscount = selectedCount > 0 && activeVoucher != null
        ? activeVoucher.calculateDiscount(selectedSubtotal)
        : 0;
    final tierDiscount =
        selectedCount > 0 ? tier.calculateTierDiscount(selectedSubtotal) : 0;
    final discount = (voucherDiscount + tierDiscount) > selectedSubtotal
        ? selectedSubtotal
        : (voucherDiscount + tierDiscount);

    // Phí giao hàng ước tính (xét quyền lợi Freeship theo Hạng thành viên)
    final estimatedShipping = selectedCount == 0
        ? 0
        : (tier.isFreeShipping(selectedSubtotal) ? 0 : 30000);

    final finalTotal = (selectedSubtotal - discount + estimatedShipping) < 0
        ? 0
        : (selectedSubtotal - discount + estimatedShipping);

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      bottomNavigationBar: (!isWide && loadedLines.isNotEmpty)
          ? _MobileCartBottomBar(
              lines: loadedLines,
              selectedCount: selectedCount,
              finalTotal: finalTotal,
              discount: discount,
            )
          : null,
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

          return ListView(
            padding: EdgeInsets.zero,
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1240),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      isMobile ? 12 : 16,
                      isMobile ? 12 : 20,
                      isMobile ? 12 : 16,
                      32,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // ── Breadcrumb & Tiêu đề ──────────────────────────────
                        _buildBreadcrumb(lines.length, isMobile: isMobile),
                        SizedBox(height: isMobile ? 12 : 18),

                        if (isWide)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 68,
                                child: _buildCartItemsColumn(lines),
                              ),
                              const SizedBox(width: 24),
                              SizedBox(
                                width: 380,
                                child: _buildSummarySidebar(
                                  totalItemsInCart: lines.length,
                                  selectedCount: selectedCount,
                                  selectedSubtotal: selectedSubtotal,
                                  voucherDiscount: voucherDiscount,
                                  tier: tier,
                                  tierDiscount: tierDiscount,
                                  discount: discount,
                                  estimatedShipping: estimatedShipping,
                                  finalTotal: finalTotal,
                                  includeCheckoutButton: true,
                                ),
                              ),
                            ],
                          )
                        else
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildCartItemsColumn(lines),
                              const SizedBox(height: 16),
                              _buildSummarySidebar(
                                totalItemsInCart: lines.length,
                                selectedCount: selectedCount,
                                selectedSubtotal: selectedSubtotal,
                                voucherDiscount: voucherDiscount,
                                tier: tier,
                                tierDiscount: tierDiscount,
                                discount: discount,
                                estimatedShipping: estimatedShipping,
                                finalTotal: finalTotal,
                                includeCheckoutButton: false,
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const WebFooter(),
            ],
          );
        },
      ),
    );
  }

  // ===========================================================================
  // CỘT TRÁI: DANH SÁCH SẢN PHẨM (GOM NHÓM CHA - CON) & MÃ GIẢM GIÁ
  // ===========================================================================
  Widget _buildCartItemsColumn(List<CartLine> lines) {
    final selection =
        ref.watch(cartSelectionProvider).value ?? const <String>{};
    final outOfStockLines = lines.where((l) => !l.inStock).toList();
    final groups = groupCartLinesByProduct(lines);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Thanh chọn tất cả + Xoá mục đã chọn (ẩn nút xoá khi chưa chọn)
        _buildSelectAllHeader(lines),
        const SizedBox(height: 12),

        // 2. Cảnh báo hết hàng (nếu có)
        if (outOfStockLines.isNotEmpty) ...[
          _OutOfStockBanner(
            names: outOfStockLines
                .map((l) => l.product?.name ?? l.productId)
                .toList(),
            onRemoveAll: () =>
                ref.read(cartProvider.notifier).removeAllOutOfStock(lines),
          ),
          const SizedBox(height: 12),
        ],

        // 3. Danh sách sản phẩm (Gom nhóm Sản phẩm cha -> Biến thể con nếu >= 2 SKU)
        for (int i = 0; i < groups.length; i++) ...[
          if (groups[i].lines.length >= 2)
            _CartProductGroupCard(
              group: groups[i],
              selection: selection,
            )
          else
            _CartItemCard(
              line: groups[i].lines.single,
              selected: selection.contains(groups[i].lines.single.cartKey),
            ),
          if (i < groups.length - 1) const SizedBox(height: 12),
        ],

        const SizedBox(height: 16),

        // 4. Khung chọn Mã giảm giá / Voucher
        _buildVoucherCard(ref.watch(cartSelectedSubtotalProvider)),
      ],
    );
  }

  Widget _buildBreadcrumb(int totalCount, {required bool isMobile}) {
    final totalUnits = ref.watch(cartCountProvider);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      runSpacing: 4,
      children: [
        InkWell(
          onTap: () => context.go('/'),
          child: const Text(
            'Trang chủ',
            style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
          ),
        ),
        const Text(
          '›',
          style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
        ),
        Text(
          'Giỏ hàng của bạn ($totalCount phân loại • $totalUnits sản phẩm)',
          style: TextStyle(
            fontSize: isMobile ? 13 : 13.5,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF0F172A),
          ),
        ),
      ],
    );
  }

  Widget _buildSelectAllHeader(List<CartLine> lines) {
    final selection =
        ref.watch(cartSelectionProvider).value ?? const <String>{};
    final selectableIds =
        lines.where((l) => l.inStock).map((l) => l.cartKey).toList();
    final selectedInStockIds =
        selectableIds.where(selection.contains).toList();
    final allSelected = selectableIds.isNotEmpty &&
        selectedInStockIds.length == selectableIds.length;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE2E8F0)),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Checkbox(
            key: const ValueKey('cart-select-all-checkbox'),
            value: allSelected,
            tristate: false,
            activeColor: const Color(0xFF1D4ED8),
            onChanged: selectableIds.isEmpty
                ? null
                : (v) {
                    if (v == true) {
                      ref
                          .read(cartSelectionProvider.notifier)
                          .selectAll(selectableIds);
                    } else {
                      ref.read(cartSelectionProvider.notifier).clearSelection();
                    }
                  },
          ),
          const SizedBox(width: 4),
          Expanded(
            child: GestureDetector(
              onTap: selectableIds.isEmpty
                  ? null
                  : () {
                      if (!allSelected) {
                        ref
                            .read(cartSelectionProvider.notifier)
                            .selectAll(selectableIds);
                      } else {
                        ref
                            .read(cartSelectionProvider.notifier)
                            .clearSelection();
                      }
                    },
              child: Text(
                'Chọn tất cả (${lines.length} sản phẩm)',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
            ),
          ),
          if (selection.isNotEmpty)
            TextButton.icon(
              key: const ValueKey('cart-bulk-delete-button'),
              onPressed: () => _confirmRemoveSelected(selection.toList()),
              icon: const Icon(Icons.delete_outline, size: 17),
              label: Text(
                'Xóa đã chọn (${selection.length})',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFDC2626),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildVoucherCard(num selectedSubtotal) {
    final selectedCode = ref.watch(selectedVoucherCodeProvider);
    final activeVoucher = findShopVoucherByCode(selectedCode);
    final appliedDiscount =
        activeVoucher != null ? activeVoucher.calculateDiscount(selectedSubtotal) : 0;

    return Container(
      key: const ValueKey('cart-voucher-card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE2E8F0)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.confirmation_number_outlined,
                size: 18,
                color: Color(0xFF1D4ED8),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Chọn Mã giảm giá / Voucher DHHShop',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
              if (selectedCode != null)
                InkWell(
                  key: const ValueKey('cart-voucher-clear-btn'),
                  onTap: _removeVoucher,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    child: Text(
                      'Bỏ chọn mã',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFFDC2626),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Chạm vào ô voucher bên dưới để áp dụng trực tiếp cho đơn hàng:',
            style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final twoCols = constraints.maxWidth >= 560;
              const spacing = 10.0;
              final itemWidth = twoCols
                  ? (constraints.maxWidth - spacing) / 2
                  : constraints.maxWidth;

              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (final voucher in kAvailableShopVouchers)
                    SizedBox(
                      width: itemWidth,
                      child: _buildSelectableVoucherTile(
                        voucher: voucher,
                        selectedSubtotal: selectedSubtotal,
                        isSelected: selectedCode == voucher.code,
                      ),
                    ),
                ],
              );
            },
          ),
          if (activeVoucher != null && appliedDiscount > 0) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFBBF7D0)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 16,
                    color: Color(0xFF16A34A),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Đã áp dụng mã "${activeVoucher.code}" — Giảm ${formatPrice(appliedDiscount)} cho đơn hàng',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF15803D),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else if (activeVoucher != null && selectedSubtotal > 0) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: Color(0xFFD97706),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Mã "${activeVoucher.code}" cần đơn tối thiểu ${formatPrice(activeVoucher.minOrderAmount)} (mua thêm ${formatPrice(activeVoucher.remainingToUnlock(selectedSubtotal))}).',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFFB45309),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSelectableVoucherTile({
    required ShopVoucher voucher,
    required num selectedSubtotal,
    required bool isSelected,
  }) {
    final eligible = voucher.isEligible(selectedSubtotal);
    final active = isSelected && eligible;
    final remaining = voucher.remainingToUnlock(selectedSubtotal);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: ValueKey('cart-voucher-option-${voucher.code}'),
        borderRadius: BorderRadius.circular(10),
        onTap: () => _selectVoucher(voucher, selectedSubtotal),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: active
                ? const Color(0xFFEFF6FF)
                : (eligible ? Colors.white : const Color(0xFFF8FAFC)),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: active
                  ? const Color(0xFF1D4ED8)
                  : (eligible
                      ? const Color(0xFFCBD5E1)
                      : const Color(0xFFE2E8F0)),
              width: active ? 1.6 : 1.0,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Radio / Check icon
              Icon(
                active
                    ? Icons.check_circle_rounded
                    : (eligible
                        ? Icons.radio_button_unchecked_rounded
                        : Icons.lock_outline_rounded),
                size: 20,
                color: active
                    ? const Color(0xFF1D4ED8)
                    : (eligible
                        ? const Color(0xFF64748B)
                        : const Color(0xFF94A3B8)),
              ),
              const SizedBox(width: 10),
              // Nội dung mã voucher
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: active
                                ? const Color(0xFF1D4ED8)
                                : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            voucher.code,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: active
                                  ? Colors.white
                                  : const Color(0xFF334155),
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                        Text(
                          voucher.title,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: eligible
                                ? const Color(0xFF0F172A)
                                : const Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      eligible
                          ? voucher.subtitle
                          : (selectedSubtotal <= 0
                              ? '${voucher.subtitle} • Chọn SP để dùng'
                              : 'Mua thêm ${formatPrice(remaining)} để mở khoá'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: eligible
                            ? const Color(0xFF475569)
                            : const Color(0xFF94A3B8),
                        fontWeight:
                            eligible ? FontWeight.w500 : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Nhãn trạng thái bên phải
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: active
                      ? const Color(0xFFDCFCE7)
                      : (eligible
                          ? const Color(0xFFEFF6FF)
                          : const Color(0xFFF1F5F9)),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  active
                      ? 'Đang dùng'
                      : (eligible ? 'Chọn' : voucher.badge),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: active
                        ? const Color(0xFF15803D)
                        : (eligible
                            ? const Color(0xFF1D4ED8)
                            : const Color(0xFF94A3B8)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // CỘT PHẢI: TÓM TẮT ĐƠN HÀNG & NÚT THANH TOÁN
  // ===========================================================================
  Widget _buildSummarySidebar({
    required int totalItemsInCart,
    required int selectedCount,
    required num selectedSubtotal,
    required num voucherDiscount,
    required CustomerTier tier,
    required num tierDiscount,
    required num discount,
    required num estimatedShipping,
    required num finalTotal,
    required bool includeCheckoutButton,
  }) {
    final canCheckout = selectedCount > 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE2E8F0)),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Tóm tắt đơn hàng',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Đã chọn $selectedCount / $totalItemsInCart phân loại để thanh toán',
            style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(height: 1, color: Color(0xFFE2E8F0)),
          ),

          // Tạm tính
          _summaryRow(
            label: 'Tạm tính ($selectedCount mục)',
            value: formatPrice(selectedSubtotal),
            valueColor: const Color(0xFF0F172A),
          ),
          const SizedBox(height: 10),

          // Giảm giá theo Hạng thành viên (nếu có)
          if (tier != CustomerTier.newbie) ...[
            _summaryRow(
              label:
                  'Ưu đãi ${tier.label} (-${tier.formattedDiscountPercent})',
              value:
                  tierDiscount > 0 ? '-${formatPrice(tierDiscount)}' : '0₫',
              valueColor: tierDiscount > 0
                  ? tier.color
                  : const Color(0xFF64748B),
            ),
            const SizedBox(height: 10),
          ],

          // Giảm giá voucher
          _summaryRow(
            label: 'Giảm giá voucher',
            value:
                voucherDiscount > 0 ? '-${formatPrice(voucherDiscount)}' : '0₫',
            valueColor: voucherDiscount > 0
                ? const Color(0xFF16A34A)
                : const Color(0xFF64748B),
          ),
          const SizedBox(height: 10),

          // Phí vận chuyển ước tính
          _summaryRow(
            label: 'Ước tính phí giao hàng',
            value: selectedCount == 0
                ? '0₫'
                : (estimatedShipping == 0
                    ? (tier.freeShipThreshold == 0
                        ? 'Miễn phí (${tier.label})'
                        : 'Miễn phí')
                    : formatPrice(estimatedShipping)),
            valueColor: estimatedShipping == 0 && selectedCount > 0
                ? const Color(0xFF16A34A)
                : const Color(0xFF0F172A),
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(height: 1, color: Color(0xFFE2E8F0)),
          ),

          // Tổng thanh toán
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Expanded(
                child: Text(
                  'Tổng thanh toán',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatPrice(finalTotal),
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFDC2626),
                      ),
                    ),
                    const Text(
                      '(Đã bao gồm VAT nếu có)',
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                    ),
                  ],
                ),
              ),
            ],
          ),

          if (discount > 0) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Tiết kiệm ${formatPrice(discount)}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF15803D),
                  ),
                ),
              ),
            ),
          ],

          if (includeCheckoutButton) ...[
            const SizedBox(height: 18),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                key: const ValueKey('cart-checkout-button'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1D4ED8),
                  disabledBackgroundColor: const Color(0xFFCBD5E1),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed:
                    canCheckout ? () => context.push('/checkout') : null,
                child: Text(
                  canCheckout
                      ? 'TIẾN HÀNH ĐẶT HÀNG ($selectedCount) →'
                      : 'CHỌN SẢN PHẨM ĐỂ ĐẶT HÀNG',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 42,
              child: OutlinedButton(
                onPressed: () => context.go('/'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF1D4ED8),
                  side: const BorderSide(color: Color(0xFFBFDBFE)),
                  backgroundColor: const Color(0xFFEFF6FF),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  '← Tiếp tục mua thêm linh kiện',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],

          const SizedBox(height: 16),

          // Cam kết bảo mật & dịch vụ
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  '🛡️ Cam kết mua sắm tại DHHShop:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF334155),
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  '• Miễn phí giao hàng toàn quốc cho đơn từ 5.000.000₫\n'
                  '• Hỗ trợ thanh toán COD và Chuyển khoản VietQR 24/7\n'
                  '• Đổi mới trong 7 ngày đầu nếu lỗi nhà sản xuất',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF64748B),
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow({
    required String label,
    required String value,
    required Color valueColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 13.5, color: Color(0xFF475569)),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// MOBILE STICKY BOTTOM CHECKOUT BAR (< 960px)
// =============================================================================
class _MobileCartBottomBar extends ConsumerWidget {
  const _MobileCartBottomBar({
    required this.lines,
    required this.selectedCount,
    required this.finalTotal,
    required this.discount,
  });

  final List<CartLine> lines;
  final int selectedCount;
  final num finalTotal;
  final num discount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selection =
        ref.watch(cartSelectionProvider).value ?? const <String>{};
    final selectableIds =
        lines.where((l) => l.inStock).map((l) => l.cartKey).toList();
    final allSelected = selectableIds.isNotEmpty &&
        selectableIds.every(selection.contains);
    final canCheckout = selectedCount > 0;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: Color(0xFFE2E8F0))),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              Checkbox(
                value: allSelected,
                tristate: false,
                visualDensity: VisualDensity.compact,
                activeColor: const Color(0xFF1D4ED8),
                onChanged: selectableIds.isEmpty
                    ? null
                    : (v) {
                        if (v == true) {
                          ref
                              .read(cartSelectionProvider.notifier)
                              .selectAll(selectableIds);
                        } else {
                          ref
                              .read(cartSelectionProvider.notifier)
                              .clearSelection();
                        }
                      },
              ),
              const Text(
                'Tất cả',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF334155),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'Tổng thanh toán',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                    ),
                    Text(
                      formatPrice(finalTotal),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFDC2626),
                      ),
                    ),
                    if (discount > 0)
                      Text(
                        'Tiết kiệm ${formatPrice(discount)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF16A34A),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 42,
                child: ElevatedButton(
                  key: const ValueKey('cart-checkout-button'),
                  onPressed:
                      canCheckout ? () => context.push('/checkout') : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1D4ED8),
                    disabledBackgroundColor: const Color(0xFFCBD5E1),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    'Mua hàng ($selectedCount)',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// NHÓM SẢN PHẨM CHA (KHI CÙNG 1 PRODUCT CÓ >= 2 BIẾN THỂ/SKU TRONG GIỎ)
// =============================================================================
class _CartProductGroupCard extends ConsumerWidget {
  const _CartProductGroupCard({
    required this.group,
    required this.selection,
  });

  final CartProductGroup group;
  final Set<String> selection;

  Future<void> _confirmRemoveGroup(BuildContext context, WidgetRef ref) async {
    final keys = group.lines.map((l) => l.cartKey).toList();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text(
          'Xoá toàn bộ phân loại của sản phẩm này?',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Bạn có chắc muốn xoá cả ${keys.length} phân loại của "${group.product?.name ?? group.productId}" khỏi giỏ hàng?',
          style: const TextStyle(fontSize: 13.5, color: Color(0xFF475569)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Giữ lại'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Xoá nhóm sản phẩm'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      ref.read(cartProvider.notifier).removeMultiple(keys);
      await ref.read(cartSelectionProvider.notifier).prune(keys);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectableKeys = group.selectableKeys;
    final allSelected = selectableKeys.isNotEmpty &&
        selectableKeys.every(selection.contains);
    final product = group.product;

    return Container(
      key: ValueKey('cart-group-${group.productId}'),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFCBD5E1)),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Sản phẩm cha
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAFC),
              borderRadius: BorderRadius.vertical(top: Radius.circular(11)),
              border: Border(
                bottom: BorderSide(color: Color(0xFFE2E8F0)),
              ),
            ),
            child: Row(
              children: [
                Checkbox(
                  key: ValueKey('cart-group-checkbox-${group.productId}'),
                  value: allSelected,
                  tristate: false,
                  activeColor: const Color(0xFF1D4ED8),
                  onChanged: selectableKeys.isEmpty
                      ? null
                      : (v) => ref
                          .read(cartSelectionProvider.notifier)
                          .toggleGroup(selectableKeys, select: v == true),
                ),
                InkWell(
                  onTap: () => context.push('/product/${group.productId}'),
                  borderRadius: BorderRadius.circular(6),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: SizedBox(
                      width: 38,
                      height: 38,
                      child: product == null
                          ? const ColoredBox(color: Color(0xFFE2E8F0))
                          : ProductImage(
                              product: product,
                              cacheWidth: 96,
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    onTap: () => context.push('/product/${group.productId}'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFDBEAFE),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                '${group.lines.length} phân loại',
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1D4ED8),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                product?.name ?? 'Sản phẩm #${group.productId}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Tổng nhóm (${group.totalEffectiveQuantity} sp): ${formatPrice(group.groupSubtotal)}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  key: ValueKey('cart-group-delete-${group.productId}'),
                  onPressed: () => _confirmRemoveGroup(context, ref),
                  icon: const Icon(Icons.delete_sweep_outlined, size: 20),
                  color: const Color(0xFF64748B),
                  tooltip: 'Xoá toàn bộ phân loại của sản phẩm này',
                ),
              ],
            ),
          ),

          // Danh sách biến thể con (SKU)
          for (int i = 0; i < group.lines.length; i++) ...[
            _CartItemCard(
              line: group.lines[i],
              selected: selection.contains(group.lines[i].cartKey),
              isGroupedChild: true,
            ),
            if (i < group.lines.length - 1)
              const Divider(height: 1, color: Color(0xFFE2E8F0)),
          ],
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

/// Giỏ trống: icon + lời nhắc + nút "Mua sắm ngay" đưa về `/`.
class _EmptyCart extends StatelessWidget {
  const _EmptyCart();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.shopping_cart_outlined,
            size: 64,
            color: Color(0xFF94A3B8),
          ),
          const SizedBox(height: 12),
          const Text(
            'Giỏ hàng của bạn đang trống',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Khám phá linh kiện & PC để thêm sản phẩm yêu thích.',
            style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1D4ED8),
              foregroundColor: Colors.white,
            ),
            onPressed: () => context.go('/'),
            child: const Text('Mua sắm ngay'),
          ),
        ],
      ),
    );
  }
}

/// Provider gộp cart với thông tin sản phẩm + tồn kho.
final cartLinesProvider = Provider<AsyncValue<List<CartLine>>>((ref) {
  final cart = ref.watch(cartProvider);
  if (cart.isEmpty) return const AsyncValue.data(<CartLine>[]);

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

    lines.add(
      CartLine(
        cartKey: cartKey,
        productId: productId,
        quantity: entry.value,
        product: p,
        stockAvailable: stock.value?.stockAvailable ?? 0,
        selectedOptions: selectedOptions,
        priceDiff: priceDiff,
        customImageData: customImage,
      ),
    );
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
  return ref
          .watch(cartLinesProvider)
          .value
          ?.fold<num>(0, (sum, line) => sum + line.lineTotal) ??
      0;
});

final cartSelectedCountProvider = Provider<int>((ref) {
  final lines = ref.watch(cartLinesProvider).value ?? const <CartLine>[];
  final selection = ref.watch(cartSelectionProvider).value ?? const <String>{};
  return lines
      .where((l) => selection.contains(l.cartKey) && l.inStock)
      .length;
});

// =============================================================================
// THẺ SẢN PHẨM / BIẾN THỂ TRONG GIỎ HÀNG (RESPONSIVE DESKTOP & MOBILE)
// =============================================================================
class _CartItemCard extends ConsumerWidget {
  const _CartItemCard({
    required this.line,
    required this.selected,
    this.isGroupedChild = false,
  });

  final CartLine line;
  final bool selected;
  final bool isGroupedChild;

  void _showStockLimitSnackBar(BuildContext context, int maxStock) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Mua tối đa $maxStock sản phẩm'),
        backgroundColor: const Color(0xFFD97706),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _confirmRemoveWhenDecreaseFromOne(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text(
          'Xoá sản phẩm khỏi giỏ hàng?',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Số lượng tối thiểu là 1. Bạn có muốn xoá "${line.product?.name ?? line.productId}" khỏi giỏ hàng không?',
          style: const TextStyle(fontSize: 13.5, color: Color(0xFF475569)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Giữ lại'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Xoá sản phẩm'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      ref.read(cartProvider.notifier).remove(line.cartKey);
      await ref.read(cartSelectionProvider.notifier).prune([line.cartKey]);
    }
  }

  Future<void> _showQuantityInputDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    if (!line.inStock) return;
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => _QuantityInputDialog(line: line),
    );

    if (result == null || !context.mounted) return;
    if (result < 1) {
      ref.read(cartProvider.notifier).setQuantity(line.cartKey, 1);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Mua tối thiểu 1 sản phẩm'),
            duration: Duration(seconds: 2),
          ),
        );
      }
      return;
    }
    if (result > line.stockAvailable) {
      ref
          .read(cartProvider.notifier)
          .setQuantity(line.cartKey, line.stockAvailable);
      if (context.mounted) {
        _showStockLimitSnackBar(context, line.stockAvailable);
      }
      return;
    }
    ref.read(cartProvider.notifier).setQuantity(line.cartKey, result);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final product = line.product;
    final outOfStock = !line.inStock;
    final exceedsStock = line.inStock && line.quantity > line.stockAvailable;
    final isNarrow = MediaQuery.sizeOf(context).width < 600;

    final checkboxWidget = Checkbox(
      key: ValueKey('cart-checkbox-${line.cartKey}'),
      value: selected && !outOfStock,
      tristate: false,
      visualDensity: isNarrow ? VisualDensity.compact : VisualDensity.standard,
      activeColor: const Color(0xFF1D4ED8),
      onChanged: outOfStock
          ? null
          : (_) =>
              ref.read(cartSelectionProvider.notifier).toggle(line.cartKey),
    );

    final thumbSize = isNarrow ? 66.0 : 76.0;
    final thumbnailWidget = GestureDetector(
      onTap: () => context.push('/product/${line.productId}'),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: thumbSize,
          height: thumbSize,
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
    );

    final infoColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => context.push('/product/${line.productId}'),
          child: Text(
            product?.name ?? 'Sản phẩm không còn tồn tại',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: isNarrow ? 13.5 : 14,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF0F172A),
              height: 1.35,
            ),
          ),
        ),
        const SizedBox(height: 5),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Text(
                line.selectedOptions.isNotEmpty
                    ? 'Phân loại: ${line.selectedOptionsSummary}'
                    : 'Phân loại: Tiêu chuẩn • Bảo hành chính hãng',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF475569),
                ),
              ),
            ),
            if (product != null && product.sku.isNotEmpty)
              Text(
                'SKU: ${product.sku}',
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF94A3B8),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),

        // Đơn giá & Nhãn tồn kho thực tế
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              product == null ? '---' : formatPrice(line.unitPrice),
              style: TextStyle(
                fontSize: isNarrow ? 14.5 : 15.5,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF1D4ED8),
              ),
            ),
            if (product != null) _buildStockBadge(line),
          ],
        ),

        // Cảnh báo nếu số lượng lưu trong giỏ vượt tồn kho thực tế
        if (exceedsStock) ...[
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              border: Border.all(color: const Color(0xFFFDE68A)),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              children: [
                Text(
                  'Kho chỉ còn ${line.stockAvailable} sp (đang tính ${line.effectiveQuantity} sp)',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFB45309),
                  ),
                ),
                InkWell(
                  onTap: () => ref
                      .read(cartProvider.notifier)
                      .setQuantity(line.cartKey, line.stockAvailable),
                  child: const Text(
                    'Đồng bộ',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1D4ED8),
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );

    final stepperWidget = _Stepper(
      cartKey: line.cartKey,
      quantity: line.effectiveQuantity,
      enabledDecrease: !outOfStock,
      enabledIncrease: line.inStock,
      isAtMaxStock: line.inStock && line.effectiveQuantity >= line.stockAvailable,
      onTapQuantity: () => _showQuantityInputDialog(context, ref),
      onDecrease: () {
        if (line.effectiveQuantity > 1) {
          ref
              .read(cartProvider.notifier)
              .setQuantity(line.cartKey, line.effectiveQuantity - 1);
        } else {
          _confirmRemoveWhenDecreaseFromOne(context, ref);
        }
      },
      onIncrease: () {
        if (line.effectiveQuantity >= line.stockAvailable) {
          _showStockLimitSnackBar(context, line.stockAvailable);
          if (line.quantity > line.stockAvailable) {
            ref
                .read(cartProvider.notifier)
                .setQuantity(line.cartKey, line.stockAvailable);
          }
          return;
        }
        ref
            .read(cartProvider.notifier)
            .setQuantity(line.cartKey, line.effectiveQuantity + 1);
      },
    );

    final deleteButton = IconButton(
      key: ValueKey('cart-delete-${line.cartKey}'),
      onPressed: () {
        ref.read(cartProvider.notifier).remove(line.cartKey);
        ref.read(cartSelectionProvider.notifier).prune([line.cartKey]);
      },
      icon: const Icon(Icons.delete_outline, size: 20),
      color: const Color(0xFF94A3B8),
      visualDensity: VisualDensity.compact,
      tooltip: 'Xoá khỏi giỏ',
    );

    return Container(
      padding: EdgeInsets.all(isNarrow ? 12 : 14),
      decoration: isGroupedChild
          ? BoxDecoration(
              color: outOfStock ? const Color(0xFFF8FAFC) : Colors.white,
              borderRadius: BorderRadius.circular(11),
            )
          : BoxDecoration(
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
      child: isNarrow
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: checkboxWidget,
                    ),
                    thumbnailWidget,
                    const SizedBox(width: 10),
                    Expanded(child: infoColumn),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Thành tiền',
                              style: TextStyle(
                                fontSize: 11,
                                color: Color(0xFF64748B),
                              ),
                            ),
                            Text(
                              product == null
                                  ? '---'
                                  : formatPrice(line.lineTotal),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ],
                        ),
                      ),
                      stepperWidget,
                      const SizedBox(width: 4),
                      deleteButton,
                    ],
                  ),
                ),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: checkboxWidget,
                ),
                thumbnailWidget,
                const SizedBox(width: 14),
                Expanded(child: infoColumn),
                const SizedBox(width: 12),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          stepperWidget,
                          const SizedBox(width: 8),
                          deleteButton,
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Thành tiền: ${product == null ? '---' : formatPrice(line.lineTotal)}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF334155),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildStockBadge(CartLine line) {
    if (!line.inStock) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          color: const Color(0xFFFEE2E2),
          borderRadius: BorderRadius.circular(4),
        ),
        child: const Text(
          'Hết hàng',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Color(0xFFB91C1C),
          ),
        ),
      );
    }
    final isLow = line.stockAvailable <= 5;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: isLow ? const Color(0xFFFEF3C7) : const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        isLow
            ? 'Chỉ còn ${line.stockAvailable} sản phẩm'
            : 'Còn ${line.stockAvailable} sản phẩm',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: isLow ? const Color(0xFFB45309) : const Color(0xFF15803D),
        ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.cartKey,
    required this.quantity,
    required this.enabledDecrease,
    required this.enabledIncrease,
    required this.isAtMaxStock,
    required this.onTapQuantity,
    required this.onDecrease,
    required this.onIncrease,
  });

  final String cartKey;
  final int quantity;
  final bool enabledDecrease;
  final bool enabledIncrease;
  final bool isAtMaxStock;
  final VoidCallback onTapQuantity;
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
            dimmed: quantity <= 1,
            onPressed: onDecrease,
          ),
          InkWell(
            key: ValueKey('cart-qty-display-$cartKey'),
            onTap: enabledIncrease ? onTapQuantity : null,
            child: Container(
              constraints: const BoxConstraints(minWidth: 34),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border.symmetric(
                  vertical: BorderSide(color: Color(0xFFE2E8F0)),
                ),
              ),
              child: Text(
                '$quantity',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
            ),
          ),
          _StepButton(
            icon: Icons.add,
            enabled: enabledIncrease,
            dimmed: isAtMaxStock,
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
    this.dimmed = false,
  });

  final IconData icon;
  final bool enabled;
  final bool dimmed;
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
          color: (!enabled || dimmed)
              ? const Color(0xFF94A3B8)
              : const Color(0xFF0F172A),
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

class _QuantityInputDialog extends StatefulWidget {
  const _QuantityInputDialog({required this.line});

  final CartLine line;

  @override
  State<_QuantityInputDialog> createState() => _QuantityInputDialogState();
}

class _QuantityInputDialogState extends State<_QuantityInputDialog> {
  late final TextEditingController _ctrl =
      TextEditingController(text: '${widget.line.effectiveQuantity}');

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final line = widget.line;
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      title: const Text(
        'Nhập số lượng mua',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              line.product?.name ?? line.productId,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF334155),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Tồn kho khả dụng: ${line.stockAvailable} sản phẩm',
              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('cart-qty-input-field'),
              controller: _ctrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'Số lượng (1 - ${line.stockAvailable})',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
              onSubmitted: (val) {
                final parsed = int.tryParse(val.trim());
                Navigator.of(context).pop(parsed ?? line.effectiveQuantity);
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Đóng'),
        ),
        ElevatedButton(
          key: const ValueKey('cart-qty-confirm-button'),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF1D4ED8),
            foregroundColor: Colors.white,
          ),
          onPressed: () {
            final parsed = int.tryParse(_ctrl.text.trim()) ?? 0;
            Navigator.of(context).pop(parsed);
          },
          child: const Text('Xác nhận'),
        ),
      ],
    );
  }
}
