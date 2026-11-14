// lib/features/catalog/product_detail_screen.dart
// Màn hình Chi tiết sản phẩm — thư viện ảnh, thông số, mô tả Markdown, so sánh nhanh & mua hàng.

import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/markdown.dart';
import '../../core/theme.dart';
import '../../core/widgets/app_ui_components.dart';
import '../../models/catalog_item.dart';
import '../../models/category.dart';
import '../../models/inventory_stock.dart';
import '../../models/product.dart';
import '../../models/product_spec.dart';
import '../../models/store_settings.dart';
import '../cart/cart_controller.dart';
import '../shell/web_footer.dart';
import 'catalog_providers.dart';
import 'widgets/product_card.dart';

const _kDesktopBreakpoint = 900.0;

String? _categoryName(List<Category> categories, String categoryId) {
  for (final c in categories) {
    if (c.id == categoryId) return c.name;
  }
  return null;
}

void _addSelectedToCart(
  BuildContext context,
  WidgetRef ref, {
  required Product product,
  required int stockAvailable,
}) {
  final requested = ref.read(quantityProvider(product.id));
  final quantity =
      stockAvailable > 0 && requested > stockAvailable ? stockAvailable : requested;
  ref.read(cartProvider.notifier).setQuantity(product.id, quantity);
  AppFeedback.showSnackBar(
    context,
    'Đã thêm $quantity × ${product.name} vào giỏ',
    duration: const Duration(seconds: 2),
  );
}

void _buyNow(
  BuildContext context,
  WidgetRef ref, {
  required Product product,
  required int stockAvailable,
}) {
  _addSelectedToCart(context, ref,
      product: product, stockAvailable: stockAvailable);
  context.push('/checkout');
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
      backgroundColor: AppColors.bg,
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
              limit: 5,
            )))
            .value ??
        const <CatalogItem>[];

    final productImages = product.images.isNotEmpty
        ? product.images
        : (product.imageData != null && product.imageData!.trim().isNotEmpty
            ? <String>[product.imageData!]
            : const <String>[]);

    final gallery = productImages.isNotEmpty
        ? [
            for (final img in productImages)
              ProductImage(product: product, customImageData: img, cacheWidth: 800),
          ]
        : [
            ProductImage(product: product, cacheWidth: 800),
            for (final item in related.take(4))
              ProductImage(product: item.product, cacheWidth: 200),
          ];

    final galleryWidget = _Gallery(
      gallery: gallery,
      inStock: stockAvailable > 0,
      onAddToCart: () => _quickAddToCart(context, ref),
    );
    final info = _ProductInfo(
      product: product,
      specs: specs.value ?? const <ProductSpec>[],
      stockAvailable: stockAvailable,
    );

    return ListView(
      padding: const EdgeInsets.only(top: 14),
      children: [
        _Breadcrumb(
          categoryId: product.categoryId,
          categoryName: categoryName,
          productName: product.name,
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: isDesktop ? 24 : 14),
          child: isDesktop
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 100,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          galleryWidget,
                          const SizedBox(height: 13),
                          _QuickCompare(
                            current: product,
                            currentStock: stockAvailable,
                            others: related.take(3).toList(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 26),
                    Expanded(flex: 115, child: info),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    galleryWidget,
                    const SizedBox(height: 4),
                    info,
                  ],
                ),
        ),
        const SizedBox(height: 22),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: isDesktop ? 24 : 14),
          child: isDesktop
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _RelatedProducts(items: related)),
                    const SizedBox(width: 20),
                    SizedBox(
                      width: 296,
                      child: _BuyPanel(
                        product: product,
                        categoryName: categoryName,
                        stockAvailable: stockAvailable,
                      ),
                    ),
                  ],
                )
              : _RelatedProducts(items: related.take(4).toList()),
        ),
        const WebFooter(),
      ],
    );
  }

  void _quickAddToCart(BuildContext context, WidgetRef ref) {
    final inCart = ref.read(cartProvider)[product.id] ?? 0;
    if (stockAvailable > 0 && inCart >= stockAvailable) {
      AppFeedback.showSnackBar(
        context,
        'Trong giỏ đã đủ số lượng tồn của sản phẩm này.',
        duration: const Duration(seconds: 2),
      );
      return;
    }
    ref.read(cartProvider.notifier).add(product.id);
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
  });

  final String categoryId;
  final String? categoryName;
  final String productName;

  @override
  Widget build(BuildContext context) {
    const linkStyle = TextStyle(
      fontSize: 13.5,
      color: AppColors.brand600,
      decoration: TextDecoration.underline,
    );
    const sep =
        Text('›', style: TextStyle(fontSize: 13.5, color: AppColors.ink4));

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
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
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.ink1,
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
  });

  final List<Widget> gallery;
  final VoidCallback onAddToCart;
  final bool inStock;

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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(AppTokens.radiusMedium),
          ),
          clipBehavior: Clip.antiAlias,
          child: AspectRatio(
            aspectRatio: 1,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (widget.gallery.isNotEmpty) widget.gallery[safeIndex],
                Positioned(
                  top: 11,
                  left: 11,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.brand100,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'Chính hãng',
                      style: TextStyle(
                        color: AppColors.brand700,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 11,
                  right: 11,
                  child: Tooltip(
                    message: 'Thêm vào giỏ',
                    child: Material(
                      color: widget.inStock ? Colors.white : AppColors.line,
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
                          padding: const EdgeInsets.all(9),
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
          const SizedBox(height: 9),
          Row(
            children: [
              for (var i = 0; i < widget.gallery.length && i < 4; i++) ...[
                if (i > 0) const SizedBox(width: 9),
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _selectedIndex = i),
                    borderRadius: BorderRadius.circular(9),
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        border: Border.all(
                          color: i == safeIndex
                              ? AppColors.brand600
                              : AppColors.line,
                          width: i == safeIndex ? 1.5 : 1,
                        ),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: AspectRatio(aspectRatio: 1, child: widget.gallery[i]),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _ProductInfo extends ConsumerWidget {
  const _ProductInfo({
    required this.product,
    required this.specs,
    required this.stockAvailable,
  });

  final Product product;
  final List<ProductSpec> specs;
  final int stockAvailable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final policy =
        _StorePolicy.fromSettings(ref.watch(storeSettingsProvider).value);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          formatPrice(product.price),
          style: const TextStyle(
            fontSize: 33,
            fontWeight: FontWeight.w800,
            color: AppColors.errDark,
            letterSpacing: -1,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          product.name,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: AppColors.ink1,
            letterSpacing: -0.4,
            height: 1.3,
          ),
        ),
        const SizedBox(height: 11),
        Row(
          children: [
            StockChip(stockAvailable: stockAvailable),
            const SizedBox(width: 9),
            Text(
              '$stockAvailable sản phẩm',
              style: const TextStyle(fontSize: 12.5, color: AppColors.ink3),
            ),
          ],
        ),
        const SizedBox(height: 15),
        _Section(
          title: 'Thông số kỹ thuật',
          child: specs.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    'Sản phẩm chưa có thông số.',
                    style: TextStyle(fontSize: 13.5, color: AppColors.ink3),
                  ),
                )
              : Column(
                  children: [
                    for (final spec in specs)
                      _KeyValueRow(
                        label: specKeyLabels[spec.key] ?? spec.key,
                        value: spec.value,
                      ),
                  ],
                ),
        ),
        if (product.description != null &&
            product.description!.trim().isNotEmpty) ...[
          const SizedBox(height: 11),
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
                  height: 1.55,
                  color: AppColors.ink2,
                ),
                tableBorder: TableBorder.all(color: AppColors.line2),
              ),
            ),
          ),
        ],
        if (policy.hasAnyRow) ...[
          const SizedBox(height: 11),
          _Section(
            title: 'Chính sách',
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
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
          for (final item in rows)
            _CompareRow(
              name: item.product.name,
              price: formatPrice(item.product.price),
              item: item,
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
  });

  final String name;
  final String price;
  final CatalogItem? item;
  final bool isHeader;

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
      fontSize: 13,
      height: 1.45,
      fontWeight: isHeader ? FontWeight.w700 : FontWeight.w400,
      color: isHeader ? AppColors.ink1 : AppColors.ink2,
    );

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.line)),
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
              style: style.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          Expanded(
            flex: 20,
            child: Text(
              price,
              style: isHeader
                  ? style
                  : style.copyWith(
                      color: AppColors.errDark, fontWeight: FontWeight.w700),
            ),
          ),
          for (final (flex, val) in [
            (15, ram),
            (15, rom),
            (16, stock),
          ])
            Expanded(
              flex: flex,
              child: Text(val.isEmpty ? '—' : val, style: style),
            ),
        ],
      ),
    );
  }
}

class _RelatedProducts extends ConsumerWidget {
  const _RelatedProducts({required this.items});

  final List<CatalogItem> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (items.isEmpty) return const SizedBox.shrink();

    return _Section(
      title: 'Sản phẩm cùng nhóm',
      padding: EdgeInsets.zero,
      child: LayoutBuilder(
        builder: (_, constraints) {
          final columns = constraints.maxWidth < 560 ? 2 : 5;
          final cardWidth =
              (constraints.maxWidth - 13 * (columns - 1)) / columns;
          return Wrap(
            spacing: 13,
            runSpacing: 13,
            children: [
              for (final item in items)
                SizedBox(
                  height: 300,
                  child: ProductCard(
                    item: item,
                    width: cardWidth < 160 ? 160 : cardWidth,
                    onTap: () => context.push(
                      '/product/${Uri.encodeComponent(item.product.id)}',
                    ),
                    onAddToCart: () =>
                        ref.read(cartProvider.notifier).add(item.product.id),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _BuyPanel extends ConsumerWidget {
  const _BuyPanel({
    required this.product,
    required this.categoryName,
    required this.stockAvailable,
  });

  final Product product;
  final String? categoryName;
  final int stockAvailable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final policy =
        _StorePolicy.fromSettings(ref.watch(storeSettingsProvider).value);
    final inStock = stockAvailable > 0;

    return _Section(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _KeyValueRow(label: 'SKU', value: product.sku, mono: true),
          _KeyValueRow(label: 'Danh mục', value: categoryName ?? '—'),
          if (policy.warehouse != null)
            _KeyValueRow(label: 'Kho', value: policy.warehouse!),
          if (policy.updatedAt != null)
            _KeyValueRow(label: 'Cập nhật', value: policy.updatedAt!),
          const SizedBox(height: 4),
          _QuantityPicker(productId: product.id, max: stockAvailable),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: inStock
                      ? () => _addSelectedToCart(context, ref,
                          product: product, stockAvailable: stockAvailable)
                      : null,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.brand600,
                    minimumSize: const Size(0, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTokens.radiusSmall),
                    ),
                  ),
                  child: const Text('🛒 Thêm giỏ',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: inStock
                      ? () => _buyNow(context, ref,
                          product: product, stockAvailable: stockAvailable)
                      : null,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTokens.radiusSmall),
                    ),
                  ),
                  child: const Text('Mua ngay'),
                ),
              ),
            ],
          ),
        ],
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
    void setQty(int next) => ref.read(quantityProvider(productId).notifier).set(next);

    Widget stepBtn(String icon, VoidCallback? onTap) => InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            child: Text(
              icon,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: onTap == null ? AppColors.ink4 : AppColors.ink1,
              ),
            ),
          ),
        );

    return Row(
      children: [
        const Text('Số lượng',
            style: TextStyle(fontSize: 13.5, color: AppColors.ink3)),
        const Spacer(),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.line2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              stepBtn('−', max > 0 && capped > 1 ? () => setQty(capped - 1) : null),
              SizedBox(
                width: 38,
                child: Text(
                  '$capped',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
              stepBtn('+', max > 0 && capped < max ? () => setQty(capped + 1) : null),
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
                    ? () => _addSelectedToCart(context, ref,
                        product: product, stockAvailable: stockAvailable)
                    : null,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.brand600,
                  minimumSize: const Size(0, 44),
                ),
                child: const Text('🛒 Giỏ',
                    maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              flex: 7,
              child: FilledButton(
                onPressed: inStock
                    ? () => _buyNow(context, ref,
                        product: product, stockAvailable: stockAvailable)
                    : null,
                style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                child: const Text('Mua ngay',
                    maxLines: 1, overflow: TextOverflow.ellipsis),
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
    this.padding = const EdgeInsets.all(14),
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
        borderRadius: BorderRadius.circular(AppTokens.radiusMedium),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            Text(
              title!,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.ink1,
              ),
            ),
            const SizedBox(height: 11),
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
            child: Text(label,
                style: const TextStyle(fontSize: 13, color: AppColors.ink3)),
          ),
          Expanded(
            flex: 62,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.ink1,
                fontFamily: mono ? 'monospace' : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
