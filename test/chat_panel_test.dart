import 'package:do_an_tot_nghiem/features/chat/chat_controller.dart';
import 'package:do_an_tot_nghiem/features/chat/chat_panel.dart';
import 'package:do_an_tot_nghiem/models/product.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _EchoService implements ChatService {
  @override
  Future<String> reply(List<ChatMessage> history) async => 'Bot: ${history.last.text}';
}

void main() {
  Future<void> pump(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [chatServiceProvider.overrideWithValue(_EchoService())],
      child: const MaterialApp(home: Scaffold(body: ChatPanel())),
    ));
  }

  testWidgets('ChatPanel hien loi chao, goi y va gui tin qua ChatService', (tester) async {
    await pump(tester, const Size(390, 844));
    expect(find.text(kChatWelcome), findsOneWidget);
    expect(find.text(kChatSuggestions.first), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Xin chao');
    await tester.tap(find.byTooltip('Gửi'));
    await tester.pumpAndSettle();

    expect(find.text('Xin chao'), findsOneWidget);
    expect(find.text('Bot: Xin chao'), findsOneWidget);
    expect(find.text(kChatSuggestions.first), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Bam goi y nhanh gui ngay va nut lam moi xoa hoi thoai', (tester) async {
    await pump(tester, const Size(380, 580));
    await tester.tap(find.text(kChatSuggestions[2]));
    await tester.pumpAndSettle();
    expect(find.text('Bot: ${kChatSuggestions[2]}'), findsOneWidget);

    await tester.tap(find.byTooltip('Cuộc trò chuyện mới'));
    await tester.pumpAndSettle();
    expect(find.text('Bot: ${kChatSuggestions[2]}'), findsNothing);
    expect(find.text(kChatWelcome), findsOneWidget);
  });

  testWidgets('ChatPanel cho phép bôi đen và copy tin nhắn', (tester) async {
    await pump(tester, const Size(420, 640));
    await tester.enterText(find.byType(TextField), 'Xin chao');
    await tester.tap(find.byTooltip('Gửi'));
    await tester.pumpAndSettle();

    expect(
      find.byWidgetPredicate((w) => w is SelectableText && w.data == 'Bot: Xin chao'),
      findsOneWidget,
    );
    expect(find.byTooltip('Sao chép câu trả lời'), findsWidgets);
    await tester.tap(find.byTooltip('Sao chép câu trả lời').last);
    await tester.pumpAndSettle();
    expect(find.text('Đã sao chép nội dung trả lời'), findsOneWidget);
  });

  group('matchChatRecommendedProducts', () {
    final catalog = [
      const Product(
        id: 'acer-a7',
        name: 'Acer Aspire 7 (Core i5-12450H / RTX 2050)',
        sku: 'ACER-A7',
        categoryId: 'laptop',
        price: 10000,
        isAvailable: true,
      ),
      const Product(
        id: 'ugreen-rca',
        name: 'Dây Cáp Âm Thanh Ugreen 3.5mm sang RCA AV',
        sku: 'UG-RCA',
        categoryId: 'phu-kien',
        price: 120000,
        isAvailable: true,
      ),
      const Product(
        id: 'acer-lite-14',
        name: 'Acer Aspire Lite 14',
        sku: 'ACER-L14',
        categoryId: 'laptop',
        price: 9990000,
        isAvailable: true,
      ),
    ];

    test('uu tien khop nguyen ten SP va dung thu tu bot liet ke', () {
      final messages = [
        ChatMessage(ChatRole.user, 'sp rẻ nhất', at: DateTime(2026)),
        ChatMessage(
          ChatRole.bot,
          '• Dây Cáp Âm Thanh Ugreen 3.5mm sang RCA AV — 120.000₫\n'
          '• Acer Aspire Lite 14 — 9.990.000₫',
          at: DateTime(2026),
        ),
      ];

      final res = matchChatRecommendedProducts(catalog, messages, 1);
      expect(res.map((p) => p.id).toList(), ['ugreen-rca', 'acer-lite-14']);
    });

    test('khong goi y nham Acer Aspire 7 khi bot chi nhac Acer Aspire Lite 14', () {
      final messages = [
        ChatMessage(ChatRole.user, 'laptop giá tốt', at: DateTime(2026)),
        ChatMessage(
          ChatRole.bot,
          'Dạ mẫu Acer Aspire Lite 14 hiện có giá 9.990.000₫ ạ.',
          at: DateTime(2026),
        ),
      ];

      final res = matchChatRecommendedProducts(catalog, messages, 1);
      expect(res.map((p) => p.id).toList(), ['acer-lite-14']);
    });

    test('khong gan the san pham khi bot tra loi thong bao loi API Key', () {
      final messages = [
        ChatMessage(ChatRole.user, 'tư vấn laptop dưới 20 triệu', at: DateTime(2026)),
        ChatMessage(
          ChatRole.bot,
          'Trợ lý AI chưa được kích hoạt API Key. Quản trị viên vui lòng nhập Google Gemini API Key.',
          at: DateTime(2026),
        ),
      ];

      final res = matchChatRecommendedProducts(catalog, messages, 1);
      expect(res, isEmpty);
    });

    test('tra ve du 3 link khi bot goi y 3 san pham theo dung thu tu', () {
      final messages = [
        ChatMessage(ChatRole.user, 'gợi ý 3 sản phẩm', at: DateTime(2026)),
        ChatMessage(
          ChatRole.bot,
          '1. Acer Aspire 7 (Core i5-12450H / RTX 2050)\n'
          '2. Acer Aspire Lite 14\n'
          '3. Dây Cáp Âm Thanh Ugreen 3.5mm sang RCA AV',
          at: DateTime(2026),
        ),
      ];

      final res = matchChatRecommendedProducts(catalog, messages, 1);
      expect(
        res.map((p) => p.id).toList(),
        ['acer-a7', 'acer-lite-14', 'ugreen-rca'],
      );
    });

    test('tra ve du 5 link ke ca khi bot bo phan mo ta trong ngoac don', () {
      final bigCatalog = [
        ...catalog,
        const Product(
          id: 'samsung-a55',
          name: 'Samsung Galaxy A55 5G (8GB/256GB)',
          sku: 'SS-A55',
          categoryId: 'dien-thoai',
          price: 9490000,
          isAvailable: true,
        ),
        const Product(
          id: 'lg-27gp',
          name: 'Màn hình LG UltraGear 27 inch (165Hz)',
          sku: 'LG-27GP',
          categoryId: 'man-hinh',
          price: 6890000,
          isAvailable: true,
        ),
      ];
      final messages = [
        ChatMessage(ChatRole.user, 'gợi ý 5 sản phẩm nổi bật', at: DateTime(2026)),
        ChatMessage(
          ChatRole.bot,
          'Dạ em gợi ý 5 mẫu:\n'
          '• Samsung Galaxy A55 5G\n'
          '• Màn hình LG UltraGear 27 inch\n'
          '• Acer Aspire 7\n'
          '• Acer Aspire Lite 14\n'
          '• Dây Cáp Âm Thanh Ugreen 3.5mm sang RCA AV',
          at: DateTime(2026),
        ),
      ];

      final res = matchChatRecommendedProducts(bigCatalog, messages, 1);
      expect(
        res.map((p) => p.id).toList(),
        ['samsung-a55', 'lg-27gp', 'acer-a7', 'acer-lite-14', 'ugreen-rca'],
      );
    });
  });
}

