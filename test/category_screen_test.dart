import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:do_an_tot_nghiem/features/catalog/catalog_providers.dart';
import 'package:do_an_tot_nghiem/features/catalog/category_screen.dart';
import 'package:do_an_tot_nghiem/features/catalog/widgets/product_card.dart';
import 'package:do_an_tot_nghiem/models/catalog_item.dart';
import 'package:do_an_tot_nghiem/models/category.dart';
import 'package:do_an_tot_nghiem/models/inventory_stock.dart';
import 'package:do_an_tot_nghiem/models/product.dart';

const _cat1 = Category(id: 'pc-gaming', name: 'PC Gaming', sortOrder: 1);
const _cat2 = Category(id: 'pc-mini', name: 'PC Mini', sortOrder: 4);

Product _product(String id, String categoryId) =>
    Product(id: id, name: 'San pham $id', sku: 'SKU-$id', price: 1000000,
        categoryId: categoryId, isAvailable: true);

CatalogItem _item(Product p, int stock) => CatalogItem(
      product: p,
      stock: InventoryStock(productId: p.id, stockOnHand: stock, stockAvailable: stock),
    );

Future<void> pumpCategory(
  WidgetTester tester, {
  String location = '/category',
  bool categoriesError = false,
  AsyncValue<List<CatalogItem>>? catItems,
  AsyncValue<List<CatalogItem>>? searchItems,
  bool settle = true,
}) async {
  tester.view.physicalSize = const Size(1200, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    initialLocation: location,
    routes: [
      GoRoute(path: '/category', builder: (context, state) => const CategoryScreen()),
      GoRoute(path: '/product/:productId', builder: (context, state) {
        return Scaffold(body: Text('Chi tiet ${state.pathParameters['productId']}'));
      }),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        categoriesProvider.overrideWith(
          (ref) => categoriesError
              ? Stream<List<Category>>.error(Exception('Loi'))
              : Stream.value([_cat1, _cat2]),
        ),
        if (catItems != null)
          categoryProductsProvider.overrideWith(
            (ref, args) => catItems,
          ),
        if (searchItems != null)
          productSearchItemsProvider.overrideWith(
            (ref, args) => searchItems,
          ),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

void main() {
  group('CategoryScreen', () {
    testWidgets('khong filter -> hien search + chip danh muc + tat ca san pham', (tester) async {
      await pumpCategory(
        tester,
        searchItems: AsyncValue<List<CatalogItem>>.data([
          _item(_product('all1', 'pc-gaming'), 4),
          _item(_product('all2', 'pc-mini'), 2),
        ]),
      );
      expect(find.byType(TextField), findsWidgets);
      expect(find.byType(ActionChip), findsWidgets);
      expect(find.byType(ProductCard), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('loading hien CircularProgressIndicator', (tester) async {
      await pumpCategory(
        tester,
        location: '/category?cat=pc-gaming',
        catItems: AsyncValue<List<CatalogItem>>.loading(),
        settle: false,
      );
      expect(find.byType(CircularProgressIndicator), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('loi hien khung + nut Thu lai', (tester) async {
      await pumpCategory(
        tester,
        location: '/category?cat=pc-gaming',
        catItems: AsyncValue<List<CatalogItem>>.error(Exception('fail'), StackTrace.current),
      );
      expect(find.byType(OutlinedButton), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('rong -> hien chan', (tester) async {
      await pumpCategory(
        tester,
        location: '/category?cat=pc-gaming',
        catItems: AsyncValue<List<CatalogItem>>.data(const []),
      );
      expect(find.byType(ProductCard), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('co ?cat -> ProductCard hien', (tester) async {
      await pumpCategory(
        tester,
        location: '/category?cat=pc-gaming',
        catItems: AsyncValue<List<CatalogItem>>.data([
          _item(_product('g1', 'pc-gaming'), 5),
        ]),
      );
      expect(find.byType(ProductCard), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('het hang -> ProductCard van hien', (tester) async {
      await pumpCategory(
        tester,
        location: '/category?cat=pc-gaming',
        catItems: AsyncValue<List<CatalogItem>>.data([
          _item(_product('g2', 'pc-gaming'), 0),
        ]),
      );
      expect(find.byType(ProductCard), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('co ?q -> ProductCard hien', (tester) async {
      await pumpCategory(
        tester,
        location: '/category?q=rx',
        searchItems: AsyncValue<List<CatalogItem>>.data([
          _item(_product('a1', 'pc-amd'), 3),
        ]),
      );
      expect(find.byType(ProductCard), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tap card -> /product/:id', (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final navigations = <String>[];
      final router = GoRouter(
        initialLocation: '/category?cat=pc-gaming',
        routes: [
          GoRoute(path: '/category', builder: (context, state) => const CategoryScreen()),
          GoRoute(path: '/product/:productId', builder: (context, state) {
            navigations.add(state.pathParameters['productId']!);
            return const Scaffold(body: Text('Detail'));
          }),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            categoriesProvider.overrideWith((ref) => Stream.value([_cat1])),
            categoryProductsProvider.overrideWith(
              (ref, args) => AsyncValue<List<CatalogItem>>.data([
                _item(_product('g1', 'pc-gaming'), 5),
              ]),
            ),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(ProductCard));
      await tester.pumpAndSettle();
      expect(navigations, hasLength(1));
      expect(navigations.single, 'g1');
    });

    testWidgets('tap chip danh muc -> /category?cat=', (tester) async {
      final navigations = <Uri>[];
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final router = GoRouter(
        initialLocation: '/category',
        routes: [
          GoRoute(path: '/category', builder: (context, state) {
            navigations.add(state.uri);
            return const CategoryScreen();
          }),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            categoriesProvider.overrideWith((ref) => Stream.value([_cat1, _cat2])),
            categoryProductsProvider.overrideWith(
              (ref, args) => AsyncValue.data(const []),
            ),
            productSearchItemsProvider.overrideWith(
              (ref, args) => AsyncValue.data(const []),
            ),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ActionChip, 'PC Mini'));
      await tester.pumpAndSettle();

      expect(navigations.last.queryParameters['cat'], 'pc-mini');
    });

    testWidgets('submit tim kiem -> /category?q=', (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final navigations = <Uri>[];
      final router = GoRouter(
        initialLocation: '/category',
        routes: [
          GoRoute(path: '/category', builder: (context, state) {
            navigations.add(state.uri);
            return const CategoryScreen();
          }),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            categoriesProvider.overrideWith((ref) => Stream.value([_cat1])),
            categoryProductsProvider.overrideWith(
              (ref, args) => AsyncValue.data(const []),
            ),
            productSearchItemsProvider.overrideWith(
              (ref, args) => AsyncValue.data(const []),
            ),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'rx');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();

      expect(navigations.last.queryParameters['q'], 'rx');
    });

    testWidgets('go tieng Viet khi dang focus khong bi ghi de khi URL cap nhat',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final router = GoRouter(
        initialLocation: '/category',
        routes: [
          GoRoute(
            path: '/category',
            builder: (context, state) => const CategoryScreen(),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            categoriesProvider.overrideWith((ref) => Stream.value([_cat1])),
            categoryProductsProvider.overrideWith(
              (ref, args) => AsyncValue.data(const []),
            ),
            productSearchItemsProvider.overrideWith(
              (ref, args) => AsyncValue.data(const []),
            ),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(TextField));
      await tester.pump();

      await tester.enterText(find.byType(TextField), 'điện');
      await tester.pump(const Duration(milliseconds: 360));
      await tester.enterText(find.byType(TextField), 'điện thoại');
      await tester.pump();

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller!.text, 'điện thoại');
      await tester.pump(const Duration(milliseconds: 400));
    });
  });
}