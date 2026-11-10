import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:do_an_tot_nghiem/core/firebase_providers.dart';
import 'package:do_an_tot_nghiem/features/cart/cart_controller.dart';
import 'package:do_an_tot_nghiem/features/cart/cart_screen.dart';
import 'package:do_an_tot_nghiem/features/catalog/catalog_providers.dart';
import 'package:do_an_tot_nghiem/models/inventory_stock.dart';
import 'package:do_an_tot_nghiem/models/product.dart';
import 'package:do_an_tot_nghiem/repositories/cart_repository.dart';

InventoryStock _stock(int available) => InventoryStock(
      productId: 'x',
      stockOnHand: available + 2,
      stockAvailable: available,
    );

class _NoopCartRepository extends CartRepository {}

final _products = <String, Product>{
  'g1': Product(
    id: 'g1',
    name: 'San pham g1',
    sku: 'SKU-G1',
    price: 15000000,
    categoryId: 'pc-gaming',
    isAvailable: true,
  ),
  'g2': Product(
    id: 'g2',
    name: 'San pham g2',
    sku: 'SKU-G2',
    price: 9900000,
    categoryId: 'pc-gaming',
    isAvailable: true,
  ),
};

Future<void> pumpCart(
  WidgetTester tester, {
  List<CartEntry> initial = const [],
}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = const Size(1200, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    initialLocation: '/cart',
    routes: [
      GoRoute(path: '/cart', builder: (context, state) => const CartScreen()),
      GoRoute(
        path: '/checkout',
        builder: (context, state) => const Scaffold(body: Text('Checkout')),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authStateProvider.overrideWith((ref) => Stream.value(null)),
        cartRepositoryProvider.overrideWithValue(_NoopCartRepository()),
        productProvider.overrideWith((ref, id) async => _products[id]),
        productStockProvider.overrideWith(
            (ref, id) => Stream.value(_stock(id == 'g1' ? 5 : 0))),
        productImageProvider.overrideWith((ref, id) => Stream.value(null)),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();

  if (initial.isNotEmpty) {
    final container = ProviderScope.containerOf(tester.element(find.byType(CartScreen)));
    await container.read(cartSelectionProvider.notifier).future;
    await container.read(cartProvider.notifier).replaceAll(initial);
    await tester.pumpAndSettle();
  }
}

void main() {
  group('CartScreen', () {
    testWidgets('gio rong -> thong bao + CTA mua sam', (tester) async {
      await pumpCart(tester);
      expect(find.text('Giỏ hàng của bạn đang trống'), findsOneWidget);
      expect(find.widgetWithText(ElevatedButton, 'Mua sắm ngay'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('hien san pham + tam tien', (tester) async {
      await pumpCart(tester, initial: [const CartEntry(productId: 'g1', quantity: 2)]);
      expect(find.text('San pham g1'), findsOneWidget);
      expect(find.text('30.000.000₫'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tang so luong -> tam tien doi', (tester) async {
      await pumpCart(tester, initial: [const CartEntry(productId: 'g1', quantity: 1)]);
      final container = ProviderScope.containerOf(tester.element(find.byType(CartScreen)));
      final subtotalBefore = container.read(cartSubtotalProvider);
      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();
      expect(container.read(cartSubtotalProvider), subtotalBefore * 2);
      expect(container.read(cartCountProvider), 2);
    });

    testWidgets('giam so luong ve 1 khong xoa', (tester) async {
      await pumpCart(tester, initial: [const CartEntry(productId: 'g1', quantity: 2)]);
      final container = ProviderScope.containerOf(tester.element(find.byType(CartScreen)));
      await tester.tap(find.byIcon(Icons.remove));
      await tester.pumpAndSettle();
      expect(container.read(cartCountProvider), 1);
      expect(find.text('San pham g1'), findsOneWidget);
    });

    testWidgets('xoa san pham -> gio ve trong', (tester) async {
      await pumpCart(tester, initial: [const CartEntry(productId: 'g1', quantity: 1)]);
      await tester.tap(find.byKey(const ValueKey('cart-delete-g1')));
      await tester.pumpAndSettle();
      expect(find.text('Giỏ hàng của bạn đang trống'), findsOneWidget);
    });

    testWidgets('con hang -> bam Thanh toan sang /checkout', (tester) async {
      final navigations = <String>[];
      final router = GoRouter(
        initialLocation: '/cart',
        routes: [
          GoRoute(path: '/cart', builder: (context, state) => const CartScreen()),
          GoRoute(
            path: '/checkout',
            builder: (context, state) {
              navigations.add(state.uri.toString());
              return const Scaffold(body: Text('Checkout'));
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1200, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith((ref) => Stream.value(null)),
            cartRepositoryProvider.overrideWithValue(_NoopCartRepository()),
            productProvider.overrideWith((ref, id) async => _products[id]),
            productStockProvider.overrideWith(
                (ref, id) => Stream.value(_stock(id == 'g1' ? 5 : 0))),
            productImageProvider.overrideWith((ref, id) => Stream.value(null)),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      ProviderScope.containerOf(tester.element(find.byType(CartScreen)))
          .read(cartProvider.notifier)
          .replaceAll([CartEntry(productId: 'g1', quantity: 1)]);
      final container = ProviderScope.containerOf(tester.element(find.byType(CartScreen)));
      await container.read(cartSelectionProvider.notifier).future;
      await container.read(cartProvider.notifier).replaceAll([CartEntry(productId: 'g1', quantity: 1)]);
      await container.read(cartSelectionProvider.notifier).selectAll(['g1']);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('cart-checkout-button')));
      await tester.pumpAndSettle();

      expect(navigations, hasLength(1));
      expect(navigations.single, contains('/checkout'));
    });

    testWidgets('vuot ton kho -> so luong bi cham', (tester) async {
      await pumpCart(tester, initial: [CartEntry(productId: 'g1', quantity: 10)]);
      final container = ProviderScope.containerOf(tester.element(find.byType(CartScreen)));
      expect(container.read(cartLinesProvider).value!.single.effectiveQuantity, 5);
    });
  });
}