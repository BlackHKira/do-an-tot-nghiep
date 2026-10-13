import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:do_an_tot_nghiem/features/cart/cart_screen.dart';
import 'package:do_an_tot_nghiem/features/catalog/catalog_providers.dart';
import 'package:do_an_tot_nghiem/features/catalog/home_screen.dart';
import 'package:do_an_tot_nghiem/features/shell/customer_shell.dart';
import 'package:do_an_tot_nghiem/features/shell/screen_with_footer.dart';
import 'package:do_an_tot_nghiem/features/shell/web_footer.dart';
import 'package:do_an_tot_nghiem/models/category.dart';

/// Khung nhìn web thật của người dùng.
const _desktop = Size(1919, 1027);

void main() {
  group('Footer luôn hiện đủ, không có nút bật/tắt', () {
    testWidgets('hiện trọn 4 cột ngay khi mở', (tester) async {
      tester.view.physicalSize = _desktop;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: Scaffold(body: WebFooter())),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Về DHHShop'), findsOneWidget);
      expect(find.text('Hỗ trợ khách hàng'), findsOneWidget);
      expect(find.text('Thông tin cửa hàng'), findsOneWidget);
      expect(find.text('Giới thiệu'), findsOneWidget);
      expect(find.text('Tra cứu đơn hàng'), findsOneWidget);

      // Đã bỏ cơ chế thu gọn — không còn dấu hiệu nút bật/tắt.
      expect(find.widgetWithText(TextButton, 'Thu gọn'), findsNothing);
      expect(find.widgetWithText(TextButton, 'Thông tin cửa hàng'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('không tràn layout ở khung hẹp 2 cột', (tester) async {
      tester.view.physicalSize = const Size(800, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: Scaffold(body: WebFooter())),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Về DHHShop'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'không được tràn layout');
    });
  });

  group('Footer thuộc màn, không thuộc shell', () {
    testWidgets('CustomerShell không chứa WebFooter', (tester) async {
      tester.view.physicalSize = _desktop;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            categoriesProvider.overrideWith((ref) => Stream.value(<Category>[])),
          ],
          child: const MaterialApp(
            home: CustomerShell(child: Scaffold(body: Text('màn con'))),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Gắn footer vào shell thì nó bị ghim đáy khung nhìn và màn nào đã tự
      // có footer lại hiện hai cái — đó là lỗi đã gặp.
      expect(find.byType(WebFooter), findsNothing);
    });

    testWidgets('màn có sẵn footer thì chỉ hiện đúng một cái', (tester) async {
      // Khung cao: `ListView` chỉ dựng phần con nằm trong tầm nhìn, footer
      // nằm cuối nên ở khung thấp sẽ chưa được dựng và finder tìm không thấy.
      tester.view.physicalSize = const Size(1919, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) =>
                const CustomerShell(child: HomeScreen()),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            categoriesProvider.overrideWith((ref) => Stream.value(<Category>[])),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(WebFooter), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('ScreenWithFooter bọc màn ngắn', () {
    testWidgets('màn stub có footer ở web và không có ở mobile',
        (tester) async {
      for (final size in <Size>[_desktop, const Size(420, 900)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(home: Scaffold(body: CartScreen())),
          ),
        );
        await tester.pumpAndSettle();

        final isDesktop = size.width >= 900;
        expect(
          find.byType(WebFooter),
          isDesktop ? findsOneWidget : findsNothing,
          reason: 'web $size có footer, mobile không',
        );
        expect(find.text('Giỏ hàng — chưa dựng (bước 4)'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('footer cuộn cùng nội dung chứ không ghim đáy', (tester) async {
      // Khung phải ngắn hơn tổng nội dung + footer, nếu không `ListView` không
      // có gì để cuộn và footer vẫn đứng yên ở mép dưới — đúng như ghim.
      tester.view.physicalSize = const Size(1919, 420);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: Scaffold(body: CartScreen())),
        ),
      );
      await tester.pumpAndSettle();

      final beforeScroll = tester.getRect(find.byType(WebFooter)).top;
      await tester.drag(find.byType(ScreenWithFooter), const Offset(0, -160));
      await tester.pumpAndSettle();
      final afterScroll = tester.getRect(find.byType(WebFooter)).top;

      expect(afterScroll, lessThan(beforeScroll));
    });
  });
}