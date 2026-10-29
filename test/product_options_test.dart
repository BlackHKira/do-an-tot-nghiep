import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:do_an_tot_nghiem/features/cart/cart_controller.dart';
import 'package:do_an_tot_nghiem/features/cart/cart_screen.dart';
import 'package:do_an_tot_nghiem/features/catalog/catalog_providers.dart';
import 'package:do_an_tot_nghiem/features/catalog/product_detail_screen.dart';
import 'package:do_an_tot_nghiem/models/catalog_item.dart';
import 'package:do_an_tot_nghiem/models/category.dart';
import 'package:do_an_tot_nghiem/models/inventory_stock.dart';
import 'package:do_an_tot_nghiem/models/product.dart';
import 'package:do_an_tot_nghiem/models/product_spec.dart';
import 'package:do_an_tot_nghiem/models/store_settings.dart';

void main() {
  group('Product Option & Cart Composite Key Unit Tests', () {
    test('ProductOption and ProductOptionChoice parse from Map correctly', () {
      final map = {
        'name': 'Dung lượng',
        'type': 'storage',
        'choices': [
          {'label': '128GB', 'price_diff': 0},
          {'label': '256GB', 'price_diff': 2500000},
          {'label': '512GB', 'price_diff': 6000000},
        ],
      };

      final option = ProductOption.fromMap(map);
      expect(option.name, 'Dung lượng');
      expect(option.type, 'storage');
      expect(option.choices.length, 3);
      expect(option.choices[0].label, '128GB');
      expect(option.choices[0].priceDiff, 0.0);
      expect(option.choices[1].label, '256GB');
      expect(option.choices[1].priceDiff, 2500000.0);
    });

    test('buildCartKey, getBaseProductId, and getCartKeyOptions work symmetrically', () {
      const productId = 'ip14-promax';
      final options = {'Màu sắc': 'Tím', 'Dung lượng': '256GB'};

      final key = buildCartKey(productId, options);
      expect(key.startsWith('ip14-promax::'), isTrue);

      final baseId = getBaseProductId(key);
      expect(baseId, 'ip14-promax');

      final parsedOptions = getCartKeyOptions(key);
      expect(parsedOptions['Màu sắc'], 'Tím');
      expect(parsedOptions['Dung lượng'], '256GB');
    });

    test('buildCartKey with empty options returns plain productId', () {
      const productId = 'macbook-pro';
      expect(buildCartKey(productId, {}), 'macbook-pro');
      expect(getBaseProductId('macbook-pro'), 'macbook-pro');
      expect(getCartKeyOptions('macbook-pro'), isEmpty);
    });
  });

  group('Product Detail Screen Variant Interaction Widget Tests', () {
    final testProduct = Product(
      id: 'phone-test',
      name: 'iPhone 14 Pro Max',
      sku: 'IP14PM',
      price: 24000000,
      categoryId: 'dien-thoai',
      isAvailable: true,
      options: const [
        ProductOption(
          name: 'Màu sắc',
          type: 'color',
          choices: [
            ProductOptionChoice(label: 'Tím', priceDiff: 0),
            ProductOptionChoice(label: 'Vàng', priceDiff: 0),
          ],
        ),
        ProductOption(
          name: 'Dung lượng',
          type: 'storage',
          choices: [
            ProductOptionChoice(label: '128GB', priceDiff: 0),
            ProductOptionChoice(label: '256GB', priceDiff: 2000000),
          ],
        ),
      ],
    );

    testWidgets('Displays option selector chips and updates price when selecting variant', (tester) async {
      tester.view.physicalSize = const Size(1400, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final router = GoRouter(
        initialLocation: '/product/phone-test',
        routes: [
          GoRoute(
            path: '/product/:id',
            builder: (_, __) => const ProductDetailScreen(productId: 'phone-test'),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            productProvider.overrideWith((ref, id) async => testProduct),
            productStockProvider.overrideWith((ref, id) => Stream.value(
                  const InventoryStock(productId: 'phone-test', stockOnHand: 10),
                )),
            categoriesProvider.overrideWith(
              (ref) => Stream.value([Category(id: 'dien-thoai', name: 'Điện thoại')]),
            ),
            productSpecsProvider.overrideWith((ref, id) async => <ProductSpec>[]),
            relatedProductsProvider.overrideWith((ref, args) => const AsyncData(<CatalogItem>[])),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );

      await tester.pumpAndSettle();

      // Check initial price 24.000.000 đ
      expect(find.text('Chọn Màu sắc:'), findsOneWidget);
      expect(find.text('Chọn Dung lượng:'), findsOneWidget);
      expect(find.text('Tím'), findsOneWidget);
      expect(find.text('Vàng'), findsOneWidget);
      expect(find.text('128GB'), findsOneWidget);
      expect(find.text('256GB'), findsOneWidget);
      expect(find.text('24.000.000₫'), findsWidgets);

      // Tap on '256GB' variant chip (+2.000.000 đ)
      await tester.tap(find.text('256GB'));
      await tester.pumpAndSettle();

      // Price should update dynamically to 26.000.000 đ
      expect(find.text('26.000.000₫'), findsWidgets);
    });
  });
}
