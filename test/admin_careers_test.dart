// test/admin_careers_test.dart
// Kiểm thử phân hệ CMS Tuyển dụng & Biên tập nội dung DHHShop cho Admin và Khách hàng

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:do_an_tot_nghiem/features/admin/admin_content_screen.dart';
import 'package:do_an_tot_nghiem/features/admin/admin_settings_screen.dart';
import 'package:do_an_tot_nghiem/features/catalog/catalog_providers.dart';
import 'package:do_an_tot_nghiem/features/info/info_screen.dart';
import 'package:do_an_tot_nghiem/models/career_item.dart';
import 'package:do_an_tot_nghiem/models/store_settings.dart';
import 'package:do_an_tot_nghiem/repositories/admin_repository.dart';

void main() {
  group('CareerItem Model', () {
    test('fromFirestore parse đầy đủ dữ liệu', () {
      final item = CareerItem.fromFirestore('c1', {
        'title': 'Kỹ thuật viên phần cứng',
        'pay': '7 – 9 triệu/tháng',
        'description': 'Kiểm tra và sửa chữa điện thoại, laptop',
        'requirements': ['Có kinh nghiệm 1 năm', 'Nhiệt tình'],
        'status': 'active',
      });

      expect(item.id, 'c1');
      expect(item.title, 'Kỹ thuật viên phần cứng');
      expect(item.pay, '7 – 9 triệu/tháng');
      expect(item.description, 'Kiểm tra và sửa chữa điện thoại, laptop');
      expect(item.requirements.length, 2);
      expect(item.isActive, isTrue);
      expect(item.isPaused, isFalse);
    });

    test('fromFirestore dữ liệu rỗng hoặc lạ không làm sập', () {
      final item = CareerItem.fromFirestore('c2', {});
      expect(item.id, 'c2');
      expect(item.title, '');
      expect(item.pay, 'Thỏa thuận');
      expect(item.description, '');
      expect(item.requirements, isEmpty);
      expect(item.status, 'active');
      expect(item.isActive, isTrue);
    });

    test('trạng thái paused hoạt động đúng', () {
      final item = CareerItem.fromFirestore('c3', {
        'title': 'Kế toán kho',
        'status': 'paused',
      });
      expect(item.isActive, isFalse);
      expect(item.isPaused, isTrue);
    });

    test('toMap và copyWith hoạt động chuẩn xác', () {
      const item = CareerItem(
        id: 'c4',
        title: 'Nhân viên bán hàng',
        pay: '5 triệu',
        status: 'active',
      );

      final map = item.toMap();
      expect(map['title'], 'Nhân viên bán hàng');
      expect(map['pay'], '5 triệu');
      expect(map['status'], 'active');

      final updated = item.copyWith(status: 'paused', pay: '6 triệu');
      expect(updated.status, 'paused');
      expect(updated.pay, '6 triệu');
      expect(updated.title, 'Nhân viên bán hàng');
    });

    test('CareerRequirement parse, toggle và toRawString hoạt động chuẩn', () {
      final positiveReq = CareerRequirement.parse('biết đấm nhau');
      expect(positiveReq.text, 'biết đấm nhau');
      expect(positiveReq.isPositive, isTrue);
      expect(positiveReq.toRawString(), 'biết đấm nhau');

      final negativeReq = CareerRequirement.parse('[x] ko đc ngồi nhìn');
      expect(negativeReq.text, 'ko đc ngồi nhìn');
      expect(negativeReq.isPositive, isFalse);
      expect(negativeReq.toRawString(), '[x] ko đc ngồi nhìn');

      // Đổi trạng thái từ tích sang x đỏ
      final toggledToNegative = positiveReq.toggle();
      expect(toggledToNegative.isPositive, isFalse);
      expect(toggledToNegative.toRawString(), '[x] biết đấm nhau');

      // Đổi trạng thái từ x đỏ sang tích xanh
      final toggledToPositive = negativeReq.toggle();
      expect(toggledToPositive.isPositive, isTrue);
      expect(toggledToPositive.toRawString(), 'ko đc ngồi nhìn');

      // CareerItem.parsedRequirements
      const itemWithBoth = CareerItem(
        id: 'c5',
        title: 'Bảo vệ',
        requirements: ['Có bằng lái xe', '[x] hút thuốc trong giờ'],
      );
      expect(itemWithBoth.parsedRequirements.length, 2);
      expect(itemWithBoth.parsedRequirements[0].isPositive, isTrue);
      expect(itemWithBoth.parsedRequirements[0].text, 'Có bằng lái xe');
      expect(itemWithBoth.parsedRequirements[1].isPositive, isFalse);
      expect(itemWithBoth.parsedRequirements[1].text, 'hút thuốc trong giờ');
    });
  });

  group('StoreSettings Model - Cập nhật nội dung DHHShop', () {
    test('parse aboutIntro và commitments chuẩn', () {
      final settings = StoreSettings.fromFirestore({
        'name': 'DHHShop',
        'about_intro': 'Giới thiệu cửa hàng DHHShop chính hãng.',
        'commitments': [
          'Cam kết 100% chính hãng',
          'Bảo hành 1 đổi 1 trong 30 ngày',
        ],
      });

      expect(settings.aboutIntro, 'Giới thiệu cửa hàng DHHShop chính hãng.');
      expect(settings.commitments.length, 2);
      expect(settings.commitments[0], 'Cam kết 100% chính hãng');
    });

    test('default rỗng khi không có trường', () {
      final settings = StoreSettings.fromFirestore({});
      expect(settings.aboutIntro, '');
      expect(settings.commitments, isEmpty);
    });
  });

  group('InfoScreen - Tuyển dụng & Giới thiệu đồng bộ', () {
    testWidgets('hiển thị danh sách tin tuyển dụng từ careersStreamProvider',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final fakeCareers = [
        const CareerItem(
          id: 'job_1',
          title: 'Kỹ thuật viên Sửa chữa Điện tử',
          pay: '8 – 12 triệu/tháng',
          description: 'Hỗ trợ khách hàng kiểm tra linh kiện và máy móc',
          requirements: ['Kinh nghiệm sửa mạch', 'Cẩn thận'],
          status: 'active',
        ),
        const CareerItem(
          id: 'job_2',
          title: 'Nhân viên Chăm sóc Khách hàng',
          pay: '6 – 7 triệu/tháng',
          description: 'Trực tổng đài và hỗ trợ đơn hàng',
          requirements: ['Giao tiếp tốt'],
          status: 'paused',
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            careersStreamProvider.overrideWith((ref) => Stream.value(fakeCareers)),
          ],
          child: const MaterialApp(
            home: Scaffold(body: InfoScreen(topicId: 'careers')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Kiểm tra tin tuyển dụng từ Firestore
      expect(find.text('Kỹ thuật viên Sửa chữa Điện tử'), findsOneWidget);
      expect(find.text('8 – 12 triệu/tháng'), findsOneWidget);
      expect(find.text('Đang nhận hồ sơ'), findsOneWidget);
      expect(find.text('Ứng tuyển vị trí này'), findsOneWidget);

      expect(find.text('Nhân viên Chăm sóc Khách hàng'), findsOneWidget);
      expect(find.text('Tạm dừng nhận hồ sơ'), findsOneWidget);
      expect(
        find.text('(Vị trí này tạm ngưng nhận hồ sơ hoặc đã tuyển đủ)'),
        findsOneWidget,
      );
    });

    testWidgets('fallback về danh sách việc làm tĩnh nếu Firestore rỗng',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            careersStreamProvider.overrideWith((ref) => Stream.value([])),
          ],
          child: const MaterialApp(
            home: Scaffold(body: InfoScreen(topicId: 'careers')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Kiểm tra fallback sang việc làm mặc định
      expect(find.text('Nhân viên bán hàng'), findsOneWidget);
      expect(find.text('Nhân viên kho'), findsOneWidget);
    });

    testWidgets('hiển thị nội dung Giới thiệu & Cam kết cập nhật từ storeSettings',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      const customIntro =
          'DHHShop tự hào là hệ thống bán buôn bán lẻ điện tử uy tín hàng đầu.';
      const customCommitment = 'Đổi trả miễn phí không cần lý do trong 14 ngày.';

      const fakeSettings = StoreSettings(
        name: 'DHHShop Pro',
        aboutIntro: customIntro,
        commitments: [customCommitment],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storeSettingsProvider.overrideWith((ref) => Stream.value(fakeSettings)),
          ],
          child: const MaterialApp(
            home: Scaffold(body: InfoScreen(topicId: 'about')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(customIntro), findsOneWidget);
      expect(find.text(customCommitment), findsOneWidget);
    });

    testWidgets('hiển thị yêu cầu ứng viên với tích xanh (✓) và dấu x đỏ (✗)',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final fakeCareers = [
        const CareerItem(
          id: 'job_req_test',
          title: 'Nhân viên bán hàng',
          pay: '100 – 200 triệu/tháng',
          description: 'ngồi nhìn',
          requirements: ['biết đấm nhau', '[x] ko đc ngồi nhìn'],
          status: 'active',
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            careersStreamProvider.overrideWith((ref) => Stream.value(fakeCareers)),
          ],
          child: const MaterialApp(
            home: Scaffold(body: InfoScreen(topicId: 'careers')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nhân viên bán hàng'), findsOneWidget);
      expect(find.text('biết đấm nhau'), findsOneWidget);
      expect(find.text('ko đc ngồi nhìn'), findsOneWidget);
      expect(find.text('✓ '), findsAtLeastNWidgets(1));
      expect(find.text('✗ '), findsAtLeastNWidgets(1));
    });
  });

  group('AdminContentScreen - Quản trị Tuyển dụng & Nội dung', () {
    testWidgets('hiển thị đầy đủ tabs và danh sách tin tuyển dụng',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final fakeCareers = [
        const CareerItem(
          id: 'admin_job_1',
          title: 'Nhân viên Bán hàng Part-time',
          pay: '25k/giờ',
          description: 'Hỗ trợ ca tối',
          requirements: ['Nhanh nhẹn'],
          status: 'active',
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            careersStreamProvider.overrideWith((ref) => Stream.value(fakeCareers)),
            adminSettingsStreamProvider
                .overrideWith((ref) => Stream.value(const StoreSettings())),
          ],
          child: const MaterialApp(
            home: Scaffold(body: AdminContentScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Quản lý Tuyển dụng & Nội dung'), findsOneWidget);
      expect(find.text('Tin Tuyển Dụng'), findsOneWidget);
      expect(find.text('Giới thiệu & Chân trang (Footer)'), findsOneWidget);
      expect(find.text('Đăng Tin Mới'), findsOneWidget);

      expect(find.text('Nhân viên Bán hàng Part-time'), findsOneWidget);
      expect(find.text('25k/giờ'), findsOneWidget);
      expect(find.text('Đang tuyển dụng'), findsOneWidget);
    });

    testWidgets('bấm nút Đăng Tin Mới mở hộp thoại form tạo bài',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            careersStreamProvider.overrideWith((ref) => Stream.value([])),
            adminSettingsStreamProvider
                .overrideWith((ref) => Stream.value(const StoreSettings())),
          ],
          child: const MaterialApp(
            home: Scaffold(body: AdminContentScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Đăng Tin Mới'));
      await tester.pumpAndSettle();

      expect(find.text('Đăng Tin Tuyển Dụng Mới'), findsOneWidget);
      expect(find.text('Vị trí / Chức danh tuyển dụng *'), findsOneWidget);
      expect(find.text('Mức lương / Thu nhập *'), findsOneWidget);
      expect(find.text('Đăng Bài'), findsOneWidget);
    });

    testWidgets('hiển thị chip yêu cầu ứng viên với biểu tượng tích và x đỏ',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final fakeCareers = [
        const CareerItem(
          id: 'admin_job_reqs',
          title: 'nhân viên bán hàng',
          pay: '100 – 200 triệu/tháng',
          description: 'ngồi nhìn',
          requirements: ['biết đấm nhau', '[x] ko đc ngồi nhìn'],
          status: 'active',
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            careersStreamProvider.overrideWith((ref) => Stream.value(fakeCareers)),
            adminSettingsStreamProvider
                .overrideWith((ref) => Stream.value(const StoreSettings())),
          ],
          child: const MaterialApp(
            home: Scaffold(body: AdminContentScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('biết đấm nhau'), findsOneWidget);
      expect(find.text('ko đc ngồi nhìn'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_rounded), findsWidgets);
      expect(find.byIcon(Icons.cancel_rounded), findsWidgets);
    });
  });
}

