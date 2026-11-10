import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:do_an_tot_nghiem/features/catalog/catalog_providers.dart';
import 'package:do_an_tot_nghiem/features/shell/web_footer.dart';
import 'package:do_an_tot_nghiem/models/store_settings.dart';

/// Bọc cột thông tin cửa hàng với `settings/store` giả lập.
Future<void> pumpStoreColumn(
  WidgetTester tester, {
  required Map<String, dynamic>? storeData,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        storeSettingsProvider.overrideWith(
          (ref) => Stream.value(
            storeData == null ? null : StoreSettings.fromFirestore(storeData),
          ),
        ),
      ],
      child: const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: StoreInfoColumn()),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Bọc toàn bộ WebFooter với `settings/store` giả lập.
Future<void> pumpWebFooter(
  WidgetTester tester, {
  required Map<String, dynamic>? storeData,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        storeSettingsProvider.overrideWith(
          (ref) => Stream.value(
            storeData == null ? null : StoreSettings.fromFirestore(storeData),
          ),
        ),
      ],
      child: const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: WebFooter()),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('WebFooter', () {
    testWidgets('không chứa chuỗi 100 sản phẩm thật và đồ án chuyên ngành',
        (tester) async {
      await pumpWebFooter(
        tester,
        storeData: const {
          'name': 'DHHShop',
          'phone': '0886976868',
        },
      );

      // Đã xoá bỏ hoàn toàn theo yêu cầu người dùng
      expect(find.textContaining('100 sản phẩm thật'), findsNothing);
      expect(find.textContaining('đồ án chuyên ngành'), findsNothing);
      expect(find.textContaining('kho thật'), findsNothing);
    });

    testWidgets('hiển thị mô tả chân trang và copyright động khi admin cấu hình',
        (tester) async {
      await pumpWebFooter(
        tester,
        storeData: const {
          'name': 'DHHShop Store',
          'footer_description': 'Chuyên cung cấp thiết bị chính hãng bảo hành 24 tháng.',
          'copyright': '© 2026 DHHShop Store Inc. All rights reserved.',
        },
      );

      expect(
        find.text('Chuyên cung cấp thiết bị chính hãng bảo hành 24 tháng.'),
        findsOneWidget,
      );
      expect(
        find.text('© 2026 DHHShop Store Inc. All rights reserved.'),
        findsOneWidget,
      );
      expect(find.textContaining('đồ án'), findsNothing);
    });

    testWidgets('admin có thể ẩn khung bản đồ và ẩn badge cam kết',
        (tester) async {
      await pumpWebFooter(
        tester,
        storeData: const {
          'show_map': false,
          'footer_badge': '',
        },
      );

      expect(find.text('📍 Vị trí cửa hàng'), findsNothing);
      expect(find.text('Bản đồ sẽ được cập nhật.'), findsNothing);
      expect(find.text('🛡 Hàng chính hãng · tem bảo hành'), findsNothing);
    });
  });

  group('StoreInfoColumn', () {
    testWidgets('đọc địa chỉ, điện thoại, giờ mở cửa từ settings/store',
        (tester) async {
      await pumpStoreColumn(
        tester,
        storeData: const {
          'name': 'DHHShop',
          'phone': '0886976868',
          'address': '83–85 Thái Hà, Đống Đa, Hà Nội',
          'opening_hours': '08:00 – 20:00',
        },
      );

      expect(find.text('83–85 Thái Hà, Đống Đa, Hà Nội'), findsOneWidget);
      expect(find.text('0886976868'), findsOneWidget);
      expect(find.text('08:00 – 20:00'), findsOneWidget);
    });

    testWidgets('doc rỗng thì không hiện dòng dữ liệu nào', (tester) async {
      await pumpStoreColumn(tester, storeData: const {});

      expect(find.text('Thông tin cửa hàng'), findsOneWidget);
      expect(find.textContaining('Thái Hà'), findsNothing);
      expect(find.textContaining('088'), findsNothing);
      expect(find.textContaining('08:00'), findsNothing);
    });

    testWidgets('doc chưa tồn tại thì không rơi về dữ liệu mẫu nào',
        (tester) async {
      await pumpStoreColumn(tester, storeData: null);

      expect(find.text('Thông tin cửa hàng'), findsOneWidget);
      expect(find.textContaining('Hà Nội'), findsNothing);
      expect(find.textContaining('20:00'), findsNothing);
    });

    testWidgets('chỉ hiện trường nào có giá trị', (tester) async {
      await pumpStoreColumn(
        tester,
        storeData: const {'address': 'Số 1 Đường Lê Lợi'},
      );

      expect(find.text('Số 1 Đường Lê Lợi'), findsOneWidget);
      expect(find.textContaining('08:00'), findsNothing);
    });

    testWidgets('bản đồ vẽ tĩnh đã bỏ, khung chờ phải gọn', (tester) async {
      await pumpStoreColumn(tester, storeData: const {'address': 'Số 1'});

      expect(find.text('📍 Vị trí cửa hàng'), findsOneWidget);
      expect(find.text('Bản đồ sẽ được cập nhật.'), findsOneWidget);
      // Link chết và dòng giải thích cũ phải đi cùng CustomPainter.
      expect(find.text('Xem trên Google Maps ↗'), findsNothing);
      expect(find.textContaining('Sơ đồ vị trí trong prototype'), findsNothing);

      // Footer được ghim cố định ở đáy khung nhìn, nên mỗi 100px ở đây là
      // 100px bị cắt khỏi nội dung màn. Khung chờ bản đồ từng là ô vuông 1:1
      // cao 160px khiến footer chiếm hơn một nửa màn hình — phải giữ nhỏ.
      final title = tester.getRect(find.text('📍 Vị trí cửa hàng'));
      final caption = tester.getRect(find.text('Bản đồ sẽ được cập nhật.'));
      expect(
        caption.bottom - title.top,
        lessThan(150),
        reason: 'khối chờ bản đồ không được cao nuốt màn hình',
      );
    });
  });

  group('StoreSettings', () {
    test('thiếu trường thì ra chuỗi rỗng, không ném lỗi', () {
      final settings = StoreSettings.fromFirestore(const {'phone': '0123'});
      expect(settings.phone, '0123');
      expect(settings.address, '');
      expect(settings.openingHours, '');
      expect(settings.hasInfo, isTrue);
    });

    test('doc rỗng thì hasInfo là false', () {
      expect(StoreSettings.fromFirestore(const {}).hasInfo, isFalse);
    });
  });
}