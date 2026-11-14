// test/iphone14_promax_test.dart
// Verification test for iPhone 14 Pro Max dimensions (430x932, top: 59, bottom: 34).
// Validates CustomerShell, SellerShell, HomeScreen, ProductDetailScreen, and CartScreen.

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:do_an_tot_nghiem/core/firebase_providers.dart';
import 'package:do_an_tot_nghiem/features/cart/cart_controller.dart';
import 'package:do_an_tot_nghiem/features/cart/cart_screen.dart';
import 'package:do_an_tot_nghiem/features/catalog/catalog_providers.dart';
import 'package:do_an_tot_nghiem/features/catalog/home_screen.dart';
import 'package:do_an_tot_nghiem/features/catalog/product_detail_screen.dart';
import 'package:do_an_tot_nghiem/features/seller/seller_shell.dart';
import 'package:do_an_tot_nghiem/features/shell/customer_shell.dart';
import 'package:do_an_tot_nghiem/models/catalog_item.dart';
import 'package:do_an_tot_nghiem/models/category.dart';
import 'package:do_an_tot_nghiem/models/inventory_stock.dart';
import 'package:do_an_tot_nghiem/models/product.dart';
import 'package:do_an_tot_nghiem/models/store_settings.dart';
import 'package:do_an_tot_nghiem/models/user_profile.dart';

const _kIPhone14ProMax = Size(430, 932);
const _kIPhone14ProMaxPadding = EdgeInsets.only(top: 59, bottom: 34);

class _FakeUser extends Fake implements User {
  @override
  final String uid;
  _FakeUser([this.uid = 'seller_123']);
}

class _FakeAuth extends Fake implements FirebaseAuth {
  @override
  User? get currentUser => _FakeUser('seller_123');
}

void _setupIPhone14ProMaxView(WidgetTester tester) {
  tester.view.physicalSize = _kIPhone14ProMax;
  tester.view.devicePixelRatio = 1.0;
  tester.view.padding = const FakeViewPadding(top: 59, bottom: 34);
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    tester.view.resetPadding();
  });
}

Widget _wrapWithIPhone14ProMax({
  required Widget child,
  List<dynamic> overrides = const [],
  List<Category>? categories,
  String initialLocation = '/',
}) {
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: initialLocation,
        builder: (context, state) => child,
      ),
      GoRoute(
        path: '/category',
        builder: (context, state) => const Scaffold(body: Text('Category')),
      ),
      GoRoute(
        path: '/cart',
        builder: (context, state) => const Scaffold(body: Text('Cart')),
      ),
      GoRoute(
        path: '/account',
        builder: (context, state) => const Scaffold(body: Text('Account')),
      ),
      GoRoute(
        path: '/seller/orders',
        builder: (context, state) => const Scaffold(body: Text('Seller Orders')),
      ),
      GoRoute(
        path: '/seller/products',
        builder: (context, state) => const Scaffold(body: Text('Seller Products')),
      ),
      GoRoute(
        path: '/seller/inventory',
        builder: (context, state) => const Scaffold(body: Text('Seller Inventory')),
      ),
      GoRoute(
        path: '/seller/revenue',
        builder: (context, state) => const Scaffold(body: Text('Seller Revenue')),
      ),
    ],
  );

  return MediaQuery(
    data: const MediaQueryData(
      size: _kIPhone14ProMax,
      padding: _kIPhone14ProMaxPadding,
      viewPadding: _kIPhone14ProMaxPadding,
      devicePixelRatio: 3.0,
    ),
    child: ProviderScope(
      overrides: [
        firebaseAuthProvider.overrideWithValue(_FakeAuth()),
        authStateProvider.overrideWith((ref) => Stream.value(null)),
        cartCountProvider.overrideWithValue(2),
        storeSettingsProvider.overrideWith((ref) => Stream.value(null)),
        categoriesProvider.overrideWith((ref) => Stream.value(categories ?? <Category>[])),
        ...overrides.cast(),
      ],
      child: MaterialApp.router(
        routerConfig: router,
      ),
    ),
  );
}

void main() {
  group('iPhone 14 Pro Max (430x932, top: 59, bottom: 34) Responsive UI Verification', () {
    testWidgets('1. CustomerShell renders Bottom Navigation Bar cleanly without overflow', (tester) async {
      _setupIPhone14ProMaxView(tester);

      await tester.pumpWidget(
        _wrapWithIPhone14ProMax(
          child: const CustomerShell(
            child: Scaffold(
              body: Center(child: Text('Customer Content')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('Trang chủ'), findsOneWidget);
      expect(find.text('Danh mục'), findsOneWidget);
      expect(find.text('Giỏ hàng'), findsOneWidget);
      expect(find.text('Tài khoản'), findsOneWidget);
    });

    testWidgets('2. SellerShell renders Seller Bottom Navigation Bar cleanly without overflow', (tester) async {
      _setupIPhone14ProMaxView(tester);

      final sellerProfile = const UserProfile(
        uid: 'seller_123',
        role: UserRole.seller,
        displayName: 'Nguyễn Quản Lý',
        email: 'seller@dhh.vn',
      );

      await tester.pumpWidget(
        _wrapWithIPhone14ProMax(
          initialLocation: '/seller/dashboard',
          overrides: [
            userProfileProvider('').overrideWith((ref) => Stream.value(sellerProfile)),
            userProfileProvider('seller_123').overrideWith((ref) => Stream.value(sellerProfile)),
          ],
          child: const SellerShell(
            child: Scaffold(
              body: Center(child: Text('Seller Dashboard Content')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('Tổng quan'), findsOneWidget);
      expect(find.text('Đơn hàng'), findsOneWidget);
      expect(find.text('Sản phẩm'), findsOneWidget);
      expect(find.text('Tồn kho'), findsOneWidget);
      expect(find.text('Doanh thu'), findsOneWidget);
    });

    testWidgets('3. HomeScreen renders promotional sections and trust rows cleanly without overflow', (tester) async {
      _setupIPhone14ProMaxView(tester);

      const mockCategories = [
        Category(id: 'laptop', name: 'Laptop Gaming', sortOrder: 1, isActive: true),
      ];

      await tester.pumpWidget(
        _wrapWithIPhone14ProMax(
          categories: mockCategories,
          overrides: [
            categoryShowcaseProvider((categoryId: 'laptop', excludeId: null))
                .overrideWithValue(const AsyncValue.data(<CatalogItem>[])),
          ],
          child: const CustomerShell(
            child: HomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('FLASH SALE 12 GIỜ'), findsOneWidget);
      expect(find.text('Chính hãng 100%'), findsOneWidget);
      expect(find.text('Giao trong 24h'), findsOneWidget);
    });

    testWidgets('4. ProductDetailScreen renders mobile buy bar cleanly without overflow', (tester) async {
      _setupIPhone14ProMaxView(tester);

      const testProduct = Product(
        id: 'p_test',
        name: 'iPhone 14 Pro Max 256GB Deep Purple Chính Hãng VN/A Màn Hình Dynamic Island',
        price: 27990000,
        categoryId: 'accessories',
        description: 'Điện thoại thông minh cao cấp chính hãng Apple với Dynamic Island.',
        images: ['https://example.com/item.png'],
        sku: 'IP14PM-256',
        isAvailable: true,
      );

      final overrides = [
        productProvider.overrideWith((ref, id) async => testProduct),
        productStockProvider.overrideWith(
          (ref, id) => Stream.value(const InventoryStock(
            productId: 'p_test',
            stockOnHand: 15,
            stockReserved: 1,
            stockAvailable: 14,
          )),
        ),
      ];

      await tester.pumpWidget(
        _wrapWithIPhone14ProMax(
          overrides: overrides,
          child: const CustomerShell(
            child: ProductDetailScreen(productId: 'p_test'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Mua ngay'), findsOneWidget);
      expect(find.text('🛒 Giỏ'), findsOneWidget);
    });

    testWidgets('5. CartScreen renders mobile action bar cleanly without overflow', (tester) async {
      _setupIPhone14ProMaxView(tester);

      await tester.pumpWidget(
        _wrapWithIPhone14ProMax(
          child: const CustomerShell(
            child: CartScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(CartScreen), findsOneWidget);
    });
  });
}
