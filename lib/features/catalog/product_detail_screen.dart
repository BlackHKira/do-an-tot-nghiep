import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/markdown.dart';
import '../../core/theme.dart';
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

/// Ngưỡng bố cục 2 cột — khớp breakpoint web của CustomerShell (900px).
const _kDesktopBreakpoint = 900.0;

/// Tên danh mục theo id — trả null nếu danh mục chưa tải xong.
String? _categoryName(List<Category> categories, String categoryId) {
  for (final category in categories) {
    if (category.id == categoryId) return category.name;
  }
  return null;
}

class ProductDetailScreen extends ConsumerWidget {
  const ProductDetailScreen({required this.productId, super.key});

  final String productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final product = ref.watch(productProvider(productId));
    final stock = ref.watch(productStockProvider(productId));
    final isDesktop = MediaQuery.sizeOf(context).width >= _kDesktopBreakpoint;

    // Thanh mua dựng ngoài `when` để lấy đúng model sản phẩm đang hiện —
    // biến trong nhánh `data:` chỉ sống trong nhánh đó nên không dùng ở
    // `bottomNavigationBar:` được.
    final current = product.value;
    final stockAvailable = stock.value?.stockAvailable ?? 0;

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: product.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _MessageState(
          title: 'Không tải được sản phẩm',
          detail: '$error',
          actionLabel: 'Thử lại',
          onAction: () => ref.invalidate(productProvider(productId)),
        ),
        data: (item) {
          if (item == null) {
            return _MessageState(
              title: 'Không tìm thấy sản phẩm',
              detail: 'Sản phẩm có thể đã bị gỡ khỏi cửa hàng.',
              actionLabel: 'Về trang chủ',
              onAction: () => context.go('/'),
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
    final categories = ref.watch(categoriesProvider).value ?? const <Category>[];
    final categoryName = _categoryName(categories, product.categoryId);

    // Sản phẩm cùng nhóm đi qua listener riêng giới hạn số doc — không quét
    // lại toàn catalog, vì mỗi sản phẩm mang ảnh base64 ~54 KB. Lỗi ở đây
    // chỉ làm mất khối gợi ý, không được làm hỏng cả màn chi tiết nên bỏ
    // trống thay vì ném ra.
    final relatedAsync = ref.watch(
      relatedProductsProvider((
        categoryId: product.categoryId,
        excludeId: product.id,
        limit: 5,
      )),
    );
    final related = relatedAsync.value ?? const <CatalogItem>[];

    final productImages = product.images.isNotEmpty
        ? product.images
        : (product.imageData != null && product.imageData!.trim().isNotEmpty
            ? <String>[product.imageData!]
            : const <String>[]);

    final gallery = productImages.isNotEmpty
        ? productImages
            .map(
              (img) => _GalleryImage(
                product: product,
                customImageData: img,
                cacheWidth: 800,
              ),
            )
            .toList()
        : [
            _GalleryImage(product: product, cacheWidth: 800),
            ...related
                .take(4)
                .map((i) => _GalleryImage(product: i.product, cacheWidth: 200)),
          ];

    final galleryWidget = _Gallery(
      gallery: gallery,
      onAddToCart: () => _quickAddToCart(context, ref),
      inStock: stockAvailable > 0,
    );

    final info = _ProductInfo(
      product: product,
      specs: specs.value ?? const <ProductSpec>[],
      stockAvailable: stockAvailable,
    );

    return ListView(
      // `bottom: 0` vì `WebFooter` là con cuối cùng — chừa padding sẽ để
      // lộ nền xám của trang bên dưới nền footer tối.
      padding: const EdgeInsets.only(top: 14),
      children: [
        _Breadcrumb(
          categoryId: product.categoryId,
          categoryName: categoryName,
          productName: product.name,
        ),
        if (isDesktop)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // minmax(0,1fr) của prototype: cột trái co được, không tràn.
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
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Column(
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
                    Expanded(
                      child: _RelatedProducts(items: related),
                    ),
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
        // Mobile cũng có footer — xem `home_screen.dart` để biết lý do bỏ
        // chặn `isDesktop`.
        const WebFooter(),
      ],
    );
  }

  /// Nút tròn 🛒 trên ảnh — thêm nhanh **1 đơn vị**, không qua bộ chọn số
  /// lượng như nút "Thêm giỏ" trong panel.
  ///
  /// Không đọc `quantityProvider`: đó là lựa chọn của khách ở panel, còn ở đây
  /// một cú bấm phải ra một sản phẩm. Vẫn chặn theo tồn (NFR-04) vì giỏ có
  /// thể đã chứa sản phẩm này từ lần thêm trước, và tồn realtime có thể tụt
  /// sau lúc khách đang xem.
  void _quickAddToCart(BuildContext context, WidgetRef ref) {
    final cart = ref.read(cartProvider);
    final inCart = cart[product.id] ?? 0;
    if (stockAvailable > 0 && inCart >= stockAvailable) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Trong giỏ đã đủ số lượng tồn của sản phẩm này.'),
            duration: Duration(seconds: 2),
          ),
        );
      return;
    }

    ref.read(cartProvider.notifier).add(product.id);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Đã thêm ${product.name} vào giỏ'),
          duration: const Duration(seconds: 2),
        ),
      );
  }
}

/// Breadcrumb: Trang chủ › Danh mục › Tên sản phẩm (prototype CW.pd).
/// `?cat=` nhận **categoryId** — khớp `home_screen.dart` và `CategoryScreen`.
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        children: [
          InkWell(
            onTap: () => context.go('/'),
            child: const Text(
              '🏠 Trang chủ',
              style: TextStyle(
                fontSize: 13.5,
                color: AppColors.brand600,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
          const Text('›', style: TextStyle(fontSize: 13.5, color: AppColors.ink4)),
          InkWell(
            onTap: () => context.go(
              categoryId.isEmpty
                  ? '/category'
                  : '/category?cat=${Uri.encodeQueryComponent(categoryId)}',
            ),
            child: Text(
              categoryName ?? 'Danh mục',
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.brand600,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
          const Text('›', style: TextStyle(fontSize: 13.5, color: AppColors.ink4)),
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

/// Ảnh vuông 1:1 + chip "Chính hãng" + nút thêm giỏ.
///
/// Nút ♡ yêu thích đã bỏ: không có mục nào trong FR-01…FR-20 đòi tính năng
/// lưu sản phẩm yêu thích, nên dựng thêm sẽ là nút giả trong báo cáo.
class _Gallery extends StatefulWidget {
  const _Gallery({
    required this.gallery,
    required this.onAddToCart,
    required this.inStock,
  });

  final List<Widget> gallery;
  final VoidCallback onAddToCart;

  /// Hết hàng thì nút tròn xám và không bấm được.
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
                const Positioned(
                  top: 11,
                  left: 11,
                  child: _Chip(text: 'Chính hãng', bg: AppColors.brand100,
                      fg: AppColors.brand700),
                ),
                Positioned(
                  bottom: 11,
                  right: 11,
                  child: _RoundIconButton(
                    icon: '🛒',
                    tooltip: 'Thêm vào giỏ',
                    onTap: widget.inStock ? widget.onAddToCart : null,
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
                          color: i == safeIndex ? AppColors.brand600 : AppColors.line,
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

/// Một ô ảnh trong gallery chi tiết sản phẩm.
class _GalleryImage extends StatelessWidget {
  const _GalleryImage({
    required this.product,
    this.customImageData,
    this.cacheWidth = 800,
  });

  final Product product;
  final String? customImageData;
  final int cacheWidth;

  @override
  Widget build(BuildContext context) {
    return ProductImage(
      product: product,
      customImageData: customImageData,
      cacheWidth: cacheWidth,
    );
  }
}

/// Cột thông tin: giá → tên → tồn kho → bảng thông số kỹ thuật → mô tả →
/// chính sách cửa hàng.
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
    final settings = ref.watch(storeSettingsProvider).value;
    final policy = _StorePolicy.fromSettings(settings);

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
        _SpecTable(specs: specs),
        // Mô tả và chính sách là hai khối theo prototype, nhưng bỏ trống
        // hoàn toàn khi không có dữ liệu thật để điền — không dựng dòng trống
        // chỉ để giống bản mockup.
        if (product.description != null &&
            product.description!.trim().isNotEmpty) ...[
          const SizedBox(height: 11),
          _Description(markdown: product.description!),
        ],
        if (policy.hasAnyRow) ...[
          const SizedBox(height: 11),
          _PolicySection(policy: policy),
        ],
      ],
    );
  }
}

/// Khối mô tả sản phẩm — Markdown do seller nhập, sanitize trước khi render
/// (rule nghiệp vụ của chính UC-03, đề tài §8.4.3).
class _Description extends StatelessWidget {
  const _Description({required this.markdown});

  final String markdown;

  @override
  Widget build(BuildContext context) {
    return _Section(
      title: 'Mô tả',
      child: MarkdownBody(
        data: sanitizeMarkdown(markdown),
        softLineBreak: true,
        selectable: true,
        styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
          p: const TextStyle(
            fontSize: 13.5,
            height: 1.55,
            color: AppColors.ink2,
          ),
          tableBorder: TableBorder.all(color: AppColors.line2),
        ),
      ),
    );
  }
}

/// Khối chính sách — chỉ những dòng có dữ liệu thật từ `settings/store`
/// (CW.pd "Khuyến mãi & bảo hành" / CM.pd "Khuyến mãi" + "Chính sách").
class _PolicySection extends StatelessWidget {
  const _PolicySection({required this.policy});

  final _StorePolicy policy;

  @override
  Widget build(BuildContext context) {
    return _Section(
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
    );
  }
}

/// Các dòng chính sách đọc được từ `settings/store`. `settings/store` không có
/// Rules validate nên doc có thể chỉnh tay qua Console — chỉ nhận trường nào
/// đọc được giá trị thật, còn lại để null và bỏ luôn dòng đó.
class _StorePolicy {
  const _StorePolicy({this.warehouse, this.deliveryFee, this.updatedAt});

  factory _StorePolicy.fromSettings(StoreSettings? store) {
    if (store == null) return const _StorePolicy();

    return _StorePolicy(
      warehouse: store.hasWarehouse ? store.address : null,
      deliveryFee: store.deliveryFeeFlat > 0
          ? formatPrice(store.deliveryFeeFlat)
          : null,
      updatedAt: store.updatedAt == null
          ? null
          : formatDateTime(store.updatedAt!),
    );
  }

  final String? warehouse;
  final String? deliveryFee;
  final String? updatedAt;

  /// Còn dòng nào cho khối chính sách không. `updatedAt` hiện ở panel phải
  /// của bản web nên không tính vào đây.
  bool get hasAnyRow => warehouse != null || deliveryFee != null;
}

/// Bảng thông số kỹ thuật từ subcollection `products/{id}/specs`.
/// Web prototype đặt bảng này cạnh ảnh, mobile đặt dưới — cùng một widget.
class _SpecTable extends StatelessWidget {
  const _SpecTable({required this.specs});

  final List<ProductSpec> specs;

  @override
  Widget build(BuildContext context) {
    return _Section(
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
                for (final spec in specs) _KeyValueRow(
                  label: specKeyLabels[spec.key] ?? spec.key,
                  value: spec.value,
                  labelWidth: 0.38,
                ),
              ],
            ),
    );
  }
}

/// Bảng so sánh nhanh với 3 sản phẩm cùng nhóm (chỉ có ở bản web).
/// Cột RAM/Bộ nhớ đọc từ `specs` của từng sản phẩm — tốn 3 read thêm mỗi lần
/// mở màn, chấp nhận được vì giới hạn cứng 3 sản phẩm.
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
        stock: InventoryStock(
          productId: current.id,
          stockAvailable: currentStock,
        ),
      ),
      ...others,
    ];

    return _Section(
      title: 'So sánh nhanh',
      child: Column(
        children: [
          const _CompareRow(
            cells: ['Sản phẩm', 'Giá', 'RAM', 'Bộ nhớ', 'Tồn'],
            isHeader: true,
          ),
          for (final item in rows)
            _CompareRow(cells: [
              item.product.name,
              formatPrice(item.product.price),
              '',
              '',
              '',
            ], item: item),
        ],
      ),
    );
  }
}

/// Một dòng của bảng so sánh — ô RAM/Bộ nhớ/Tồn tự điền trong build.
class _CompareRow extends ConsumerWidget {
  const _CompareRow({required this.cells, this.item, this.isHeader = false});

  final List<String> cells;
  final CatalogItem? item;
  final bool isHeader;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    String ram = '';
    String rom = '';
    String stock = '';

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
              cells[0],
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: style.copyWith(
                fontWeight:
                    isHeader ? FontWeight.w700 : FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            flex: 20,
            child: Text(
              cells[1],
              style: isHeader
                  ? style
                  : style.copyWith(
                      color: AppColors.errDark,
                      fontWeight: FontWeight.w700,
                    ),
            ),
          ),
          Expanded(
            flex: 15,
            child: Text(ram.isEmpty ? '—' : ram, style: style),
          ),
          Expanded(
            flex: 15,
            child: Text(rom.isEmpty ? '—' : rom, style: style),
          ),
          Expanded(
            flex: 16,
            child: Text(
              stock.isEmpty ? '—' : stock,
              style: style,
            ),
          ),
        ],
      ),
    );
  }
}

/// Lưới "Sản phẩm cùng nhóm" (prototype CW.pd / CM.pd).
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
        builder: (context, constraints) {
          final columns = constraints.maxWidth < 560 ? 2 : 5;
          final cardWidth = (constraints.maxWidth - 13 * (columns - 1)) / columns;
          return Wrap(
            spacing: 13,
            runSpacing: 13,
            children: [
              for (final item in items)
                // `ProductCard` có `Expanded` cho ảnh nên bắt buộc chiều cao
                // hữu hạn. `Wrap` cho con chiều cao vô hạn → RenderFlex assert
                // "children have non-zero flex but incoming height constraints
                // are unbounded", làm sập màn chi tiết. Dải carousel trang
                // chủ đã bọc `SizedBox(height: 300)` từ trước, ở đây thì
                // quên nên lỗi mới lộ khi bấm vào một sản phẩm.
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

/// Thêm số lượng đang chọn ở bộ chọn vào giỏ — dùng chung cho nút trong
/// panel phải (web) và thanh dính đáy (mobile) để hai bề mặt không lệch.
///
/// Chặn trần theo tồn kho đang hiển thị: tồn realtime có thể tụt sau lúc
/// khách chọn, nên giá trị trong `quantityProvider` có thể vượt tồn
/// (bộ chọn chỉ chặn ở tầng hiển thị). Không chặn ở đây thì giỏ nhận số
/// lượng vượt tồn — vi phạm NFR-04.
void _addSelectedToCart(
  BuildContext context,
  WidgetRef ref, {
  required Product product,
  required int stockAvailable,
}) {
  final requested = ref.read(quantityProvider(product.id));
  final quantity = stockAvailable > 0 && requested > stockAvailable
      ? stockAvailable
      : requested;
  ref.read(cartProvider.notifier).setQuantity(product.id, quantity);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text('Đã thêm $quantity × ${product.name} vào giỏ'),
        duration: const Duration(seconds: 2),
      ),
    );
}

/// Panel dính bên phải: SKU, danh mục, chọn số lượng, Thêm giỏ / Mua ngay.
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
    final policy = _StorePolicy.fromSettings(
      ref.watch(storeSettingsProvider).value,
    );

    return _Section(
      title: null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _KeyValueRow(label: 'SKU', value: product.sku, mono: true),
          _KeyValueRow(label: 'Danh mục', value: categoryName ?? '—'),
          // CW.pd đặt Kho / Xuất xứ / Cập nhật ở panel phải. "Xuất xứ" không
          // có trường nào trong `settings/store` lẫn `products` nên bỏ hẳn
          // dòng đó chứ không hiện ô trống.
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
                  onPressed: stockAvailable > 0
                      ? () => _addSelectedToCart(
                            context,
                            ref,
                            product: product,
                            stockAvailable: stockAvailable,
                          )
                      : null,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.brand600,
                    minimumSize: const Size(0, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(AppTokens.radiusSmall),
                    ),
                  ),
                  child: const Text(
                    '🛒 Thêm giỏ',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: stockAvailable > 0
                      ? () {
                          _addSelectedToCart(
                            context,
                            ref,
                            product: product,
                            stockAvailable: stockAvailable,
                          );
                          context.push('/checkout');
                        }
                      : null,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(AppTokens.radiusSmall),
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

/// Bộ chọn số lượng (prototype §5.4 yêu cầu) — trần theo tồn kho đang hiển thị.
class _QuantityPicker extends ConsumerWidget {
  const _QuantityPicker({required this.productId, required this.max});

  final String productId;
  final int max;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quantity = ref.watch(quantityProvider(productId));
    // Tồn kho realtime có thể giảm dưới số lượng đang chọn — hiển thị lại tồn
    // thay vì cho thêm vượt.
    final capped = max > 0 && quantity > max ? max : quantity;

    return Row(
      children: [
        const Text(
          'Số lượng',
          style: TextStyle(fontSize: 13.5, color: AppColors.ink3),
        ),
        const Spacer(),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.line2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _StepButton(
                icon: '−',
                onPressed: max > 0 && capped > 1
                    ? () => _change(ref, capped - 1)
                    : null,
              ),
              SizedBox(
                width: 38,
                child: Text(
                  '$capped',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _StepButton(
                icon: '+',
                onPressed: max > 0 && capped < max
                    ? () => _change(ref, capped + 1)
                    : null,
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _change(WidgetRef ref, int next) {
    ref.read(quantityProvider(productId).notifier).set(next);
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.onPressed});

  final String icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        child: Text(
          icon,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: onPressed == null ? AppColors.ink4 : AppColors.ink1,
          ),
        ),
      ),
    );
  }
}

/// Thanh mua dính đáy ở mobile (prototype CM.pd `.pop`) — web đã có nút trong
/// panel phải nên không hiện.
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
            // Tỉ lệ 5:7 (= 1 : 1.4) theo prototype mobile `20-customer-mobile.js`
            // dòng 207. Trước đây là 1:7 nên nút giỏ chỉ còn ~45px ở khung
            // 400px, chữ "🛒 Giỏ" vỡ thành cột dọc một chữ mỗi dòng.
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
                  foregroundColor: AppColors.brand600,
                  minimumSize: const Size(0, 44),
                ),
                child: const Text(
                  '🛒 Giỏ',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              flex: 7,
              child: FilledButton(
                onPressed: inStock
                    ? () {
                        _addSelectedToCart(
                          context,
                          ref,
                          product: product,
                          stockAvailable: stockAvailable,
                        );
                        context.push('/checkout');
                      }
                    : null,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 44),
                ),
                child: const Text(
                  'Mua ngay',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Khung tiêu đề + nội dung dùng chung cho các khối của màn chi tiết.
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

/// Dòng nhãn/giá trị — dùng cho bảng thông số và panel thông tin.
class _KeyValueRow extends StatelessWidget {
  const _KeyValueRow({
    required this.label,
    required this.value,
    this.labelWidth = 0.38,
    this.mono = false,
  });

  final String label;
  final String value;
  final double labelWidth;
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
            flex: (labelWidth * 100).round(),
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: AppColors.ink3),
            ),
          ),
          Expanded(
            flex: ((1 - labelWidth) * 100).round(),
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

class _Chip extends StatelessWidget {
  const _Chip({required this.text, required this.bg, required this.fg});

  final String text;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final String icon;
  final String tooltip;

  /// Null thì nút xám và không bấm được — dùng khi hết hàng.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: enabled ? Colors.white : const Color(0xFFE2E8F0),
        shape: CircleBorder(
          side: BorderSide(
            color: enabled ? AppColors.line : AppColors.line2,
          ),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(9),
            child: Text(
              icon,
              style: TextStyle(
                fontSize: 16,
                color: enabled ? null : AppColors.ink4,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Trạng thái rỗng / lỗi — nút quay lại để khách không bị kẹt.
class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.title,
    required this.detail,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String detail;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('📦', style: TextStyle(fontSize: 54)),
            const SizedBox(height: 13),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.ink1,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              detail,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13.5, color: AppColors.ink3),
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: onAction,
              style: FilledButton.styleFrom(
                minimumSize: const Size(200, 46),
              ),
              child: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }
}