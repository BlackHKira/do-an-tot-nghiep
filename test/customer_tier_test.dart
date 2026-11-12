import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:do_an_tot_nghiem/core/customer_tier.dart';
import 'package:do_an_tot_nghiem/core/firebase_providers.dart';
import 'package:do_an_tot_nghiem/features/account/account_screen.dart';
import 'package:do_an_tot_nghiem/features/cart/cart_controller.dart';
import 'package:do_an_tot_nghiem/features/cart/cart_screen.dart';
import 'package:do_an_tot_nghiem/features/catalog/catalog_providers.dart';
import 'package:do_an_tot_nghiem/features/orders/order_providers.dart';
import 'package:do_an_tot_nghiem/models/inventory_stock.dart';
import 'package:do_an_tot_nghiem/models/order.dart';
import 'package:do_an_tot_nghiem/models/product.dart';
import 'package:do_an_tot_nghiem/models/store_settings.dart';
import 'package:do_an_tot_nghiem/repositories/cart_repository.dart';

class _NoopCartRepo extends CartRepository {}

Order _makeOrder(
  String id,
  num total, {
  OrderStatus status = OrderStatus.completed,
}) {
  return Order(
    id: id,
    userId: 'u1',
    status: status,
    paymentMethod: PaymentMethod.cod,
    paymentStatus: PaymentStatus.paid,
    subtotal: total,
    deliveryFee: 0,
    total: total,
    shipping: const ShippingInfo(
      receiverName: 'Khach Hang',
      phone: '0987654321',
      addressLine: 'Ha Noi',
      district: 'Cau Giay',
      city: 'Ha Noi',
    ),
    createdAt: DateTime(2026, 11, 10),
  );
}

void main() {
  group('CustomerLoyaltyProgress, AccountScreen & CartScreen Tier Benefits', () {
    test('tinh dung hang Vang, chiet khau 2%, freeship va so tien con thieu len VIP Kim Cuong', () {
      final progress = CustomerLoyaltyProgress.fromOrders([
        _makeOrder('o1', 10000000),
        _makeOrder('o2', 16470001),
      ]);

      expect(progress.currentTier, CustomerTier.gold);
      expect(progress.validSpent, 26470001);
      expect(progress.nextSpendTier, CustomerTier.vip);
      expect(progress.remainingToNextTier, 50000000 - 26470001);
      expect(progress.progressCalloutText, contains('23.529.999₫'));
      expect(progress.progressCalloutText, contains('VIP Kim Cương'));

      // Hạng Vàng giảm 2% (tối đa 400.000₫) và Freeship mọi đơn hàng
      expect(progress.currentTier.calculateTierDiscount(5000000), 100000);
      expect(progress.currentTier.calculateTierDiscount(30000000), 400000);
      expect(progress.currentTier.isFreeShipping(500000), isTrue);

      // Đặc cách nâng hạng VIP Override
      final overridden = CustomerLoyaltyProgress.fromOrders(
        const [],
        tierOverride: 'vip',
      );
      expect(overridden.currentTier, CustomerTier.vip);
      expect(overridden.isOverridden, isTrue);
    });

    testWidgets('AccountScreen hien the hang thanh vien, thanh tien do va popup quyen loi', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1024, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final router = GoRouter(
        initialLocation: '/account',
        routes: [
          GoRoute(path: '/account', builder: (_, __) => const AccountScreen()),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith((ref) => Stream.value(null)),
            cartRepositoryProvider.overrideWithValue(_NoopCartRepo()),
            storeSettingsProvider.overrideWith(
              (ref) => Stream.value(const StoreSettings()),
            ),
            myOrdersProvider.overrideWith(
              (ref) => Stream.value([
                _makeOrder('o1', 10000000),
                _makeOrder('o2', 16470001),
              ]),
            ),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('account-membership-card')), findsOneWidget);
      expect(find.byKey(const ValueKey('account-tier-progress-bar')), findsOneWidget);
      expect(find.text('Hạng Vàng'), findsWidgets);
      expect(
        find.textContaining('Còn thiếu 23.529.999₫ nữa để thăng hạng VIP Kim Cương'),
        findsOneWidget,
      );

      // Mở popup xem bảng quyền lợi các hạng
      await tester.tap(find.byKey(const ValueKey('account-tier-benefits-btn')));
      await tester.pumpAndSettle();
      expect(find.text('Bảng Hạng Thành Viên & Đặc Quyền'), findsOneWidget);
      expect(find.text('VIP Kim Cương'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('CartScreen tu dong ap dung chiet khau -2% va Freeship cho khach Hang Vang', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final router = GoRouter(
        initialLocation: '/cart',
        routes: [
          GoRoute(path: '/cart', builder: (_, __) => const CartScreen()),
        ],
      );
      addTearDown(router.dispose);

      const sampleProduct = Product(
        id: 'p1',
        name: 'Chuot Gaming DHH',
        sku: 'MOUSE-01',
        price: 1000000,
        categoryId: 'gaming-gear',
        isAvailable: true,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith((ref) => Stream.value(null)),
            cartRepositoryProvider.overrideWithValue(_NoopCartRepo()),
            productProvider.overrideWith((ref, id) async => sampleProduct),
            productStockProvider.overrideWith(
              (ref, id) => Stream.value(
                const InventoryStock(
                  productId: 'p1',
                  stockOnHand: 10,
                  stockAvailable: 10,
                ),
              ),
            ),
            productImageProvider.overrideWith((ref, id) => Stream.value(null)),
            myOrdersProvider.overrideWith(
              (ref) => Stream.value([
                _makeOrder('o1', 25000000),
              ]),
            ),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(CartScreen)),
      );
      await container.read(cartSelectionProvider.notifier).future;
      await container.read(cartProvider.notifier).replaceAll([
        const CartEntry(productId: 'p1', quantity: 1),
      ]);
      await container.read(cartSelectionProvider.notifier).selectAll(['p1']);
      await tester.pumpAndSettle();

      // Đơn 1.000.000₫ của khách Hạng Vàng được giảm 2% (-20.000₫) và Miễn phí (Hạng Vàng) dù dưới 5 triệu!
      expect(find.text('Ưu đãi Hạng Vàng (-2%)'), findsOneWidget);
      expect(find.text('-20.000₫'), findsOneWidget);
      expect(find.text('Miễn phí (Hạng Vàng)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
