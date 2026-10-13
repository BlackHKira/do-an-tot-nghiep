import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:do_an_tot_nghiem/features/catalog/catalog_providers.dart';
import 'package:do_an_tot_nghiem/features/catalog/home_screen.dart';
import 'package:do_an_tot_nghiem/features/shell/app_header.dart';
import 'package:do_an_tot_nghiem/features/shell/customer_shell.dart';
import 'package:do_an_tot_nghiem/models/category.dart';
import 'package:do_an_tot_nghiem/models/product.dart';

/// 11 danh mục thật của cửa hàng — đủ để hàng nav lệch hàng.
final _categories = <Category>[
  for (final entry in {
    'dien-thoai': ('Điện thoại', 1),
    'laptop': ('Laptop', 2),
    'may-tinh-bang': ('Máy tính bảng', 3),
    'linh-kien-pc': ('Linh kiện máy tính', 4),
    'pc-nguyen-bo': ('PC nguyên bộ', 5),
    'man-hinh': ('Màn hình', 6),
    'gaming-gear': ('Gaming Gear', 7),
    'am-thanh': ('Tai nghe & Loa', 8),
    'camera': ('Máy ảnh & Camera', 9),
    'smartwatch': ('Đồng hồ thông minh', 10),
    'phu-kien': ('Phụ kiện', 11),
  }.entries)
    Category(id: entry.key, name: entry.value.$1, sortOrder: entry.value.$2),
];

Product _product(String id, String categoryId) => Product(
      id: id,
      name: 'Sản phẩm $id',
      sku: 'SKU-$id',
      price: 1000000,
      categoryId: categoryId,
      isAvailable: true,
    );

void main() {
  group('Hàng danh mục trên header web', () {
    testWidgets('11 danh mục nằm gọn trên một hàng, không tràn dọc',
        (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WebCategoryNav(categories: _categories),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Trước đây mỗi nút giãn hết bề rộng nên 11 nút thành 11 dòng, cao
      // lệch ~440px và đẩy hết nội dung màn ra ngoài khung nhìn.
      expect(tester.takeException(), isNull, reason: 'không được tràn layout');
      expect(find.text('LAPTOP'), findsOneWidget);
      expect(find.text('PHỤ KIỆN'), findsOneWidget);

      final navHeight = tester.getSize(find.byType(WebCategoryNav)).height;
      expect(
        navHeight,
        lessThan(120),
        reason: 'cao 1–2 hàng nút, không phải 11 hàng',
      );
    });

    testWidgets('nút danh mục ôm sát chữ, không chiếm hết bề rộng',
        (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: WebCategoryNav(categories: _categories)),
        ),
      );
      await tester.pumpAndSettle();

      final navWidth = tester.getSize(find.byType(WebCategoryNav)).width;
      final laptopWidth = tester.getSize(find.text('LAPTOP')).width;

      expect(
        laptopWidth,
        lessThan(navWidth / 4),
        reason: 'nút phải ôm chữ, không phải chiếm cả hàng',
      );
    });
  });

  group('CustomerShell bảo toàn chỗ cho nội dung', () {
    testWidgets('nội dung màn vẫn có chiều cao dù header dài',
        (tester) async {
      // Lỗi tràn nằm trong Column của shell: Expanded bị ép về 0 nên màn
      // trong không còn chỗ vẽ, nhìn ra như "màn trắng trống". Dùng khung cao
      // để dải sản phẩm nằm ngay trong tầm nhìn, khỏi phải cuộn.
      tester.view.physicalSize = const Size(1400, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const CustomerShell(child: HomeScreen()),
          ),
          GoRoute(path: '/category', builder: (context, state) => const Scaffold()),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            categoriesProvider.overrideWith((ref) => Stream.value(_categories)),
            categoryShowcaseStreamProvider.overrideWith(
              (ref, args) => Stream<List<Product>>.value(
                args.categoryId == 'dien-thoai'
                    ? [_product('a', 'dien-thoai'), _product('b', 'dien-thoai')]
                    : const <Product>[],
              ),
            ),
            // Không override `categoryShowcaseProvider` — nếu override nó thì
            // dải luôn rỗng và test thành vô nghĩa. Chỉ override luồng stream.
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);

      // Nội dung màn phải còn chỗ, và sản phẩm phải vẽ được. Trước khi sửa,
      // hàng danh mục tràn ~440px khiến Expanded bị ép về 0 → trang trắng.
      final homeBox = tester.getRect(find.byType(HomeScreen));
      expect(
        homeBox.height,
        greaterThan(200),
        reason: 'màn trong còn chỗ vẽ, không bị header ép xuống 0',
      );
      expect(find.text('FLASH SALE 12 GIỜ'), findsOneWidget);

      // Sản phẩm phải vẽ được, không chỉ có banner.
      expect(find.text('Sản phẩm a'), findsOneWidget);
      expect(find.text('Sản phẩm b'), findsOneWidget);
    });
  });
}