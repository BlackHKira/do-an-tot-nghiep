import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:do_an_tot_nghiem/core/firebase_providers.dart';
import 'package:do_an_tot_nghiem/core/theme.dart';
import 'package:do_an_tot_nghiem/features/cart/cart_controller.dart';
import 'package:do_an_tot_nghiem/features/catalog/catalog_providers.dart';
import 'package:do_an_tot_nghiem/features/catalog/product_detail_screen.dart';
import 'package:do_an_tot_nghiem/models/category.dart';
import 'package:do_an_tot_nghiem/models/inventory_stock.dart';
import 'package:do_an_tot_nghiem/models/product.dart';
import 'package:do_an_tot_nghiem/models/product_review.dart';
import 'package:do_an_tot_nghiem/models/product_spec.dart';
import 'package:do_an_tot_nghiem/models/store_settings.dart';

void main() {
  const laptop = Product(
    id: 'acer-nitro-v',
    name: 'Acer Nitro V (Ryzen 7 / RTX 3050)',
    sku: 'ACER-NV',
    price: 21990000,
    categoryId: 'laptop',
    isAvailable: true,
  );

  const addonMouse = Product(
    id: 'chuot-logitech-mx',
    name: 'Chuột Logitech MX Master 3S',
    sku: 'LOGI-MX3S',
    price: 2290000,
    categoryId: 'phu-kien',
    isAvailable: true,
  );

  const detailedSpecs = <ProductSpec>[
    ProductSpec(key: 'ai_chip', value: '194 TOPs'),
    ProductSpec(key: 'gpu', value: 'NVIDIA GeForce RTX 3050 6GB GDDR6'),
    ProductSpec(key: 'os', value: 'Windows 11 Home Single Language'),
    ProductSpec(key: 'cpu', value: 'AMD Ryzen 7 7735HS (8 lõi / 16 luồng)'),
    ProductSpec(key: 'ram', value: '16GB'),
    ProductSpec(key: 'ram_type', value: 'DDR5 Up to 4800 MT/s'),
    ProductSpec(key: 'ram_slots', value: '2 khe (nâng cấp tối đa 96GB)'),
    ProductSpec(key: 'rom', value: '512GB PCIe NVMe SSD'),
    ProductSpec(key: 'refresh_rate', value: '180 Hz'),
    ProductSpec(key: 'panel', value: 'Tấm nền IPS'),
    ProductSpec(key: 'screen', value: '15.6 inches'),
    ProductSpec(key: 'resolution', value: '1920 x 1080 pixels (FullHD)'),
    ProductSpec(key: 'battery', value: '57Whr 4-cell Li-ion, 135W Adapter'),
    ProductSpec(key: 'weight', value: '2.1 kg'),
  ];

  Future<void> pumpDetail(
    WidgetTester tester, {
    List<ProductReview> reviews = const [],
  }) async {
    tester.view.physicalSize = const Size(1440, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final router = GoRouter(
      initialLocation: '/product/${laptop.id}',
      routes: [
        GoRoute(
          path: '/product/:productId',
          builder: (_, _) => const ProductDetailScreen(productId: 'acer-nitro-v'),
        ),
        GoRoute(
          path: '/category',
          builder: (_, _) => const Scaffold(body: Text('Danh mục')),
        ),
        GoRoute(
          path: '/login',
          builder: (_, _) => const Scaffold(body: Text('Đăng nhập')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          productProvider.overrideWith((ref, id) async => laptop),
          productSpecsProvider.overrideWith((ref, id) async => detailedSpecs),
          productImageProvider.overrideWith((ref, id) => Stream.value(null)),
          productStockProvider.overrideWith(
            (ref, id) => Stream.value(
              const InventoryStock(
                productId: 'acer-nitro-v',
                stockOnHand: 10,
                stockAvailable: 10,
              ),
            ),
          ),
          categoriesProvider.overrideWith(
            (ref) => Stream.value(const [
              Category(id: 'laptop', name: 'Laptop', sortOrder: 1),
            ]),
          ),
          categoryShowcaseStreamProvider.overrideWith(
            (ref, args) => Stream.value(
              args.categoryId == 'phu-kien'
                  ? const [addonMouse]
                  : const <Product>[],
            ),
          ),
          inventoryStreamProvider.overrideWith(
            (ref) => Stream.value(const <String, InventoryStock>{
              'chuot-logitech-mx': InventoryStock(
                productId: 'chuot-logitech-mx',
                stockOnHand: 12,
                stockAvailable: 12,
              ),
            }),
          ),
          productReviewsProvider.overrideWith(
            (ref, id) => Stream.value(reviews),
          ),
          authStateProvider.overrideWith((ref) => Stream<User?>.value(null)),
          storeSettingsProvider.overrideWith(
            (ref) => Stream.value(const StoreSettings()),
          ),
        ],
        child: MaterialApp.router(
          theme: AppTokens.light(),
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Full specs modal groups detailed specs and opens on Xem tất cả',
      (tester) async {
    await pumpDetail(tester);

    expect(find.text('Xem tất cả >'), findsOneWidget);
    expect(find.text('Xem cấu hình chi tiết (14 thông số)'), findsOneWidget);

    await tester.tap(find.text('Xem tất cả >'));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.text('Cấu hình & Bộ nhớ'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.text('Màn hình'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.text('Pin & Sạc'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.text('194 TOPs'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.text('180 Hz'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Companion add-ons card adds item directly to cart',
      (tester) async {
    await pumpDetail(tester);

    expect(find.text('Phụ kiện mua cùng'), findsOneWidget);
    expect(find.text('Chuột Logitech MX Master 3S'), findsOneWidget);

    await tester.ensureVisible(find.text('Thêm vào giỏ').first);
    await tester.tap(find.text('Thêm vào giỏ').first);
    await tester.pumpAndSettle(const Duration(seconds: 3));

    final container = ProviderScope.containerOf(
      tester.element(find.byType(ProductDetailScreen)),
    );
    expect(container.read(cartProvider)['chuot-logitech-mx'], 1);
  });

  testWidgets('Product reviews show empty state when no reviews exist',
      (tester) async {
    await pumpDetail(tester, reviews: const []);
    expect(
      find.text(
        'Chưa có đánh giá nào cho sản phẩm này. Hãy là người đầu tiên chia sẻ trải nghiệm!',
      ),
      findsOneWidget,
    );
    final promptFinder = find.text(
      'Bạn cần đăng nhập để gửi đánh giá cho sản phẩm này.',
    );
    expect(promptFinder, findsOneWidget);
    final promptSize = tester.getSize(promptFinder);
    expect(promptSize.width, greaterThan(120));
    expect(promptSize.height, lessThan(80));
    expect(find.widgetWithText(FilledButton, 'Đăng nhập'), findsOneWidget);
  });

  testWidgets('Product reviews show real reviews with calculated average',
      (tester) async {
    await pumpDetail(
      tester,
      reviews: [
        ProductReview(
          id: 'r1',
          productId: laptop.id,
          userId: 'u1',
          userName: 'Nguyễn Minh',
          rating: 5,
          comment: 'Máy chạy rất mát, màn 180Hz mượt.',
          createdAt: DateTime(2026, 12, 1),
        ),
        ProductReview(
          id: 'r2',
          productId: laptop.id,
          userId: 'u2',
          userName: 'Trần Anh',
          rating: 4,
          comment: 'Build ổn trong tầm giá.',
          createdAt: DateTime(2026, 12, 2),
        ),
      ],
    );

    expect(find.text('Đánh giá & Nhận xét (2)'), findsOneWidget);
    expect(find.text('4.5 / 5'), findsOneWidget);
    expect(find.text('Nguyễn Minh'), findsOneWidget);
    expect(find.text('Máy chạy rất mát, màn 180Hz mượt.'), findsOneWidget);
  });
}
