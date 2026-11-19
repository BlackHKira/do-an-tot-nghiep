import 'package:do_an_tot_nghiem/features/catalog/catalog_providers.dart';
import 'package:do_an_tot_nghiem/features/seller/dialogs/seller_product_form_dialog.dart';
import 'package:do_an_tot_nghiem/models/category.dart';
import 'package:do_an_tot_nghiem/models/product_spec.dart';
import 'package:do_an_tot_nghiem/repositories/seller_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'SellerProductFormDialog chi chuyen tab khi an Tab, vuot ngang khong nhay tab',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      const sampleItem = SellerStockItem(
        productId: 'p1',
        productName: 'Acer Aspire 7 (Core i5-12450H / RTX 2050)',
        sku: 'ACER-A7',
        categoryId: 'laptop',
        price: 18990000,
        isAvailable: true,
        stockOnHand: 10,
        stockReserved: 0,
        stockAvailable: 10,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            categoriesProvider.overrideWith(
              (_) => Stream.value(const [
                Category(id: 'laptop', name: 'Laptop'),
              ]),
            ),
            productSpecsProvider('p1').overrideWith(
              (_) async => const <ProductSpec>[],
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SellerProductFormDialog(item: sampleItem),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Ban đầu đang ở tab "Thông tin & Ảnh".
      expect(find.byType(TabBarView), findsNothing);
      expect(find.text('Tải ảnh từ máy').hitTestable(), findsOneWidget);
      expect(
        find.text('Thêm thông số kỹ thuật tuỳ chỉnh').hitTestable(),
        findsNothing,
      );

      // Vuốt trái và vuốt phải trên nội dung form -> không được nhảy sang tab khác.
      await tester.drag(
        find.text('Album ảnh sản phẩm (Chạm vào ảnh để đặt làm Ảnh bìa)'),
        const Offset(-400, 0),
      );
      await tester.pumpAndSettle();
      expect(find.text('Tải ảnh từ máy').hitTestable(), findsOneWidget);
      expect(
        find.text('Thêm thông số kỹ thuật tuỳ chỉnh').hitTestable(),
        findsNothing,
      );

      await tester.drag(
        find.text('Album ảnh sản phẩm (Chạm vào ảnh để đặt làm Ảnh bìa)'),
        const Offset(400, 0),
      );
      await tester.pumpAndSettle();
      expect(find.text('Tải ảnh từ máy').hitTestable(), findsOneWidget);

      // Ấn vào tab "Thông số kỹ thuật" -> hiển thị đúng phần thông số.
      await tester.tap(find.text('Thông số kỹ thuật'));
      await tester.pumpAndSettle();
      expect(
        find.text('Thêm thông số kỹ thuật tuỳ chỉnh').hitTestable(),
        findsOneWidget,
      );
      expect(find.text('Tải ảnh từ máy').hitTestable(), findsNothing);

      // Vuốt ngang ở tab "Thông số kỹ thuật" -> vẫn giữ nguyên tab này.
      await tester.drag(
        find.text('Thêm thông số kỹ thuật tuỳ chỉnh'),
        const Offset(-400, 0),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Thêm thông số kỹ thuật tuỳ chỉnh').hitTestable(),
        findsOneWidget,
      );
      expect(find.text('Thêm nhóm tuỳ chọn').hitTestable(), findsNothing);

      // Ấn vào "Biến thể tuỳ chọn" rồi quay lại "Thông tin & Ảnh".
      await tester.tap(find.text('Biến thể tuỳ chọn'));
      await tester.pumpAndSettle();
      expect(find.text('Thêm nhóm tuỳ chọn').hitTestable(), findsOneWidget);

      await tester.tap(find.text('Thông tin & Ảnh'));
      await tester.pumpAndSettle();
      expect(find.text('Tải ảnh từ máy').hitTestable(), findsOneWidget);
      expect(
        find.text('Album ảnh sản phẩm (Chạm vào ảnh để đặt làm Ảnh bìa)')
            .hitTestable(),
        findsOneWidget,
      );
    },
  );
}

