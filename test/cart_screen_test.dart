import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:do_an_tot_nghiem/core/firebase_providers.dart';
import 'package:do_an_tot_nghiem/features/cart/cart_controller.dart';
import 'package:do_an_tot_nghiem/features/cart/cart_screen.dart';
import 'package:do_an_tot_nghiem/features/cart/checkout_screen.dart';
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

    testWidgets('gom nhom san pham cha khi co >= 2 bien the cung productId va dong bo checkbox 2 chieu', (tester) async {
      final k1 = buildCartKey('g1', {'RAM': '16GB'});
      final k2 = buildCartKey('g1', {'RAM': '32GB'});
      await pumpCart(
        tester,
        initial: [
          CartEntry(productId: k1, quantity: 1),
          CartEntry(productId: k2, quantity: 2),
        ],
      );

      expect(find.byKey(const ValueKey('cart-group-g1')), findsOneWidget);
      expect(find.text('2 phân loại'), findsOneWidget);

      final container = ProviderScope.containerOf(tester.element(find.byType(CartScreen)));
      await container.read(cartSelectionProvider.notifier).selectAll([k1, k2]);
      await tester.pumpAndSettle();

      // Bỏ chọn 1 biến thể con -> checkbox sản phẩm cha tự bỏ chọn
      await tester.tap(find.byKey(ValueKey('cart-checkbox-$k1')));
      await tester.pumpAndSettle();
      final groupCheckboxAfterUncheck = tester.widget<Checkbox>(
        find.byKey(const ValueKey('cart-group-checkbox-g1')),
      );
      expect(groupCheckboxAfterUncheck.value, isFalse);

      // Tick lại checkbox sản phẩm cha -> chọn toàn bộ biến thể con của g1
      await tester.tap(find.byKey(const ValueKey('cart-group-checkbox-g1')));
      await tester.pumpAndSettle();
      final selectedKeys = container.read(cartSelectionProvider).value ?? <String>{};
      expect(selectedKeys.containsAll([k1, k2]), isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('popup nhap truc tiep so luong chan ky tu chu va gioi han theo ton kho', (tester) async {
      await pumpCart(tester, initial: [const CartEntry(productId: 'g1', quantity: 1)]);
      final container = ProviderScope.containerOf(tester.element(find.byType(CartScreen)));

      await tester.tap(find.byKey(const ValueKey('cart-qty-display-g1')));
      await tester.pumpAndSettle();

      expect(find.text('Nhập số lượng mua'), findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('cart-qty-input-field')), 'abc99');
      await tester.tap(find.byKey(const ValueKey('cart-qty-confirm-button')));
      await tester.pumpAndSettle();

      // Tồn kho của g1 là 5 -> tự động giới hạn về 5 và báo "Mua tối đa 5 sản phẩm"
      expect(container.read(cartCountProvider), 5);
      expect(find.text('Mua tối đa 5 sản phẩm'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('giao dien Mobile 390x844 hien Sticky Bottom Bar va khong bi tran viền', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(390, 844);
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
              (ref, id) => Stream.value(_stock(id == 'g1' ? 5 : 0)),
            ),
            productImageProvider.overrideWith((ref, id) => Stream.value(null)),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(tester.element(find.byType(CartScreen)));
      await container.read(cartSelectionProvider.notifier).future;
      await container.read(cartProvider.notifier).replaceAll([
        const CartEntry(productId: 'g1', quantity: 2),
      ]);
      await container.read(cartSelectionProvider.notifier).selectAll(['g1']);
      await tester.pumpAndSettle();

      expect(find.text('Mua hàng (1)'), findsOneWidget);
      expect(find.byKey(const ValueKey('cart-checkout-button')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('chon va bo chon o ma giam gia Voucher cap nhat tong thanh toan', (tester) async {
      await pumpCart(tester, initial: [const CartEntry(productId: 'g1', quantity: 1)]);
      final container = ProviderScope.containerOf(tester.element(find.byType(CartScreen)));
      await container.read(cartSelectionProvider.notifier).selectAll(['g1']);
      await tester.pumpAndSettle();

      // Mặc định chọn DHHFLASH2026 (-100.000₫) -> tổng 15.000.000₫ - 100.000₫ = 14.900.000₫
      expect(find.text('-100.000₫'), findsOneWidget);
      expect(find.text('14.900.000₫'), findsOneWidget);

      // Chạm vào ô chọn DHHTECH250K (Đơn từ 10Tr, giảm 250.000₫)
      final voucherTile = find.byKey(const ValueKey('cart-voucher-option-DHHTECH250K'));
      await tester.ensureVisible(voucherTile);
      await tester.tap(voucherTile);
      await tester.pumpAndSettle();

      expect(container.read(selectedVoucherCodeProvider), 'DHHTECH250K');
      expect(find.text('-250.000₫'), findsOneWidget);
      expect(find.text('14.750.000₫'), findsOneWidget);

      // Bấm "Bỏ chọn mã" -> không giảm voucher, tổng về 15.000.000₫
      final clearBtn = find.byKey(const ValueKey('cart-voucher-clear-btn'));
      await tester.ensureVisible(clearBtn);
      await tester.tap(clearBtn);
      await tester.pumpAndSettle();

      expect(container.read(selectedVoucherCodeProvider), isNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('mua ngay (mode=buy_now) van chon va bo chon duoc voucher tai Checkout', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1200, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final router = GoRouter(
        initialLocation: '/checkout?mode=buy_now',
        routes: [
          GoRoute(
            path: '/checkout',
            builder: (context, state) => const CheckoutScreen(),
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
              (ref, id) => Stream.value(_stock(5)),
            ),
            productImageProvider.overrideWith((ref, id) => Stream.value(null)),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(CheckoutScreen)),
      );
      container.read(buyNowItemProvider.notifier).setItem(
            CartLine(
              productId: 'g1',
              quantity: 1,
              product: _products['g1'],
              stockAvailable: 5,
            ),
          );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('checkout-voucher-card')), findsOneWidget);
      expect(find.text('-100.000₫'), findsOneWidget);
      expect(find.text('14.900.000₫'), findsWidgets);

      final voucherTile =
          find.byKey(const ValueKey('checkout-voucher-option-DHHTECH250K'));
      await tester.ensureVisible(voucherTile);
      await tester.tap(voucherTile);
      await tester.pumpAndSettle();

      expect(container.read(selectedVoucherCodeProvider), 'DHHTECH250K');
      expect(find.text('-250.000₫'), findsOneWidget);
      expect(find.text('14.750.000₫'), findsWidgets);

      final clearBtn = find.byKey(const ValueKey('checkout-voucher-clear-btn'));
      await tester.ensureVisible(clearBtn);
      await tester.tap(clearBtn);
      await tester.pumpAndSettle();

      expect(container.read(selectedVoucherCodeProvider), isNull);
      expect(find.text('15.000.000₫'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });
}