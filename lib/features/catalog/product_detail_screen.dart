// lib/features/catalog/product_detail_screen.dart
// Màn hình Chi tiết sản phẩm — Stitch Tech Commerce Minimal (UC-07).

import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/customer_tier.dart';
import '../../core/firebase_providers.dart';
import '../../core/format.dart';
import '../../core/markdown.dart';
import '../../core/settings_providers.dart';
import '../../core/theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/catalog_item.dart';
import '../../models/category.dart';
import '../../models/inventory_stock.dart';
import '../../models/product.dart';
import '../../models/product_spec.dart';
import '../../models/store_settings.dart';
import '../cart/cart_controller.dart';
import '../shell/customer_ui.dart';
import '../shell/web_footer.dart';
import 'catalog_providers.dart';
import 'trade_in_estimator.dart';
import 'widgets/product_card.dart';

const _kDesktopBreakpoint = 900.0;

class _SelectedOptionsNotifier extends Notifier<Map<String, String>> {
  _SelectedOptionsNotifier(this.productId);

  final String productId;

  @override
  Map<String, String> build() => const <String, String>{};

  void select(String optionName, String choiceLabel) {
    state = {...state, optionName: choiceLabel};
  }
}

final _selectedOptionsProvider =
    NotifierProvider.family<_SelectedOptionsNotifier, Map<String, String>, String>(
  _SelectedOptionsNotifier.new,
);

Map<String, String> _resolveSelectedOptions(
  Product product,
  Map<String, String> overrides,
) {
  if (product.options.isEmpty) return const <String, String>{};
  final result = <String, String>{};
  for (final opt in product.options) {
    if (opt.choices.isEmpty) continue;
    final picked = overrides[opt.name];
    final valid = picked != null && opt.choices.any((c) => c.label == picked);
    result[opt.name] = valid ? picked : opt.choices.first.label;
  }
  return result;
}

({double priceDiff, String? variantImage}) _resolveVariantAdjustments(
  Product product,
  Map<String, String> resolved,
) {
  double diff = 0.0;
  String? variantImage;
  for (final opt in product.options) {
    final label = resolved[opt.name];
    if (label == null) continue;
    for (final choice in opt.choices) {
      if (choice.label == label) {
        diff += choice.priceDiff;
        if (choice.imageData != null && choice.imageData!.trim().isNotEmpty) {
          variantImage = choice.imageData!.trim();
        }
        break;
      }
    }
  }
  return (priceDiff: diff, variantImage: variantImage);
}

String? _categoryName(List<Category> categories, String categoryId) {
  for (final c in categories) {
    if (c.id == categoryId) return c.name;
  }
  return null;
}

String _addSelectedToCart(
  BuildContext context,
  WidgetRef ref, {
  required Product product,
  required int stockAvailable,
  bool showFeedback = true,
}) {
  final overrides = ref.read(_selectedOptionsProvider(product.id));
  final resolved = _resolveSelectedOptions(product, overrides);
  final cartKey = buildCartKey(product.id, resolved);

  final requested = ref.read(quantityProvider(product.id));
  final currentQty = ref.read(cartProvider)[cartKey] ?? 0;
  final targetQty = currentQty + requested;
  final quantity =
      stockAvailable > 0 && targetQty > stockAvailable ? stockAvailable : targetQty;
  ref.read(cartProvider.notifier).setQuantity(cartKey, quantity);
  if (showFeedback) {
    AppFeedback.showSnackBar(
      context,
      'Đã thêm $requested × ${product.name} vào giỏ',
      duration: const Duration(seconds: 2),
    );
  }
  return cartKey;
}

Future<void> _buyNow(
  BuildContext context,
  WidgetRef ref, {
  required Product product,
  required int stockAvailable,
}) async {
  final overrides = ref.read(_selectedOptionsProvider(product.id));
  final resolved = _resolveSelectedOptions(product, overrides);
  final adj = _resolveVariantAdjustments(product, resolved);
  final cartKey = buildCartKey(product.id, resolved);

  final requested = ref.read(quantityProvider(product.id));
  final quantity =
      stockAvailable > 0 && requested > stockAvailable ? stockAvailable : requested;

  // Tách luồng "Mua ngay" độc lập hoàn toàn với Giỏ hàng: chỉ tính đúng
  // sản phẩm & số lượng đang mua ngay, không cộng dồn với sản phẩm đã có trong giỏ.
  ref.read(buyNowItemProvider.notifier).setItem(
        CartLine(
          cartKey: cartKey,
          productId: product.id,
          quantity: quantity,
          product: product,
          stockAvailable: stockAvailable,
          selectedOptions: resolved,
          priceDiff: adj.priceDiff,
          customImageData: adj.variantImage,
        ),
      );

  if (context.mounted) {
    context.push('/checkout?mode=buy_now');
  }
}

class ProductDetailScreen extends ConsumerWidget {
  const ProductDetailScreen({required this.productId, super.key});

  final String productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final product = ref.watch(productProvider(productId));
    final stock = ref.watch(productStockProvider(productId));
    final isDesktop = MediaQuery.sizeOf(context).width >= _kDesktopBreakpoint;
    final current = product.value;
    final stockAvailable = stock.value?.stockAvailable ?? 0;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: product.when(
        loading: () => const AppLoadingState(),
        error: (error, _) => AppErrorState(
          message: 'Không tải được sản phẩm: $error',
          onRetry: () => ref.invalidate(productProvider(productId)),
        ),
        data: (item) {
          if (item == null) {
            return AppEmptyState(
              icon: Icons.inventory_2_outlined,
              title: 'Không tìm thấy sản phẩm',
              subtitle: 'Sản phẩm có thể đã bị gỡ khỏi cửa hàng.',
              action: FilledButton(
                onPressed: () => context.go('/'),
                child: const Text('Về trang chủ'),
              ),
            );
          }
          return _ProductBody(
            product: item,
            stockAvailable: stockAvailable,
            isDesktop: isDesktop,
          );
        },
      ),
      bottomNavigationBar: current == null
          ? null
          : _MobileBuyBar(
              product: current,
              stockAvailable: stockAvailable,
              isDesktop: isDesktop,
            ),
    );
  }
}

class _ProductBody extends ConsumerWidget {
  const _ProductBody({
    required this.product,
    required this.stockAvailable,
    required this.isDesktop,
  });

  final Product product;
  final int stockAvailable;
  final bool isDesktop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final specs = ref.watch(productSpecsProvider(product.id));
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final categoryName = _categoryName(categories, product.categoryId);
    final related = ref
            .watch(relatedProductsProvider((
              categoryId: product.categoryId,
              excludeId: product.id,
              limit: 6,
            )))
            .value ??
        const <CatalogItem>[];
    final optionOverrides = ref.watch(_selectedOptionsProvider(product.id));
    final resolvedOptions = _resolveSelectedOptions(product, optionOverrides);
    final variant = _resolveVariantAdjustments(product, resolvedOptions);
    final effectivePrice = product.price + variant.priceDiff;

    final productImages = <String>[
      if (variant.variantImage != null) variant.variantImage!,
      ...product.images.where((img) => img != variant.variantImage),
      if (product.images.isEmpty &&
          product.imageData != null &&
          product.imageData!.trim().isNotEmpty &&
          product.imageData != variant.variantImage)
        product.imageData!,
    ];

    final gallery = productImages.isNotEmpty
        ? [
            for (final img in productImages)
              ProductImage(
                product: product,
                customImageData: img,
                cacheWidth: 800,
              ),
          ]
        : [
            ProductImage(product: product, cacheWidth: 800),
            for (final item in related.take(4))
              ProductImage(product: item.product, cacheWidth: 200),
          ];

    final isMobile = MediaQuery.sizeOf(context).width < 600;
    final hPad = isDesktop ? 24.0 : 14.0;
    final specsList = specs.value ?? const <ProductSpec>[];
    final policy =
        _StorePolicy.fromSettings(ref.watch(storeSettingsProvider).value);

    final galleryWidget = _Gallery(
      gallery: gallery,
      inStock: stockAvailable > 0,
      isDesktop: isDesktop,
      onAddToCart: () => _quickAddToCart(context, ref, resolvedOptions),
    );

    final galleryColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        galleryWidget,
        if (isDesktop) ...[
          const SizedBox(height: 12),
          const _GuaranteeRows(),
        ],
      ],
    );

    final configuratorColumn = _ProductConfigurator(
      product: product,
      categoryName: categoryName,
      stockAvailable: stockAvailable,
      effectivePrice: effectivePrice,
      resolvedOptions: resolvedOptions,
      policy: policy,
      isDesktop: isDesktop,
      onSelectOption: (optName, choiceLabel) => ref
          .read(_selectedOptionsProvider(product.id).notifier)
          .select(optName, choiceLabel),
    );

    final detailsColumn = _ProductDetailsSections(
      product: product,
      specs: specsList,
      policy: policy,
    );

    return ListView(
      padding: EdgeInsets.only(top: isMobile ? 12 : 16),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1280),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Breadcrumb(
                  categoryId: product.categoryId,
                  categoryName: categoryName,
                  productName: product.name,
                  hPad: hPad,
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: hPad),
                  child: isDesktop
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 100, child: galleryColumn),
                            const SizedBox(width: 24),
                            Expanded(flex: 112, child: configuratorColumn),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            galleryColumn,
                            const SizedBox(height: 16),
                            configuratorColumn,
                          ],
                        ),
                ),
                const SizedBox(height: 22),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: hPad),
                  child: isDesktop
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 12, child: detailsColumn),
                            const SizedBox(width: 20),
                            Expanded(
                              flex: 8,
                              child: _QuickCompare(
                                current: product,
                                currentStock: stockAvailable,
                                others: related.take(3).toList(),
                              ),
                            ),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            detailsColumn,
                            const SizedBox(height: 14),
                            const _GuaranteeRows(),
                            if (related.isNotEmpty) ...[
                              const SizedBox(height: 14),
                              _QuickCompare(
                                current: product,
                                currentStock: stockAvailable,
                                others: related.take(3).toList(),
                              ),
                            ],
                          ],
                        ),
                ),
                if (related.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: hPad),
                    child: _RelatedProducts(items: related),
                  ),
                ],
                const SizedBox(height: 22),
              ],
            ),
          ),
        ),
        const WebFooter(),
      ],
    );
  }

  void _quickAddToCart(
    BuildContext context,
    WidgetRef ref,
    Map<String, String> resolvedOptions,
  ) {
    final cartKey = buildCartKey(product.id, resolvedOptions);
    final inCart = ref.read(cartProvider)[cartKey] ?? 0;
    if (stockAvailable > 0 && inCart >= stockAvailable) {
      AppFeedback.showSnackBar(
        context,
        'Trong giỏ đã đủ số lượng tồn của sản phẩm này.',
        duration: const Duration(seconds: 2),
      );
      return;
    }
    ref.read(cartProvider.notifier).add(cartKey);
    AppFeedback.showSnackBar(
      context,
      'Đã thêm ${product.name} vào giỏ',
      duration: const Duration(seconds: 2),
    );
  }
}

class _Breadcrumb extends StatelessWidget {
  const _Breadcrumb({
    required this.categoryId,
    required this.categoryName,
    required this.productName,
    required this.hPad,
  });

  final String categoryId;
  final String? categoryName;
  final String productName;
  final double hPad;

  @override
  Widget build(BuildContext context) {
    const linkStyle = TextStyle(
      fontSize: 13,
      color: AppColors.navyPrimary,
      fontWeight: FontWeight.w500,
    );
    const sep = Text('›', style: TextStyle(fontSize: 13.5, color: AppColors.ink4));

    return Padding(
      padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 14),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        runSpacing: 4,
        children: [
          InkWell(
            onTap: () => context.go('/'),
            child: const Text('🏠 Trang chủ', style: linkStyle),
          ),
          sep,
          InkWell(
            onTap: () => context.go(
              categoryId.isEmpty
                  ? '/category'
                  : '/category?cat=${Uri.encodeQueryComponent(categoryId)}',
            ),
            child: Text(categoryName ?? 'Danh mục', style: linkStyle),
          ),
          sep,
          Text(
            productName,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _Gallery extends StatefulWidget {
  const _Gallery({
    required this.gallery,
    required this.onAddToCart,
    required this.inStock,
    required this.isDesktop,
  });

  final List<Widget> gallery;
  final VoidCallback onAddToCart;
  final bool inStock;
  final bool isDesktop;

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final safeIndex = widget.gallery.isEmpty
        ? 0
        : _selectedIndex.clamp(0, widget.gallery.length - 1);

    return CustomerCard(
      radius: 16,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            constraints: widget.isDesktop
                ? null
                : const BoxConstraints(maxHeight: 330),
            decoration: BoxDecoration(
              color: AppColors.surfaceLow,
              border: Border.all(color: AppColors.surfaceHigh),
              borderRadius: BorderRadius.circular(12),
            ),
            clipBehavior: Clip.antiAlias,
            child: AspectRatio(
              aspectRatio: widget.isDesktop ? 16 / 10 : 1.05,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (widget.gallery.isNotEmpty) widget.gallery[safeIndex],
                  if (widget.gallery.length > 1) ...[
                    Positioned(
                      left: 10,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: _DetailCarouselButton(
                          icon: Icons.chevron_left_rounded,
                          tooltip: 'Ảnh trước',
                          onPressed: () => setState(() {
                            _selectedIndex =
                                (safeIndex - 1 + widget.gallery.length) %
                                    widget.gallery.length;
                          }),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 10,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: _DetailCarouselButton(
                          icon: Icons.chevron_right_rounded,
                          tooltip: 'Ảnh tiếp',
                          onPressed: () => setState(() {
                            _selectedIndex =
                                (safeIndex + 1) % widget.gallery.length;
                          }),
                        ),
                      ),
                    ),
                  ],
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainer,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppColors.primaryFixed),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.verified_rounded,
                            size: 13,
                            color: AppColors.navyPrimary,
                          ),
                          SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              'Chính hãng',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppColors.navyPrimary,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 12,
                    right: 12,
                    child: Tooltip(
                      message: 'Thêm vào giỏ',
                      child: Material(
                        color:
                            widget.inStock ? Colors.white : AppColors.surfaceLow,
                        elevation: 2,
                        shadowColor: Colors.black12,
                        shape: CircleBorder(
                          side: BorderSide(
                            color:
                                widget.inStock ? AppColors.line : AppColors.line2,
                          ),
                        ),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: widget.inStock ? widget.onAddToCart : null,
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Text(
                              '🛒',
                              style: TextStyle(
                                fontSize: 16,
                                color: widget.inStock ? null : AppColors.ink4,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (widget.gallery.length > 1) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                for (var i = 0; i < widget.gallery.length && i < 4; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _selectedIndex = i),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.surfaceLow,
                          border: Border.all(
                            color: i == safeIndex
                                ? AppColors.navyPrimary
                                : AppColors.line,
                            width: i == safeIndex ? 2 : 1,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: AspectRatio(
                          aspectRatio: 1.15,
                          child: widget.gallery[i],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _GuaranteeRows extends StatelessWidget {
  const _GuaranteeRows();

  @override
  Widget build(BuildContext context) {
    const guarantees = [
      (
        Icons.verified_user_outlined,
        AppColors.surfaceContainer,
        AppColors.navyPrimary,
        'Bảo hành chính hãng 12–24 tháng',
        'Lỗi kỹ thuật nhà sản xuất 1 đổi 1 trong 7 ngày',
      ),
      (
        Icons.local_shipping_outlined,
        AppColors.flameSoft,
        AppColors.flame,
        'Giao hàng hỏa tốc toàn quốc',
        'Miễn phí vận chuyển cho thành viên VIP & đơn đủ ngưỡng',
      ),
      (
        Icons.qr_code_scanner_rounded,
        AppColors.emeraldBg,
        AppColors.emerald,
        'Thanh toán VietQR EMVCo & COD an toàn',
        'Xuất hóa đơn VAT điện tử đầy đủ theo yêu cầu',
      ),
    ];

    return CustomerCard(
      radius: 14,
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          for (var i = 0; i < guarantees.length; i++) ...[
            if (i > 0) ...[
              const SizedBox(height: 10),
              const Divider(height: 1, color: AppColors.line),
              const SizedBox(height: 10),
            ],
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: guarantees[i].$2,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    guarantees[i].$1,
                    size: 18,
                    color: guarantees[i].$3,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        guarantees[i].$4,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurface,
                        ),
                      ),
                      Text(
                        guarantees[i].$5,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ProductConfigurator extends ConsumerWidget {
  const _ProductConfigurator({
    required this.product,
    required this.categoryName,
    required this.stockAvailable,
    required this.effectivePrice,
    required this.resolvedOptions,
    required this.policy,
    required this.isDesktop,
    required this.onSelectOption,
  });

  final Product product;
  final String? categoryName;
  final int stockAvailable;
  final double effectivePrice;
  final Map<String, String> resolvedOptions;
  final _StorePolicy policy;
  final bool isDesktop;
  final void Function(String optionName, String choiceLabel) onSelectOption;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inStock = stockAvailable > 0;
    final authUser = ref.watch(authStateProvider).value;
    final loyalty =
        authUser != null ? ref.watch(currentCustomerLoyaltyProvider) : null;
    final vouchers =
        ref.watch(voucherSettingsProvider).value?.items.where((v) => v.enabled).take(3).toList() ??
            const [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const CustomerBadge(
              label: 'CHÍNH HÃNG DHHSHOP',
              bgColor: AppColors.surfaceContainer,
              fgColor: AppColors.navyPrimary,
            ),
            if (product.sku.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.surfaceLow,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.line),
                ),
                child: Text(
                  'SKU: ${product.sku}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          product.name,
          style: TextStyle(
            fontSize: isDesktop ? 26 : 22,
            fontWeight: FontWeight.w800,
            color: AppColors.onSurface,
            letterSpacing: -0.5,
            height: 1.25,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(Icons.star_rounded, size: 17, color: AppColors.warn),
                Icon(Icons.star_rounded, size: 17, color: AppColors.warn),
                Icon(Icons.star_rounded, size: 17, color: AppColors.warn),
                Icon(Icons.star_rounded, size: 17, color: AppColors.warn),
                Icon(Icons.star_rounded, size: 17, color: AppColors.warn),
                SizedBox(width: 5),
                Text(
                  '4.9 / 5.0',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
              ],
            ),
            const Text('•', style: TextStyle(color: AppColors.outlineVariant)),
            StockChip(stockAvailable: stockAvailable),
            Text(
              '$stockAvailable sản phẩm',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.surfaceHigh),
            boxShadow: AppTokens.cardShadows,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                formatPrice(effectivePrice),
                style: TextStyle(
                  fontSize: isDesktop ? 32 : 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.flame,
                  letterSpacing: -0.9,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: AppColors.surfaceLow,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.surfaceHigh),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      decoration: const BoxDecoration(
                        color: AppColors.flame,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.workspace_premium_rounded,
                        size: 14,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        loyalty != null && loyalty.currentTier.discountPercent > 0
                            ? 'Ưu đãi độc quyền ${loyalty.currentTier.label}: giảm thêm ${loyalty.currentTier.formattedDiscountPercent} khi thanh toán.'
                            : 'Thành viên VIP DHHShop được giảm thêm đến 3% & miễn phí vận chuyển.',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Consumer(
                builder: (ctx, ref, _) {
                  final quote = ref.watch(activeTradeInQuoteProvider);
                  if (quote == null) {
                    return InkWell(
                      onTap: () => showTradeInEstimatorDialog(
                        ctx,
                        ref,
                        targetProduct: product,
                        targetPrice: effectivePrice,
                      ),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.flameSoft,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppColors.flame.withValues(alpha: 0.3),
                          ),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.autorenew_rounded,
                              size: 18,
                              color: AppColors.flame,
                            ),
                            SizedBox(width: 9),
                            Expanded(
                              child: Text(
                                'Thu cũ lên đời sản phẩm này — Trợ giá đến 2.500.000₫',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.onFlameSoft,
                                ),
                              ),
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Định giá →',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppColors.flame,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  final netPay = quote.netPayableFor(effectivePrice);
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.emeraldBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.emerald.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.autorenew_rounded,
                              size: 17,
                              color: AppColors.emerald,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Thu cũ: ${quote.device.name} (${quote.selectedStorage.label})',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.emerald,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () => showTradeInEstimatorDialog(
                                ctx,
                                ref,
                                targetProduct: product,
                                targetPrice: effectivePrice,
                              ),
                              child: const Text(
                                'Đổi máy',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.navyPrimary,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            InkWell(
                              onTap: () => ref
                                  .read(activeTradeInQuoteProvider.notifier)
                                  .clearQuote(),
                              child: const Icon(
                                Icons.close_rounded,
                                size: 16,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Dự kiến thu cũ + trợ giá: -${formatPrice(quote.totalCredit)}  •  Chỉ cần bù thêm: ${formatPrice(netPay)}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        if (product.options.isNotEmpty) ...[
          const SizedBox(height: 14),
          for (final opt in product.options)
            if (opt.choices.isNotEmpty) ...[
              Text(
                'Chọn ${opt.name}:',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final choice in opt.choices)
                    _OptionChoiceCard(
                      label: choice.label,
                      priceDiff: choice.priceDiff,
                      selected: resolvedOptions[opt.name] == choice.label,
                      onTap: () => onSelectOption(opt.name, choice.label),
                    ),
                ],
              ),
              const SizedBox(height: 12),
            ],
        ] else
          const SizedBox(height: 14),
        CustomerCard(
          radius: 14,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _KeyValueRow(label: 'SKU', value: product.sku, mono: true),
              _KeyValueRow(label: 'Danh mục', value: categoryName ?? '—'),
              if (policy.warehouse != null)
                _KeyValueRow(label: 'Kho', value: policy.warehouse!),
              if (policy.updatedAt != null)
                _KeyValueRow(label: 'Cập nhật', value: policy.updatedAt!),
              const SizedBox(height: 10),
              _QuantityPicker(productId: product.id, max: stockAvailable),
              if (isDesktop) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: inStock
                            ? () => _addSelectedToCart(
                                  context,
                                  ref,
                                  product: product,
                                  stockAvailable: stockAvailable,
                                )
                            : null,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.navyPrimary,
                          backgroundColor: AppColors.surfaceContainer,
                          disabledBackgroundColor: AppColors.surfaceLow,
                          disabledForegroundColor: AppColors.outline,
                          minimumSize: const Size(0, 48),
                          side: BorderSide(
                            color: inStock
                                ? AppColors.navyPrimary
                                : AppColors.line,
                            width: 1.4,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                        child: const Text(
                          '🛒 Thêm giỏ',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: inStock
                            ? () => _buyNow(
                                  context,
                                  ref,
                                  product: product,
                                  stockAvailable: stockAvailable,
                                )
                            : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.flame,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                        child: const Text(
                          'Mua ngay',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              _VoucherStrip(
                vouchers: vouchers.isNotEmpty
                    ? [
                        for (final v in vouchers)
                          (code: v.code, title: v.title),
                      ]
                    : [
                        for (final v in kAvailableShopVouchers.take(3))
                          (code: v.code, title: v.title),
                      ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OptionChoiceCard extends StatelessWidget {
  const _OptionChoiceCard({
    required this.label,
    required this.priceDiff,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final double priceDiff;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppColors.surfaceContainer : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.navyPrimary : AppColors.line,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selected) ...[
              const Icon(
                Icons.check_circle_rounded,
                size: 15,
                color: AppColors.navyPrimary,
              ),
              const SizedBox(width: 5),
            ],
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      color: selected
                          ? AppColors.navyPrimary
                          : AppColors.onSurface,
                    ),
                  ),
                  if (priceDiff > 0)
                    Text(
                      '+${formatPrice(priceDiff)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.flame,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VoucherStrip extends StatelessWidget {
  const _VoucherStrip({required this.vouchers});

  final List<({String code, String title})> vouchers;

  @override
  Widget build(BuildContext context) {
    if (vouchers.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Mã ưu đãi áp dụng khi thanh toán:',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppColors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final v in vouchers)
              InkWell(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: v.code));
                  AppFeedback.showSnackBar(
                    context,
                    'Đã sao chép mã ${v.code}',
                    duration: const Duration(seconds: 2),
                  );
                },
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.flameSoft.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.flame.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.confirmation_number_outlined,
                        size: 13,
                        color: AppColors.flame,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          '${v.code} • ${v.title}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onFlameSoft,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _ProductDetailsSections extends StatelessWidget {
  const _ProductDetailsSections({
    required this.product,
    required this.specs,
    required this.policy,
  });

  final Product product;
  final List<ProductSpec> specs;
  final _StorePolicy policy;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Section(
          title: 'Thông số kỹ thuật',
          child: specs.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    'Sản phẩm chưa có thông số.',
                    style: TextStyle(
                      fontSize: 13.5,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                )
              : Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.line),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (var i = 0; i < specs.length; i++)
                        Container(
                          color: i.isEven ? AppColors.surfaceLow : Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 38,
                                child: Text(
                                  specKeyLabels[specs[i].key] ?? specs[i].key,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 62,
                                child: Text(
                                  specs[i].value,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.onSurface,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
        ),
        if (product.description != null &&
            product.description!.trim().isNotEmpty) ...[
          const SizedBox(height: 12),
          _Section(
            title: 'Mô tả',
            child: MarkdownBody(
              data: sanitizeMarkdown(product.description!),
              softLineBreak: true,
              selectable: true,
              styleSheet:
                  MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
                p: const TextStyle(
                  fontSize: 13.5,
                  height: 1.6,
                  color: AppColors.onSurfaceVariant,
                ),
                tableBorder: TableBorder.all(color: AppColors.line2),
              ),
            ),
          ),
        ],
        if (policy.hasAnyRow) ...[
          const SizedBox(height: 12),
          _Section(
            title: 'Chính sách',
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              children: [
                if (policy.warehouse != null)
                  _KeyValueRow(label: 'Kho', value: policy.warehouse!),
                if (policy.deliveryFee != null)
                  _KeyValueRow(label: 'Phí giao', value: policy.deliveryFee!),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _StorePolicy {
  const _StorePolicy({this.warehouse, this.deliveryFee, this.updatedAt});

  factory _StorePolicy.fromSettings(StoreSettings? store) {
    if (store == null) return const _StorePolicy();
    return _StorePolicy(
      warehouse: store.hasWarehouse ? store.address : null,
      deliveryFee:
          store.deliveryFeeFlat > 0 ? formatPrice(store.deliveryFeeFlat) : null,
      updatedAt:
          store.updatedAt == null ? null : formatDateTime(store.updatedAt!),
    );
  }

  final String? warehouse;
  final String? deliveryFee;
  final String? updatedAt;

  bool get hasAnyRow => warehouse != null || deliveryFee != null;
}

class _QuickCompare extends StatelessWidget {
  const _QuickCompare({
    required this.current,
    required this.currentStock,
    required this.others,
  });

  final Product current;
  final int currentStock;
  final List<CatalogItem> others;

  @override
  Widget build(BuildContext context) {
    final rows = [
      CatalogItem(
        product: current,
        stock: InventoryStock(productId: current.id, stockAvailable: currentStock),
      ),
      ...others,
    ];

    return _Section(
      title: 'So sánh nhanh',
      child: Column(
        children: [
          const _CompareRow(
            name: 'Sản phẩm',
            price: 'Giá',
            isHeader: true,
          ),
          for (var i = 0; i < rows.length; i++)
            _CompareRow(
              name: rows[i].product.name,
              price: formatPrice(rows[i].product.price),
              item: rows[i],
              highlight: i == 0,
            ),
        ],
      ),
    );
  }
}

class _CompareRow extends ConsumerWidget {
  const _CompareRow({
    required this.name,
    required this.price,
    this.item,
    this.isHeader = false,
    this.highlight = false,
  });

  final String name;
  final String price;
  final CatalogItem? item;
  final bool isHeader;
  final bool highlight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    var ram = '';
    var rom = '';
    var stock = '';

    if (!isHeader && item != null) {
      final specs = ref.watch(productSpecsProvider(item!.product.id)).value;
      if (specs != null) {
        for (final spec in specs) {
          if (spec.key == 'ram') ram = spec.value;
          if (spec.key == 'rom') rom = spec.value;
        }
      }
      stock = item!.stockAvailable.toString();
    }

    final style = TextStyle(
      fontSize: 12.5,
      height: 1.4,
      fontWeight: isHeader ? FontWeight.w700 : FontWeight.w500,
      color: isHeader ? AppColors.navyPrimary : AppColors.onSurfaceVariant,
    );

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: isHeader
            ? AppColors.surfaceContainer
            : (highlight ? AppColors.surfaceLow : Colors.transparent),
        border: const Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 34,
            child: Text(
              name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: style.copyWith(
                fontWeight: FontWeight.w700,
                color: isHeader ? AppColors.navyPrimary : AppColors.onSurface,
              ),
            ),
          ),
          Expanded(
            flex: 22,
            child: Text(
              price,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: isHeader
                  ? style
                  : style.copyWith(
                      color: AppColors.flame,
                      fontWeight: FontWeight.w800,
                    ),
            ),
          ),
          for (final (flex, val) in [
            (14, ram),
            (14, rom),
            (16, stock),
          ])
            Expanded(
              flex: flex,
              child: Text(
                val.isEmpty ? '—' : val,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: style,
              ),
            ),
        ],
      ),
    );
  }
}

class _RelatedProducts extends ConsumerStatefulWidget {
  const _RelatedProducts({required this.items});

  final List<CatalogItem> items;

  @override
  ConsumerState<_RelatedProducts> createState() => _RelatedProductsState();
}

class _RelatedProductsState extends ConsumerState<_RelatedProducts> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollBy(double delta) {
    if (!_scrollController.hasClients) return;
    final maxExtent = _scrollController.position.maxScrollExtent;
    final target = (_scrollController.offset + delta).clamp(0.0, maxExtent);
    _scrollController.animateTo(
      target,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    if (items.isEmpty) return const SizedBox.shrink();

    return CustomerCard(
      radius: 16,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 20,
                decoration: BoxDecoration(
                  color: AppColors.flame,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Sản phẩm cùng nhóm',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final isMobile = constraints.maxWidth < 560;
              final columns = isMobile ? 2 : 4;
              final spacing = isMobile ? 10.0 : 13.0;
              final cardWidth =
                  (constraints.maxWidth - spacing * (columns - 1)) / columns;
              final effectiveCardWidth = cardWidth < 160 ? 160.0 : cardWidth;
              final scrollStep = (effectiveCardWidth + spacing) * 2;

              return SizedBox(
                height: isMobile ? 286 : 312,
                child: Stack(
                  children: [
                    ScrollConfiguration(
                      behavior: ScrollConfiguration.of(context).copyWith(
                        dragDevices: const {
                          PointerDeviceKind.touch,
                          PointerDeviceKind.mouse,
                          PointerDeviceKind.trackpad,
                        },
                      ),
                      child: ListView.separated(
                        controller: _scrollController,
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        itemCount: items.length,
                        separatorBuilder: (_, __) => SizedBox(width: spacing),
                        itemBuilder: (_, index) {
                          final item = items[index];
                          return ProductCard(
                            item: item,
                            width: effectiveCardWidth,
                            onTap: () => context.push(
                              '/product/${Uri.encodeComponent(item.product.id)}',
                            ),
                            onAddToCart: () => ref
                                .read(cartProvider.notifier)
                                .add(item.product.id),
                          );
                        },
                      ),
                    ),
                    Positioned(
                      left: 4,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: _DetailCarouselButton(
                          icon: Icons.chevron_left_rounded,
                          tooltip: 'Trước',
                          onPressed: () => _scrollBy(-scrollStep),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 4,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: _DetailCarouselButton(
                          icon: Icons.chevron_right_rounded,
                          tooltip: 'Tiếp',
                          onPressed: () => _scrollBy(scrollStep),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DetailCarouselButton extends StatelessWidget {
  const _DetailCarouselButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.96),
      elevation: 3,
      shadowColor: Colors.black26,
      shape: const CircleBorder(
        side: BorderSide(color: AppColors.line),
      ),
      child: SizedBox(
        width: 36,
        height: 36,
        child: IconButton(
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 36, height: 36),
          tooltip: tooltip,
          onPressed: onPressed,
          icon: Icon(icon, size: 22, color: AppColors.navyPrimary),
        ),
      ),
    );
  }
}

class _QuantityPicker extends ConsumerWidget {
  const _QuantityPicker({required this.productId, required this.max});

  final String productId;
  final int max;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quantity = ref.watch(quantityProvider(productId));
    final capped = max > 0 && quantity > max ? max : quantity;
    void setQty(int next) =>
        ref.read(quantityProvider(productId).notifier).set(next);

    Widget stepBtn(String icon, VoidCallback? onTap) => InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Text(
              icon,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: onTap == null ? AppColors.outline : AppColors.onSurface,
              ),
            ),
          ),
        );

    return Row(
      children: [
        const Text(
          'Số lượng',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: AppColors.onSurfaceVariant,
          ),
        ),
        const Spacer(),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceLow,
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              stepBtn(
                '−',
                max > 0 && capped > 1 ? () => setQty(capped - 1) : null,
              ),
              SizedBox(
                width: 38,
                child: Text(
                  '$capped',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              stepBtn(
                '+',
                max > 0 && capped < max ? () => setQty(capped + 1) : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MobileBuyBar extends ConsumerWidget {
  const _MobileBuyBar({
    required this.product,
    required this.stockAvailable,
    required this.isDesktop,
  });

  final Product product;
  final int stockAvailable;
  final bool isDesktop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (isDesktop) return const SizedBox.shrink();
    final inStock = stockAvailable > 0;

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        decoration: const BoxDecoration(
          color: AppColors.card,
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        child: Row(
          children: [
            Expanded(
              flex: 5,
              child: OutlinedButton(
                onPressed: inStock
                    ? () => _addSelectedToCart(
                          context,
                          ref,
                          product: product,
                          stockAvailable: stockAvailable,
                        )
                    : null,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.navyPrimary,
                  backgroundColor: AppColors.surfaceContainer,
                  side: BorderSide(
                    color: inStock ? AppColors.navyPrimary : AppColors.line,
                  ),
                  minimumSize: const Size(0, 44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  '🛒 Giỏ',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              flex: 7,
              child: FilledButton(
                onPressed: inStock
                    ? () => _buyNow(
                          context,
                          ref,
                          product: product,
                          stockAvailable: stockAvailable,
                        )
                    : null,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.flame,
                  minimumSize: const Size(0, 44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  'Mua ngay',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.child,
    this.title,
    this.padding = const EdgeInsets.all(16),
  });

  final String? title;
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(14),
        boxShadow: AppTokens.cardShadows,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            Row(
              children: [
                Container(
                  width: 4,
                  height: 18,
                  decoration: BoxDecoration(
                    color: AppColors.navyPrimary,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          child,
        ],
      ),
    );
  }
}

class _KeyValueRow extends StatelessWidget {
  const _KeyValueRow({
    required this.label,
    required this.value,
    this.mono = false,
  });

  final String label;
  final String value;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 38,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            flex: 62,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
                fontFamily: mono ? 'monospace' : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
