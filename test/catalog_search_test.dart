import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:do_an_tot_nghiem/core/firebase_providers.dart';
import 'package:do_an_tot_nghiem/features/cart/cart_controller.dart';
import 'package:do_an_tot_nghiem/features/catalog/catalog_providers.dart';
import 'package:do_an_tot_nghiem/features/shell/app_header.dart';
import 'package:do_an_tot_nghiem/models/category.dart';
import 'package:do_an_tot_nghiem/models/inventory_stock.dart';
import 'package:do_an_tot_nghiem/models/product.dart';
import 'package:do_an_tot_nghiem/models/store_settings.dart';
import 'package:do_an_tot_nghiem/repositories/catalog_repository.dart';

void main() {
  const sampleProducts = <Product>[
    Product(
      id: 'acer-aspire-7',
      name: 'Acer Aspire 7 (Core i5-12450H / RTX 2050)',
      sku: 'ACER-A7',
      price: 16990000,
      categoryId: 'laptop',
      isAvailable: true,
    ),
    Product(
      id: 'acer-nitro-v15',
      name: 'Acer Nitro V15 (Core i7-13650HX / RTX 4060)',
      sku: 'ACER-NV15',
      price: 32490000,
      categoryId: 'laptop',
      isAvailable: true,
    ),
    Product(
      id: 'macbook-air-m2',
      name: 'MacBook Air 13-inch M2',
      sku: 'APPLE-MBA-M2',
      price: 20990000,
      categoryId: 'laptop',
      isAvailable: true,
    ),
    Product(
      id: 'iphone-15-pro-max',
      name: 'iPhone 15 Pro Max',
      sku: 'APPLE-IP15PM',
      price: 34990000,
      categoryId: 'dien-thoai',
      isAvailable: true,
    ),
  ];

  group('CatalogRepository.filterProducts', () {
    test('matches with 1-2 characters like "ac" and "acer"', () {
      final res2 = CatalogRepository.filterProducts(sampleProducts, 'ac');
      expect(
        res2.map((p) => p.id),
        ['acer-aspire-7', 'acer-nitro-v15', 'macbook-air-m2'],
      );

      final res4 = CatalogRepository.filterProducts(sampleProducts, 'acer');
      expect(res4.map((p) => p.id), ['acer-aspire-7', 'acer-nitro-v15']);
    });

    test('matches multi-token queries regardless of adjacency', () {
      final res = CatalogRepository.filterProducts(sampleProducts, 'acer 4060');
      expect(res.map((p) => p.id), ['acer-nitro-v15']);
    });

    test('matches 2-char phone prefix "ip" and ranks startsWith first', () {
      final res = CatalogRepository.filterProducts(sampleProducts, 'ip');
      expect(res.map((p) => p.id), ['iphone-15-pro-max']);
    });
  });

  testWidgets('WebHeader shows live product suggestions after typing 2 chars',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          allCatalogProductsProvider.overrideWith((ref) async => sampleProducts),
          activeCategoriesProvider.overrideWithValue(
            const AsyncValue.data(<Category>[]),
          ),
          inventoryStreamProvider.overrideWith(
            (ref) => Stream.value(const <String, InventoryStock>{
              'acer-aspire-7': InventoryStock(
                productId: 'acer-aspire-7',
                stockOnHand: 10,
                stockReserved: 0,
                stockAvailable: 10,
              ),
            }),
          ),
          authStateProvider.overrideWith((ref) => Stream<User?>.value(null)),
          cartProvider.overrideWith(_EmptyCartNotifier.new),
          storeSettingsProvider.overrideWith(
            (ref) => Stream.value(const StoreSettings()),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                WebHeader(),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final searchField = find.byType(TextField);
    expect(searchField, findsOneWidget);

    await tester.tap(searchField, warnIfMissed: false);
    await tester.enterText(searchField, 'acer');
    await tester.pumpAndSettle();

    expect(find.textContaining('Acer Aspire 7'), findsOneWidget);
    expect(find.textContaining('Acer Nitro V15'), findsOneWidget);
    expect(find.textContaining('Xem tất cả 2 kết quả cho "acer"'), findsOneWidget);
  });
}

class _EmptyCartNotifier extends CartNotifier {
  @override
  Map<String, int> build() => const <String, int>{};
}
