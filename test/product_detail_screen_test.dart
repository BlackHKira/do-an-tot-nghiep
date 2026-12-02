import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:do_an_tot_nghiem/core/firebase_providers.dart';
import 'package:do_an_tot_nghiem/features/cart/cart_controller.dart';
import 'package:do_an_tot_nghiem/features/catalog/catalog_providers.dart';
import 'package:do_an_tot_nghiem/features/catalog/product_detail_screen.dart';
import 'package:do_an_tot_nghiem/models/catalog_item.dart';
import 'package:do_an_tot_nghiem/models/category.dart';
import 'package:do_an_tot_nghiem/models/inventory_stock.dart';
import 'package:do_an_tot_nghiem/models/product.dart';
import 'package:do_an_tot_nghiem/models/product_review.dart';
import 'package:do_an_tot_nghiem/models/product_spec.dart';
import 'package:do_an_tot_nghiem/models/store_settings.dart';

const _productId = 'p1';

final _product = Product(
  id: _productId,
  name: 'iPhone 15 Pro Max',
  sku: 'IP15PM-256',
  price: 29990000,
  categoryId: 'dien-thoai',
  isAvailable: true,
);

final _category = Category(id: 'dien-thoai', name: 'Điện thoại', sortOrder: 1);

/// Bọc màn chi tiết trong ProviderScope + GoRouter, ghi lại URI mỗi lần
/// điều hướng để kiểm tra breadcrumb gửi đúng tham số.
Future<List<Uri>> pumpScreen(
  WidgetTester tester, {
  required int stockAvailable,
  List<ProductSpec> specs = const [],
  List<CatalogItem> related = const [],
  String? description,
  Map<String, dynamic>? storeData,
  bool desktop = true,
  Size? size,
}) async {
  final navigations = <Uri>[];
  final router = GoRouter(
    initialLocation: '/product/$_productId',
    routes: [
      GoRoute(
        path: '/product/:productId',
        builder: (context, state) => const ProductDetailScreen(productId: _productId),
      ),
      GoRoute(
        path: '/category',
        builder: (context, state) {
          navigations.add(state.uri);
          return const Scaffold(body: Text('Danh mục'));
        },
      ),
      GoRoute(
        path: '/checkout',
        builder: (context, state) {
          navigations.add(state.uri);
          return const Scaffold(body: Text('Thanh toán'));
        },
      ),
    ],
  );
  addTearDown(router.dispose);

  // Mặc định surface của test là 800px — dưới ngưỡng 900 nên chỉ dựng bố cục
  // mobile, thiếu panel phải. Ép khung desktop để thấy đủ các khối. `size`
  // để dựng đúng bề rộng điện thoại khi cần kiểm tra bố cục hẹp.
  tester.view.physicalSize =
      size ?? Size(desktop ? 1400 : 800, desktop ? 1000 : 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        productProvider.overrideWith(
          (ref, id) async => Product(
            id: _product.id,
            name: _product.name,
            sku: _product.sku,
            price: _product.price,
            categoryId: _product.categoryId,
            isAvailable: _product.isAvailable,
            description: description,
          ),
        ),
        productSpecsProvider.overrideWith((ref, id) async => specs),
        productReviewsProvider.overrideWith(
          (ref, id) => Stream.value(const <ProductReview>[]),
        ),
        authStateProvider.overrideWith((ref) => Stream<User?>.value(null)),
        productStockProvider.overrideWith(
          (ref, id) => Stream.value(
            InventoryStock(
              productId: id,
              stockOnHand: stockAvailable,
              stockAvailable: stockAvailable,
            ),
          ),
        ),
        categoriesProvider.overrideWith(
          (ref) => Stream.value([_category]),
        ),
        categoryShowcaseStreamProvider.overrideWith(
          (ref, args) => Stream.value(
            args.categoryId == _product.categoryId
                ? [
                    for (final item in related)
                      if (item.product.id != args.excludeId) item.product,
                  ]
                : const <Product>[],
          ),
        ),
        storeSettingsProvider.overrideWith(
          (ref) => Stream.value(
            storeData == null
                ? null
                : StoreSettings.fromFirestore(storeData),
          ),
        ),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return navigations;
}

void main() {
  group('ProductDetailScreen', () {
    testWidgets('hiện tên, giá định dạng và bảng thông số', (tester) async {
      await pumpScreen(
        tester,
        stockAvailable: 4,
        specs: const [
          ProductSpec(key: 'ram', value: '8 GB'),
          ProductSpec(key: 'rom', value: '256 GB'),
        ],
      );

      // Tên sản phẩm có ở breadcrumb, tiêu đề và bảng so sánh.
      expect(find.text('iPhone 15 Pro Max'), findsWidgets);
      // Giá ở cả tiêu đề lẫn cột Giá của bảng so sánh nhanh.
      expect(find.text('29.990.000₫'), findsWidgets);
      // Nhãn tiếng Việt lấy từ specKeyLabels, không phải khoá Firestore.
      expect(find.text('RAM'), findsWidgets);
      expect(find.text('Bộ nhớ trong'), findsOneWidget);
      expect(find.text('8 GB'), findsWidgets);
    });

    testWidgets('breadcrumb gửi categoryId chứ không phải tên danh mục',
        (tester) async {
      final navigations = await pumpScreen(tester, stockAvailable: 4);

      // Chỉ breadcrumb bọc tên danh mục trong InkWell — panel phải hiện nó ở
      // dạng dòng nhãn/giá trị nên `find.text` sẽ khớp 2 chỗ.
      await tester.tap(find.widgetWithText(InkWell, 'Điện thoại'));
      await tester.pumpAndSettle();

      expect(navigations, hasLength(1));
      expect(
        navigations.single.queryParameters['cat'],
        'dien-thoai',
        reason: '?cat= phải là categoryId — CategoryScreen lọc theo id',
      );
    });

    testWidgets('thêm giỏ chặn số lượng vượt tồn kho', (tester) async {
      await pumpScreen(tester, stockAvailable: 2);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(ProductDetailScreen)),
      );
      // Tồn realtime tụt sau lúc khách chọn — giá trị chọn còn lớn hơn tồn.
      container.read(quantityProvider(_productId).notifier).set(9);

      final addButton = find.widgetWithText(OutlinedButton, '🛒 Thêm giỏ');
      await tester.ensureVisible(addButton);
      await tester.pumpAndSettle();
      await tester.tap(addButton);
      await tester.pumpAndSettle();

      expect(
        container.read(cartProvider)[_productId],
        2,
        reason: 'NFR-04: không được thêm vượt số lượng tồn kho',
      );
    });

    testWidgets('hết hàng thì nút mua bị khoá', (tester) async {
      await pumpScreen(tester, stockAvailable: 0);

      final button = tester.widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, '🛒 Thêm giỏ'),
      );
      expect(button.onPressed, isNull);
      expect(find.text('Hết hàng'), findsWidgets);
    });

    testWidgets('không có sản phẩm cùng nhóm thì ẩn khối gợi ý', (tester) async {
      await pumpScreen(tester, stockAvailable: 4);

      expect(find.text('Sản phẩm cùng nhóm'), findsNothing);
    });

    // ─── Nút tròn trên ảnh ──────────────────────────────────────────────────

    testWidgets('nút tròn trên ảnh thêm 1 đơn vị vào giỏ', (tester) async {
      await pumpScreen(tester, stockAvailable: 4);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(ProductDetailScreen)),
      );
      // Giỏ có sẵn 2 đơn vị từ lần thêm trước — bấm thêm một lần nữa.
      container.read(cartProvider.notifier).setQuantity(_productId, 2);

      final roundButton = find.byTooltip('Thêm vào giỏ');
      await tester.ensureVisible(roundButton);
      await tester.pumpAndSettle();
      await tester.tap(roundButton);
      await tester.pumpAndSettle();

      expect(
        container.read(cartProvider)[_productId],
        3,
        reason: 'Nút tròn trên ảnh thêm nhanh 1 đơn vị, không qua bộ chọn SL',
      );
    });

    testWidgets('nút tròn trên ảnh không vượt quá tồn kho', (tester) async {
      await pumpScreen(tester, stockAvailable: 3);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(ProductDetailScreen)),
      );
      container.read(cartProvider.notifier).setQuantity(_productId, 3);

      final roundButton = find.byTooltip('Thêm vào giỏ');
      await tester.ensureVisible(roundButton);
      await tester.pumpAndSettle();
      await tester.tap(roundButton);
      await tester.pumpAndSettle();

      expect(
        container.read(cartProvider)[_productId],
        3,
        reason: 'NFR-04: giỏ không được vượt số lượng tồn',
      );
    });

    testWidgets('hết hàng thì nút tròn trên ảnh bị khoá', (tester) async {
      await pumpScreen(tester, stockAvailable: 0);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(ProductDetailScreen)),
      );

      await tester.tap(find.byTooltip('Thêm vào giỏ'));
      await tester.pumpAndSettle();

      expect(container.read(cartProvider), isEmpty);
    });

    // ─── Thanh mua dính đáy (mobile) ───────────────────────────────────────

    testWidgets('thanh mobile thêm đúng số lượng đã chọn, không phải 1',
        (tester) async {
      await pumpScreen(tester, stockAvailable: 9, desktop: false);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(ProductDetailScreen)),
      );
      container.read(quantityProvider(_productId).notifier).set(4);

      await tester.tap(find.widgetWithText(OutlinedButton, '🛒 Giỏ'));
      await tester.pumpAndSettle();

      expect(
        container.read(cartProvider)[_productId],
        4,
        reason: 'Khách chọn 4 thì giỏ phải nhận 4 — bấm "Giỏ" không được đọc lại giá trị chọn',
      );
    });

    testWidgets('thanh mobile không thêm vượt tồn kho', (tester) async {
      await pumpScreen(tester, stockAvailable: 2, desktop: false);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(ProductDetailScreen)),
      );
      // Tồn realtime tụt sau lúc khách chọn — giá trị chọn còn lớn hơn tồn.
      container.read(quantityProvider(_productId).notifier).set(7);

      await tester.tap(find.widgetWithText(OutlinedButton, '🛒 Giỏ'));
      await tester.pumpAndSettle();

      expect(
        container.read(cartProvider)[_productId],
        2,
        reason: 'NFR-04: giới hạn này trước đây chỉ có ở bản web',
      );
    });

    testWidgets('thanh mobile hết hàng thì cả hai nút bị khoá', (tester) async {
      await pumpScreen(tester, stockAvailable: 0, desktop: false);

      expect(
        tester.widget<OutlinedButton>(
          find.widgetWithText(OutlinedButton, '🛒 Giỏ'),
        ).onPressed,
        isNull,
      );
      expect(
        tester.widget<FilledButton>(
          find.widgetWithText(FilledButton, 'Mua ngay'),
        ).onPressed,
        isNull,
      );
    });

    testWidgets('bố cục mobile cũng có khối Mô tả và chính sách',
        (tester) async {
      await pumpScreen(
        tester,
        stockAvailable: 4,
        desktop: false,
        description: 'Máy mới 100%, nguyên seal.',
        storeData: const {
          'address': 'Kho Cầu Giấy · Hà Nội',
          'delivery_fee_flat': 25000,
        },
      );

      // Cùng `_ProductInfo` cho cả hai bố cục, nhưng mobile bọc trong
      // ListView nên chỉ widget nào nằm trong khung nhìn mới dựng.
      expect(find.text('Mô tả'), findsOneWidget);
      expect(find.text('Chính sách'), findsOneWidget);
      // Mobile giờ cũng vẽ footer, và cột "Thông tin cửa hàng" trong footer
      // hiện cùng địa chỉ — nên có tối thiểu một chỗ, không phải đúng một.
      expect(find.text('Kho Cầu Giấy · Hà Nội'), findsWidgets);
    });

    testWidgets('thanh mua mobile: nút giỏ không bị bóp thành cột dọc',
        (tester) async {
      // Tỉ lệ 1:7 khiến nút giỏ chỉ còn ~45px ở khung 400px, chữ "🛒 Giỏ" vỡ
      // một chữ mỗi dòng. Nay là 5:7 (= 1 : 1.4) như prototype mobile.
      await pumpScreen(
        tester,
        stockAvailable: 9,
        desktop: false,
        size: const Size(400, 900),
      );

      final cart = tester.getRect(find.widgetWithText(OutlinedButton, '🛒 Giỏ'));
      final buy = tester.getRect(find.widgetWithText(FilledButton, 'Mua ngay'));

      // Đủ rộng để chữ nằm ngang, và không nhỏ hơn một nửa nút mua.
      expect(cart.width, greaterThan(80));
      expect(cart.width, greaterThan(buy.width / 2));
      expect(cart.height, greaterThanOrEqualTo(44));
      expect(tester.takeException(), isNull);
    });

    testWidgets('dải sản phẩm cùng nhóm không làm sập màn', (tester) async {
      // `_RelatedProducts` đặt thẻ trong `Wrap`, mà `Wrap` cho con chiều cao
      // vô hạn. `ProductCard` có `Expanded` cho ảnh nên assert: "children have
      // non-zero flex but incoming height constraints are unbounded" → sập màn.
      // Không test nào trước đó truyền `related`, nên lỗi này không ai thấy.
      final others = <CatalogItem>[
        for (final id in ['x', 'y', 'z'])
          CatalogItem(
            product: Product(
              id: id,
              name: 'Sản phẩm $id',
              sku: 'SKU-$id',
              price: 1000000,
              categoryId: 'dien-thoai',
              isAvailable: true,
            ),
            stock: InventoryStock(
              productId: id,
              stockOnHand: 5,
              stockAvailable: 5,
            ),
          ),
      ];

      // Khung phải cao để `ListView` dựng tới cuối — dải sản phẩm cùng nhóm
      // nằm sau khối mô tả và chính sách.
      for (final size in [const Size(1400, 3000), const Size(400, 3000)]) {
        await pumpScreen(tester, stockAvailable: 9, size: size, related: others);

        expect(
          tester.takeException(),
          isNull,
          reason: 'dải sản phẩm cùng nhóm phải vẽ được ở $size',
        );
        expect(find.text('Sản phẩm cùng nhóm'), findsOneWidget);
        expect(find.text('Sản phẩm x'), findsAtLeastNWidgets(1));
      }
    });

    // ─── Mô tả sản phẩm ────────────────────────────────────────────────────

    testWidgets('có mô tả thì hiện khối Mô tả', (tester) async {
      await pumpScreen(
        tester,
        stockAvailable: 4,
        description: 'Máy mới 100%, nguyên seal.',
      );

      expect(find.text('Mô tả'), findsOneWidget);
      expect(
        find.widgetWithText(MarkdownBody, 'Máy mới 100%, nguyên seal.'),
        findsOneWidget,
      );
    });

    testWidgets('không có mô tả thì ẩn hẳn khối Mô tả', (tester) async {
      await pumpScreen(tester, stockAvailable: 4);

      expect(find.text('Mô tả'), findsNothing);
    });

    testWidgets('mô tả toàn khoảng trắng cũng bị coi là không có',
        (tester) async {
      await pumpScreen(
        tester,
        stockAvailable: 4,
        description: '   \n  ',
      );

      expect(find.text('Mô tả'), findsNothing);
    });

    // ─── Chính sách lấy từ settings/store ───────────────────────────────────

    testWidgets('chính sách hiện đúng trường đọc được từ settings/store',
        (tester) async {
      await pumpScreen(
        tester,
        stockAvailable: 4,
        storeData: const {
          'name': 'DHHShop',
          'phone': '0886976868',
          'address': 'Kho Cầu Giấy · Hà Nội',
          'opening_hours': '08:00 - 21:00',
          'delivery_fee_flat': 25000,
        },
      );

      expect(find.text('Chính sách'), findsOneWidget);
      expect(find.text('Kho'), findsWidgets);
      expect(find.text('Kho Cầu Giấy · Hà Nội'), findsWidgets);
      expect(find.text('Phí giao'), findsOneWidget);
      expect(find.text('25.000₫'), findsWidgets);
    });

    testWidgets('settings/store thiếu trường thì bỏ dòng chứ không hiện ô trống',
        (tester) async {
      await pumpScreen(
        tester,
        stockAvailable: 4,
        // Không có address, không có delivery_fee_flat.
        storeData: const {'name': 'DHHShop', 'phone': '0886976868'},
      );

      expect(find.text('Chính sách'), findsNothing);
      expect(find.text('Kho'), findsNothing);
      expect(find.text('Phí giao'), findsNothing);
    });

    testWidgets('chưa có doc settings/store thì không hiện khối chính sách',
        (tester) async {
      await pumpScreen(tester, stockAvailable: 4);

      expect(find.text('Chính sách'), findsNothing);
      expect(find.text('Kho'), findsNothing);
    });

    testWidgets('storeSettings kiểu dữ liệu lạ không làm sập màn',
        (tester) async {
      // `settings/store` không có hàm validate trong Rules nên doc chỉnh tay
      // qua Console có thể để opening_hours dạng map. Ép kiểu trực tiếp sẽ
      // ném lỗi giữa lúc build.
      await pumpScreen(
        tester,
        stockAvailable: 4,
        storeData: const {
          'address': 'Kho Cầu Giấy · Hà Nội',
          'opening_hours': {'open': '08:00', 'close': '21:00'},
        },
      );

      expect(find.text('Kho Cầu Giấy · Hà Nội'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    // ─── Nút đã bỏ khỏi phạm vi đặc tả ─────────────────────────────────────

    testWidgets('không còn nút yêu thích và nút hỏi chatbot',
        (tester) async {
      await pumpScreen(tester, stockAvailable: 4);

      // FR-01…FR-20 không có yêu cầu lưu sản phẩm yêu thích; FR-09 (chatbot)
      // thuộc GĐ4 nên chưa mở. Cả hai đã bỏ khỏi màn chi tiết.
      expect(find.text('♡'), findsNothing);
      expect(find.text('Yêu thích'), findsNothing);
      expect(find.text('Hỏi'), findsNothing);
      expect(find.byIcon(Icons.smart_toy_outlined), findsNothing);
    });

    testWidgets('tên sản phẩm bôi đen được và có nút sao chép',
        (tester) async {
      await pumpScreen(tester, stockAvailable: 4);

      expect(
        find.byWidgetPredicate(
          (w) => w is SelectableText && w.data == 'iPhone 15 Pro Max',
        ),
        findsOneWidget,
      );

      final copyBtn = find.byKey(const ValueKey('copy_product_name_btn'));
      expect(copyBtn, findsOneWidget);
      await tester.tap(copyBtn);
      await tester.pumpAndSettle();

      expect(find.text('Đã sao chép tên sản phẩm'), findsOneWidget);
    });
  });
}