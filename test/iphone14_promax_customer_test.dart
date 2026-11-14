// test/iphone14_promax_customer_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:do_an_tot_nghiem/core/firebase_providers.dart';
import 'package:do_an_tot_nghiem/features/cart/cart_controller.dart';
import 'package:do_an_tot_nghiem/features/catalog/catalog_providers.dart';
import 'package:do_an_tot_nghiem/features/catalog/product_detail_screen.dart';
import 'package:do_an_tot_nghiem/features/cart/cart_screen.dart';
import 'package:do_an_tot_nghiem/features/shell/customer_shell.dart';
import 'package:do_an_tot_nghiem/models/category.dart';
import 'package:do_an_tot_nghiem/models/inventory_stock.dart';
import 'package:do_an_tot_nghiem/models/product.dart';

const _kIPhone14ProMax = Size(430, 932);
const _kIPhone14ProMaxPadding = EdgeInsets.only(top: 59, bottom: 34);

Widget _wrapWithIPhone14ProMax(Widget child, {List<dynamic> overrides = const []}) {
  return MediaQuery(
    data: const MediaQueryData(
      size: _kIPhone14ProMax,
      padding: _kIPhone14ProMaxPadding,
      viewPadding: _kIPhone14ProMaxPadding,
      devicePixelRatio: 3.0,
    ),
    child: ProviderScope(
      overrides: [
        authStateProvider.overrideWith((ref) => Stream.value(null)),
        cartCountProvider.overrideWithValue(2),
        categoriesProvider.overrideWith((ref) => Stream.value(<Category>[])),
        ...overrides.cast(),
      ],
      child: MaterialApp(
        home: child,
      ),
    ),
  );
}

void main() {
  group('iPhone 14 Pro Max (430x932) Customer Storefront', () {
    testWidgets('CustomerShell renders Bottom Navigation Bar without overflow', (tester) async {
      tester.view.physicalSize = _kIPhone14ProMax;
      tester.view.devicePixelRatio = 1.0;
      tester.view.padding = const FakeViewPadding(top: 59, bottom: 34);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _wrapWithIPhone14ProMax(
          const CustomerShell(
            child: Scaffold(
              body: Center(child: Text('Content')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('Trang chủ'), findsOneWidget);
      expect(find.text('Danh mục'), findsOneWidget);
      expect(find.text('Giỏ hàng'), findsOneWidget);
      expect(find.text('Tài khoản'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('CartScreen renders mobile sticky bar without overflow at 430x932', (tester) async {
      tester.view.physicalSize = _kIPhone14ProMax;
      tester.view.devicePixelRatio = 1.0;
      tester.view.padding = const FakeViewPadding(top: 59, bottom: 34);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _wrapWithIPhone14ProMax(
          const CustomerShell(
            child: CartScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('ProductDetailScreen renders buy bar without overflow at 430x932', (tester) async {
      tester.view.physicalSize = _kIPhone14ProMax;
      tester.view.devicePixelRatio = 1.0;
      tester.view.padding = const FakeViewPadding(top: 59, bottom: 34);
      addTearDown(tester.view.reset);

      const testProduct = Product(
        id: 'p_test',
        name: 'iPhone 14 Pro Max Case & Screen Protector Bundle High Quality',
        price: 25000000,
        categoryId: 'accessories',
        description: 'Chi tiết sản phẩm phụ kiện cao cấp chính hãng.',
        images: ['https://example.com/item.png'],
        sku: 'ACC-IP14PM',
        isAvailable: true,
      );

      final overrides = [
        productProvider.overrideWith((ref, id) async => testProduct),
        productStockProvider.overrideWith(
          (ref, id) => Stream.value(const InventoryStock(
            productId: 'p_test',
            stockOnHand: 10,
            stockReserved: 0,
            stockAvailable: 10,
          )),
        ),
      ];

      await tester.pumpWidget(
        _wrapWithIPhone14ProMax(
          const CustomerShell(
            child: ProductDetailScreen(productId: 'p_test'),
          ),
          overrides: overrides,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mua ngay'), findsOneWidget);
      expect(find.text('🛒 Giỏ'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
