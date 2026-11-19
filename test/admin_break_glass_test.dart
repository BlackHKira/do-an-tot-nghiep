// test/admin_break_glass_test.dart
// Kiểm thử màn Can thiệp Ngoại lệ (Break-Glass Override):
// 1. Tab Giá Sản phẩm: chỉ cho nhập số (chặn chuỗi chữ như "1 tỏi"), tự định dạng hàng nghìn.
// 2. Tab Tồn kho: chỉ cho nhập số nguyên (chặn chữ/khoảng trắng như "50 cái").

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:do_an_tot_nghiem/core/firebase_providers.dart';
import 'package:do_an_tot_nghiem/features/admin/admin_break_glass_screen.dart';
import 'package:do_an_tot_nghiem/models/order.dart';
import 'package:do_an_tot_nghiem/models/product.dart';

void main() {
  testWidgets('Break-Glass Gia moi va Ton kho chi cho phep nhap chuoi so', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    const mockProducts = [
      Product(
        id: 'p_acer',
        name: 'Acer Aspire 7 (Core i5-12450H / RTX 2050)',
        sku: 'A7-I5',
        price: 1,
        categoryId: 'laptop',
        isAvailable: true,
      ),
      Product(
        id: 'p_nitro',
        name: 'Acer Nitro V15',
        sku: 'NITRO-V15',
        price: 32490000,
        categoryId: 'laptop',
        isAvailable: true,
      ),
    ];

    final mockInventory = [
      {'product': mockProducts[0], 'stock': 12},
      {'product': mockProducts[1], 'stock': 5},
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream.value(null)),
          breakGlassProductsProvider.overrideWith((ref) => Stream.value(mockProducts)),
          breakGlassInventoryProvider.overrideWith((ref) async => mockInventory),
          breakGlassOrdersProvider.overrideWith((ref) => Stream.value(const <Order>[])),
        ],
        child: const MaterialApp(home: AdminBreakGlassScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // Chọn Acer Aspire 7 -> Giá mới khởi tạo '1'
    await tester.tap(find.text('Acer Aspire 7 (Core i5-12450H / RTX 2050)'));
    await tester.pumpAndSettle();

    Finder priceFieldFinder = find.widgetWithText(TextField, 'Giá mới (VNĐ) *');
    expect(priceFieldFinder, findsOneWidget);
    expect(tester.widget<TextField>(priceFieldFinder).controller!.text, '1');

    // Nhập chuỗi có chữ '1 tỏi' -> chỉ giữ phần số '1'
    await tester.enterText(priceFieldFinder, '1 tỏi');
    await tester.pump();
    expect(tester.widget<TextField>(priceFieldFinder).controller!.text, '1');

    // Nhập toàn chữ 'tỏi' -> rỗng
    await tester.enterText(priceFieldFinder, 'tỏi');
    await tester.pump();
    expect(tester.widget<TextField>(priceFieldFinder).controller!.text, '');

    // Nhập số hợp lệ -> tự format hàng nghìn
    await tester.enterText(priceFieldFinder, '15000000');
    await tester.pump();
    expect(tester.widget<TextField>(priceFieldFinder).controller!.text, '15.000.000');

    // Chọn sản phẩm giá cao -> prefill có dấu chấm hàng nghìn
    await tester.tap(find.text('Acer Nitro V15'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(priceFieldFinder).controller!.text, '32.490.000');

    // Chuyển sang Tab 2: Cưỡng chế Tồn kho
    await tester.tap(find.text('2. Cưỡng chế Tồn kho'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Acer Aspire 7 (Core i5-12450H / RTX 2050)'));
    await tester.pumpAndSettle();

    final stockFieldFinder = find.widgetWithText(TextField, 'Số lượng tồn mới (cái) *');
    expect(stockFieldFinder, findsOneWidget);
    expect(tester.widget<TextField>(stockFieldFinder).controller!.text, '12');

    await tester.enterText(stockFieldFinder, '50 cái');
    await tester.pump();
    expect(tester.widget<TextField>(stockFieldFinder).controller!.text, '50');

    await tester.enterText(stockFieldFinder, 'abc');
    await tester.pump();
    expect(tester.widget<TextField>(stockFieldFinder).controller!.text, '');
  });
}

