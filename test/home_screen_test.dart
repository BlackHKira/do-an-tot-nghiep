import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:do_an_tot_nghiem/features/cart/cart_controller.dart';
import 'package:do_an_tot_nghiem/features/catalog/catalog_providers.dart';
import 'package:do_an_tot_nghiem/features/catalog/home_screen.dart';
import 'package:do_an_tot_nghiem/features/catalog/widgets/product_card.dart';
import 'package:do_an_tot_nghiem/features/shell/web_footer.dart';
import 'package:do_an_tot_nghiem/models/catalog_item.dart';
import 'package:do_an_tot_nghiem/models/category.dart';
import 'package:do_an_tot_nghiem/models/inventory_stock.dart';
import 'package:do_an_tot_nghiem/models/product.dart';

final _phone = Category(id: 'dien-thoai', name: 'Điện thoại', sortOrder: 1);
final _laptop = Category(id: 'laptop', name: 'Laptop', sortOrder: 2);

Product _product(String id, String categoryId, {String? image}) {
  return Product(
    id: id,
    name: 'Sản phẩm $id',
    sku: 'SKU-$id',
    price: 1000000,
    categoryId: categoryId,
    isAvailable: true,
    imageData: image,
  );
}

CatalogItem _item(Product p, int stock) => CatalogItem(
      product: p,
      stock: InventoryStock(
        productId: p.id,
        stockOnHand: stock,
        stockAvailable: stock,
      ),
    );

/// 1×1 pixel trắng — base64 hợp lệ, nhỏ nhất có thể.
const _tinyImage =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';

Future<void> _pumpImage(
  WidgetTester tester,
  Product product,
  Stream<String?> Function(String) image,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [productImageProvider.overrideWith((ref, id) => image(id))],
      child: MaterialApp(
        home: Scaffold(body: Center(child: ProductImage(product: product))),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

final _defaultCategories = <Category>[_phone, _laptop];

/// Dựng trang chủ với dữ liệu giả có kiểm soát.
Future<void> pumpHome(
  WidgetTester tester, {
  List<Category>? categories,
  List<Product> showcase = const [],
  bool categoriesError = false,
  bool showcaseError = false,
  Size size = const Size(1400, 2400),
}) async {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
      GoRoute(path: '/category', builder: (context, state) => const Scaffold()),
    ],
  );
  addTearDown(router.dispose);

  // Mặc định test là 800×600: dải danh mục nằm sau banner + trust row + CTA
  // nên nằm ngoài khung nhìn, ListView không dựng và mọi finder đều rỗng.
  // 1400×2400 cũng là bề rộng mà `home_screen.dart` chuyển sang 4 cột, nên
  // nhánh 2 cột của mobile không được phủ — xem test bên dưới.
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        categoriesProvider.overrideWith(
          (ref) => categoriesError
              ? Stream<List<Category>>.error(Exception('Không đọc được categories'))
              : Stream<List<Category>>.value(categories ?? _defaultCategories),
        ),
        // Lỗi thì override thẳng provider ngoài cùng. Nếu override luồng stream
        // bên dưới thì Riverpod tự retry và trạng thái đứng ở `isLoading` mãi,
        // test không bao giờ quan sát được nhánh lỗi.
        if (showcaseError)
          categoryShowcaseProvider.overrideWith(
            (ref, args) => AsyncValue<List<CatalogItem>>.error(
              Exception('Vượt trần Firestore'),
              StackTrace.current,
            ),
          )
        else
          categoryShowcaseStreamProvider.overrideWith(
            (ref, args) => Stream<List<Product>>.value(
              showcase.where((p) => p.categoryId == args.categoryId).toList(),
            ),
          ),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('Trang chủ tải catalog', () {
    testWidgets('mỗi danh mục lấy dải riêng, không quét toàn catalog',
        (tester) async {
      await pumpHome(
        tester,
        showcase: [
          _product('a', 'dien-thoai'),
          _product('b', 'dien-thoai'),
          _product('c', 'laptop'),
        ],
      );

      expect(find.text('Điện thoại'), findsOneWidget);
      expect(find.text('Laptop'), findsOneWidget);
      expect(find.text('Sản phẩm a'), findsOneWidget);
      expect(find.text('Sản phẩm b'), findsOneWidget);
      expect(find.text('Sản phẩm c'), findsOneWidget);
    });

    testWidgets('lỗi một dải thì báo ra, không lặng thành trang trắng',
        (tester) async {
      await pumpHome(tester, showcaseError: true);

      expect(find.textContaining('Không tải được'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('lỗi danh mục thì nói rõ và có nút thử lại', (tester) async {
      await pumpHome(tester, categoriesError: true);

      expect(find.text('Không tải được danh mục sản phẩm.'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, 'Thử lại'), findsOneWidget);
    });

    testWidgets('chưa có danh mục nào thì báo chứ không trống im',
        (tester) async {
      await pumpHome(tester, categories: const []);

      expect(find.text('Cửa hàng chưa có danh mục nào.'), findsOneWidget);
    });

    testWidgets('danh mục không có sản phẩm thì nói rõ là chưa có',
        (tester) async {
      await pumpHome(tester, showcase: const []);

      expect(find.text('Danh mục này chưa có sản phẩm.'), findsNWidgets(2));
    });

    testWidgets('bấm XEM TẤT CẢ điều hướng đúng danh mục', (tester) async {
      final navigations = <Uri>[];
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
          GoRoute(
            path: '/category',
            builder: (context, state) {
              navigations.add(state.uri);
              return const Scaffold(body: Text('Danh mục'));
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      tester.view.physicalSize = const Size(1400, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            categoriesProvider.overrideWith((ref) => Stream.value([_phone, _laptop])),
            categoryShowcaseStreamProvider.overrideWith(
              (ref, args) => Stream<List<Product>>.value(
                args.categoryId == 'dien-thoai' ? [_product('a', 'dien-thoai')] : const [],
              ),
            ),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(TextButton, 'XEM TẤT CẢ →').first);
      await tester.pumpAndSettle();

      expect(navigations, hasLength(1));
      expect(navigations.single.queryParameters['cat'], 'dien-thoai');
    });

    testWidgets(
        'hiển thị nút điều hướng trái/phải trên dải sản phẩm và bấm cuộn ngang mượt',
        (tester) async {
      await pumpHome(
        tester,
        categories: [_phone],
        showcase: [
          for (var i = 1; i <= 8; i++) _product('p$i', 'dien-thoai'),
        ],
      );

      final leftBtn = find.byIcon(Icons.chevron_left_rounded);
      final rightBtn = find.byIcon(Icons.chevron_right_rounded);
      expect(leftBtn, findsOneWidget);
      expect(rightBtn, findsOneWidget);

      final horizontalScrollable = find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.right,
      );
      expect(horizontalScrollable, findsOneWidget);

      final scrollableState = tester.state<ScrollableState>(horizontalScrollable);
      expect(scrollableState.position.pixels, 0.0);

      await tester.tap(rightBtn);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(scrollableState.position.pixels, greaterThan(0.0));

      await tester.tap(leftBtn);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(scrollableState.position.pixels, 0.0);
    });
  });

  group('Trang chủ kéo xuống có footer', () {
    // Footer từng bị chặn ở mobile (`width >= 900`) theo đúng prototype, nên
    // khách cuộn hết trang chỉ thấy dải cam kết rồi hết — không có đường tới
    // chính sách / liên hệ. Nay mọi bề rộng đều có.
    for (final width in [400.0, 1919.0]) {
      testWidgets('rộng $width có footer', (tester) async {
        await pumpHome(tester, size: Size(width, 2400));

        expect(
          find.byType(WebFooter),
          findsOneWidget,
          reason: 'trang chủ phải có footer ở rộng $width',
        );
        expect(find.text('Về DHHShop'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('Hàng cam kết không tràn', () {
    // `_TrustRow` từng là `GridView.count` + `childAspectRatio`, ép chiều cao
    // ô theo công thức. Ở bề rộng mobile lưới rộng đúng khung nên `columns = 2`,
    // ô cao 81px trong khi nội dung 3 khối xếp dọc nhiều hơn → RenderFlex tràn,
    // hiện sọc vàng đen. Bề rộng >= 1000px thì 4 cột, ô cao ~206px nên không
    // lộ — vì thế toàn bộ test cũ chạy ở 1400px đều không bắt được.
    for (final width in [320.0, 400.0, 500.0, 900.0]) {
      testWidgets('rộng $width không tràn', (tester) async {
        await pumpHome(tester, size: Size(width, 645));

        expect(
          tester.takeException(),
          isNull,
          reason: 'hàng cam kết phải cao theo nội dung, không tràn ở '
              'bề rộng $width',
        );
      });
    }
  });

  group('Thẻ sản phẩm không tràn', () {
    // Sàn bề rộng thẻ là 160px (`product_detail_screen.dart`) nên phần chứa
    // chỉ còn ~138px, trong khi chip (~76px) + nút "Thêm vào giỏ" (~91px) cần
    // ~167px. Trước đây hàng đó là `Row` trần nên tràn sang phải, hiện sọc
    // vàng đen ở cả dải trang chủ lẫn dải "Sản phẩm cùng nhóm".
    // Dựng thẳng thay vì cả trang chủ: `_AccountCallToAction` có một `Row`
    // riêng cũng dễ tràn ở bề rộng hẹp, tràn ở đó sẽ che mất kết quả.
    for (final width in [160.0, 193.0, 240.0]) {
      testWidgets('thẻ rộng $width không tràn', (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: width,
                    height: 300,
                    child: ProductCard(
                      item: _item(
                        _product('a', 'dien-thoai', image: _tinyImage),
                        12,
                      ),
                      width: width,
                      onTap: () {},
                      onAddToCart: () {},
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          tester.takeException(),
          isNull,
          reason: 'hàng chip + nút không tràn ở thẻ rộng $width',
        );
        expect(find.textContaining('Thêm vào giỏ'), findsOneWidget);
      });
    }
  });

  group('ProductImage nạp ảnh riêng', () {
    testWidgets('ảnh đã có trong doc thì vẽ thẳng', (tester) async {
      await _pumpImage(
        tester,
        _product('a', 'dien-thoai', image: _tinyImage),
        (_) => Stream.value('khong-duoc-doc'),
      );

      expect(find.byType(Image), findsOneWidget);
    });

    testWidgets('ảnh thiếu thì hiện 📦, không ném lỗi', (tester) async {
      await _pumpImage(
        tester,
        _product('a', 'dien-thoai'),
        (_) => Stream.value(null),
      );

      expect(find.text('📦'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('base64 hỏng thì hiện 📦 chứ không sập màn', (tester) async {
      await _pumpImage(
        tester,
        _product('a', 'dien-thoai'),
        (_) => Stream.value('@@khong-phai-base64@@'),
      );

      expect(find.text('📦'), findsOneWidget);
    });

    testWidgets('lỗi đọc ảnh thì hiện 📦 chứ không làm sập lưới',
        (tester) async {
      await _pumpImage(
        tester,
        _product('a', 'dien-thoai'),
        (_) => Stream<String?>.error(Exception('mất mạng')),
      );

      expect(find.text('📦'), findsOneWidget);
    });
  });

  group('Tồn kho ghép vào dải', () {
    testWidgets('sản phẩm hết hàng vẫn hiện nhưng không cho thêm giỏ',
        (tester) async {
      final router = GoRouter(
        initialLocation: '/',
        routes: [GoRoute(path: '/', builder: (context, state) => const HomeScreen())],
      );
      addTearDown(router.dispose);
      tester.view.physicalSize = const Size(1400, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            categoriesProvider.overrideWith((ref) => Stream.value([_phone])),
            categoryShowcaseProvider.overrideWith(
              (ref, args) => AsyncValue.data([
                    _item(_product('a', 'dien-thoai'), 0),
                  ]),
            ),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      // UC-02: hết hàng vẫn hiện, chỉ khoá nút thêm giỏ.
      expect(find.text('Sản phẩm a'), findsOneWidget);
      expect(find.text('Hết hàng'), findsWidgets);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(HomeScreen)),
      );
      await tester.tap(find.text('Hết hàng').first);
      await tester.pumpAndSettle();

      expect(container.read(cartProvider), isEmpty);
    });
  });
}