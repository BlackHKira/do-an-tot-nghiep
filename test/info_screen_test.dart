import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:do_an_tot_nghiem/features/info/info_screen.dart';
import 'package:do_an_tot_nghiem/models/info_topic.dart';

void main() {
  group('InfoScreen - Các chủ đề thông tin tĩnh', () {
    testWidgets('hiển thị chủ đề Giới thiệu (about) đúng theo prototype',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(body: InfoScreen(topicId: 'about')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Giới thiệu'), findsAtLeastNWidgets(1));
      expect(find.text('Cam kết của chúng tôi'), findsOneWidget);
      expect(find.text('Xem danh mục sản phẩm'), findsOneWidget);
      expect(find.text('NỘI DUNG KHÁC'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('hiển thị chủ đề Tuyển dụng (careers) với danh sách việc làm',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(body: InfoScreen(topicId: 'careers')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tuyển dụng'), findsAtLeastNWidgets(1));
      expect(find.text('Nhân viên bán hàng'), findsOneWidget);
      expect(find.text('Nhân viên kho'), findsOneWidget);
      expect(find.text('4 – 5 triệu/tháng'), findsOneWidget);
      expect(find.text('Ứng tuyển ngay'), findsOneWidget);
    });

    testWidgets('hiển thị Chính sách bảo hành (warranty) với bảng thời hạn',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(body: InfoScreen(topicId: 'warranty')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Chính sách bảo hành'), findsAtLeastNWidgets(1));
      expect(find.text('Thời hạn bảo hành theo nhóm hàng'), findsOneWidget);
      expect(find.text('Điện thoại, máy tính bảng'), findsOneWidget);
      expect(find.text('Gọi hotline bảo hành'), findsOneWidget);
    });

    testWidgets('hiển thị Đổi trả 7 ngày (return7) với 2 khối điều kiện',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(body: InfoScreen(topicId: 'return7')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Đổi trả 7 ngày'), findsAtLeastNWidgets(1));
      expect(find.text('✅ Được đổi trả khi'), findsOneWidget);
      expect(find.text('⛔ Không áp dụng khi'), findsOneWidget);
    });

    testWidgets('hiển thị Hướng dẫn thanh toán (payguide) và Tra cứu (track)',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(body: InfoScreen(topicId: 'payguide')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Hai hình thức thanh toán'), findsOneWidget);
      expect(find.text('Thông tin tài khoản thụ hưởng'), findsOneWidget);
      expect(find.text('MBBank'), findsOneWidget);
    });

    testWidgets('bấm nút trong sidebar chuyển chủ đề thông tin',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final router = GoRouter(
        initialLocation: '/info/about',
        routes: [
          GoRoute(
            path: '/info/:topic',
            builder: (context, state) => InfoScreen(
              topicId: state.pathParameters['topic'] ?? 'about',
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Giới thiệu'), findsAtLeastNWidgets(1));

      // Bấm vào "Liên hệ" trong sidebar
      final contactLink = find.widgetWithText(InkWell, 'Liên hệ');
      expect(contactLink, findsOneWidget);
      await tester.tap(contactLink);
      await tester.pumpAndSettle();

      expect(find.text('Thông tin liên hệ'), findsOneWidget);
      expect(find.text('cuaHangDHH@gmail.com'), findsOneWidget);
    });

    testWidgets('chuyển chủ đề thông tin tự động cuộn lên đầu trang (offset = 0)',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 500);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final router = GoRouter(
        initialLocation: '/info/about',
        routes: [
          GoRoute(
            path: '/info/:topic',
            builder: (context, state) {
              final topic = state.pathParameters['topic'] ?? 'about';
              return InfoScreen(
                key: ValueKey(topic),
                topicId: topic,
              );
            },
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      // Cuộn xuống
      final scrollable = find.byType(Scrollable).first;
      await tester.drag(scrollable, const Offset(0, -120));
      await tester.pumpAndSettle();

      final scrollState = tester.state<ScrollableState>(scrollable);
      expect(scrollState.position.pixels, greaterThan(50));

      // Bấm chuyển sang Tuyển dụng
      final careersLink = find.widgetWithText(InkWell, 'Tuyển dụng');
      expect(careersLink, findsOneWidget);
      await tester.tap(careersLink);
      await tester.pumpAndSettle();

      // Đã chuyển sang Tuyển dụng và cuộn về đầu trang (offset = 0)
      final newScrollable = find.byType(Scrollable).first;
      final newScrollState = tester.state<ScrollableState>(newScrollable);
      expect(newScrollState.position.pixels, equals(0.0));
      expect(find.text('Tuyển dụng'), findsAtLeastNWidgets(1));
    });
  });
}

