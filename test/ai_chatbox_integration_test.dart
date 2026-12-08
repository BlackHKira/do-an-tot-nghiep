// test/ai_chatbox_integration_test.dart
// Kiểm thử tích hợp toàn luồng AI Chatbox:
// ChatController -> GeminiChatService -> RagKnowledgeService -> Multi-Model Failover & Local Fallback.

import 'dart:convert';

import 'package:do_an_tot_nghiem/core/settings_providers.dart';
import 'package:do_an_tot_nghiem/features/catalog/catalog_providers.dart';
import 'package:do_an_tot_nghiem/features/chat/chat_controller.dart';
import 'package:do_an_tot_nghiem/features/chat/gemini_chat_service.dart';
import 'package:do_an_tot_nghiem/features/chat/rag_knowledge_service.dart';
import 'package:do_an_tot_nghiem/models/chat_daily_usage.dart';
import 'package:do_an_tot_nghiem/models/chatbot_settings.dart';
import 'package:do_an_tot_nghiem/models/inventory_stock.dart';
import 'package:do_an_tot_nghiem/models/product.dart';
import 'package:do_an_tot_nghiem/models/store_settings.dart';
import 'package:do_an_tot_nghiem/repositories/catalog_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _FakeCatalogRepository implements CatalogRepository {
  _FakeCatalogRepository(this.products, this.stocks);

  final List<Product> products;
  final Map<String, InventoryStock> stocks;

  @override
  Future<List<Product>> fetchAllProducts({
    int limit = 200,
    bool forceRefresh = false,
  }) async =>
      products;

  @override
  Stream<Map<String, InventoryStock>> inventoryStream() =>
      Stream.value(stocks);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final sampleProducts = <Product>[
    const Product(
      id: 'asus-tuf-f15',
      name: 'ASUS TUF Gaming F15 i5-12500H RTX 3050',
      sku: 'TUF-F15-2026',
      price: 19990000,
      categoryId: 'laptop',
      isAvailable: true,
      description: 'Laptop gaming 144Hz, RAM 16GB, SSD 512GB.',
    ),
    const Product(
      id: 'rog-strix-g16',
      name: 'ASUS ROG Strix G16 i9-14900HX RTX 4070',
      sku: 'ROG-G16-PRO',
      price: 45990000,
      categoryId: 'laptop',
      isAvailable: true,
      description: 'Laptop gaming cao cấp màn hình 240Hz.',
    ),
    const Product(
      id: 'iphone-15-pro',
      name: 'iPhone 15 Pro Max 256GB',
      sku: 'IP15PM-256',
      price: 29990000,
      categoryId: 'dien-thoai',
      isAvailable: true,
    ),
  ];

  final sampleStocks = <String, InventoryStock>{
    'asus-tuf-f15': const InventoryStock(
      productId: 'asus-tuf-f15',
      stockOnHand: 8,
      stockReserved: 1,
      stockAvailable: 7,
    ),
    'rog-strix-g16': const InventoryStock(
      productId: 'rog-strix-g16',
      stockOnHand: 3,
      stockReserved: 0,
      stockAvailable: 3,
    ),
    'iphone-15-pro': const InventoryStock(
      productId: 'iphone-15-pro',
      stockOnHand: 5,
      stockReserved: 0,
      stockAvailable: 5,
    ),
  };

  const sampleStore = StoreSettings(
    name: 'DHHShop — Smart Electronics',
    phone: '0918433866',
    address: 'Số 1, Đống Đa, Hà Nội',
    openingHours: '08:00 - 20:00',
  );

  ProviderContainer createContainer({
    required ChatbotSettings chatbotSettings,
    required http.Client httpClient,
    String? proxyUrlOverride,
  }) {
    final repo = _FakeCatalogRepository(sampleProducts, sampleStocks);
    final container = ProviderContainer(
      overrides: [
        chatbotSettingsProvider.overrideWith((ref) {
          ref.keepAlive();
          return Stream.value(chatbotSettings);
        }),
        storeSettingsProvider.overrideWith((ref) {
          ref.keepAlive();
          return Stream.value(sampleStore);
        }),
        catalogRepositoryProvider.overrideWithValue(repo),
        allCatalogProductsProvider.overrideWith((ref) async {
          ref.keepAlive();
          return sampleProducts;
        }),
        inventoryStreamProvider.overrideWith((ref) {
          ref.keepAlive();
          return Stream.value(sampleStocks);
        }),
        chatServiceProvider.overrideWith(
          (ref) => GeminiChatService(
            ref,
            httpClient: httpClient,
            proxyUrlOverride: proxyUrlOverride,
          ),
        ),
      ],
    );
    container.listen(chatbotSettingsProvider, (_, _) {}, fireImmediately: true);
    container.listen(storeSettingsProvider, (_, _) {}, fireImmediately: true);
    container.listen(allCatalogProductsProvider, (_, _) {}, fireImmediately: true);
    container.listen(inventoryStreamProvider, (_, _) {}, fireImmediately: true);
    return container;
  }

  group('AI Chatbox End-to-End Integration', () {
    test('RAG lọc trần ngân sách "dưới 25 triệu" và gửi ngữ cảnh chuẩn lên Gemini',
        () async {
      String? capturedBody;
      final mockClient = MockClient((request) async {
        capturedBody = request.body;
        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {
                      'text':
                          'Dạ, tầm giá dưới 25 triệu bên em có mẫu ASUS TUF Gaming F15 giá 19.990.000đ (còn 7 máy) ạ!'
                    }
                  ],
                },
              }
            ],
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final container = createContainer(
        chatbotSettings: const ChatbotSettings(
          enabled: true,
          apiKey: 'test-gemini-key',
          model: 'gemini-2.5-flash',
          temperature: 0.4,
          ragTopK: 5,
          welcomeMessage: kChatWelcome,
          suggestions: kChatSuggestions,
          systemPrompt: 'Luôn mời khách kiểm tra giỏ hàng.',
        ),
        httpClient: mockClient,
      );
      addTearDown(container.dispose);

      // Đợi các StreamProvider/FutureProvider sẵn sàng
      await container.read(chatbotSettingsProvider.future);
      await container.read(storeSettingsProvider.future);
      await container.read(allCatalogProductsProvider.future);
      await container.read(inventoryStreamProvider.future);

      await container
          .read(chatControllerProvider.notifier)
          .send('Tư vấn laptop gaming dưới 25 triệu');

      final chatState = container.read(chatControllerProvider);
      expect(chatState.isSending, isFalse);
      expect(chatState.messages.last.role, ChatRole.bot);
      expect(chatState.messages.last.isError, isFalse);
      expect(
        chatState.messages.last.text,
        contains('ASUS TUF Gaming F15'),
      );

      // Kiểm chứng payload RAG gửi lên Gemini
      expect(capturedBody, isNotNull);
      final decoded = jsonDecode(capturedBody!) as Map<String, dynamic>;
      final sysText = (decoded['systemInstruction']['parts'][0]['text']
          as String);
      expect(sysText, contains('Luôn mời khách kiểm tra giỏ hàng.'));

      final userText =
          decoded['contents'][0]['parts'][0]['text'] as String;
      expect(userText, contains('[NGỮ CẢNH NỘI BỘ]:'));
      expect(userText, contains('ASUS TUF Gaming F15'));
      expect(userText, contains('Còn 7'));
      // Mẫu 45.990.000đ vượt trần 25 triệu nên phải bị lọc ra
      expect(userText, isNot(contains('ASUS ROG Strix G16')));
    });

    test('Multi-Model Failover tự động chuyển model khi gặp HTTP 503', () async {
      final calledModels = <String>[];
      final mockClient = MockClient((request) async {
        final match = RegExp(r'/models/([^:]+):generateContent')
            .firstMatch(request.url.path);
        final model = match?.group(1) ?? '';
        calledModels.add(model);

        if (calledModels.length == 1) {
          return http.Response(
            jsonEncode({
              'error': {'message': 'Model overloaded'}
            }),
            503,
          );
        }
        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'text': 'Dạ, em là model dự phòng trả lời thành công ạ!'}
                  ],
                },
              }
            ],
          }),
          200,
        );
      });

      final container = createContainer(
        chatbotSettings: const ChatbotSettings(
          enabled: true,
          apiKey: 'test-gemini-key',
          model: 'gemini-3.8-flash',
          temperature: 0.4,
          ragTopK: 5,
          welcomeMessage: kChatWelcome,
          suggestions: kChatSuggestions,
          systemPrompt: '',
        ),
        httpClient: mockClient,
      );
      addTearDown(container.dispose);

      await container.read(chatbotSettingsProvider.future);
      await container.read(allCatalogProductsProvider.future);
      await container.read(inventoryStreamProvider.future);

      await container
          .read(chatControllerProvider.notifier)
          .send('Có iPhone 15 Pro Max không?');

      final chatState = container.read(chatControllerProvider);
      expect(calledModels.length, 2);
      expect(calledModels[0], 'gemini-3.8-flash');
      expect(calledModels[1], 'gemini-3.5-flash-lite');
      expect(chatState.messages.last.text, contains('model dự phòng'));
    });

    test('Local RAG Fallback kích hoạt khi toàn bộ model Gemini lỗi 503/429',
        () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'error': {'message': 'Rate limit exceeded'}
          }),
          429,
        );
      });

      final container = createContainer(
        chatbotSettings: const ChatbotSettings(
          enabled: true,
          apiKey: 'test-gemini-key',
          model: 'gemini-2.5-flash',
          temperature: 0.4,
          ragTopK: 5,
          welcomeMessage: kChatWelcome,
          suggestions: kChatSuggestions,
          systemPrompt: '',
        ),
        httpClient: mockClient,
      );
      addTearDown(container.dispose);

      await container.read(chatbotSettingsProvider.future);
      await container.read(storeSettingsProvider.future);
      await container.read(allCatalogProductsProvider.future);
      await container.read(inventoryStreamProvider.future);

      await container
          .read(chatControllerProvider.notifier)
          .send('Chính sách bảo hành thế nào?');

      final chatState = container.read(chatControllerProvider);
      expect(chatState.messages.last.text, contains('bảo hành'));
      expect(chatState.messages.last.text, contains('12 – 24 tháng'));
    });

    test('Chế độ bảo trì (enabled = false) trả thông báo kèm Hotline cửa hàng',
        () async {
      var httpCalled = false;
      final mockClient = MockClient((request) async {
        httpCalled = true;
        return http.Response('{}', 200);
      });

      final container = createContainer(
        chatbotSettings: const ChatbotSettings(
          enabled: false,
          apiKey: 'test-gemini-key',
          model: 'gemini-2.5-flash',
          temperature: 0.4,
          ragTopK: 5,
          welcomeMessage: kChatWelcome,
          suggestions: kChatSuggestions,
          systemPrompt: '',
        ),
        httpClient: mockClient,
      );
      addTearDown(container.dispose);

      await container.read(chatbotSettingsProvider.future);
      await container.read(storeSettingsProvider.future);

      await container.read(chatControllerProvider.notifier).send('Xin chào');

      final chatState = container.read(chatControllerProvider);
      expect(httpCalled, isFalse);
      expect(chatState.messages.last.text, contains('bảo trì'));
      expect(chatState.messages.last.text, contains(sampleStore.phone));
    });

    test('ChatbotSettings.sanitizeModel giữ gemini-3.8-flash và nâng cấp model cũ', () {
      expect(ChatbotSettings.sanitizeModel('gemini-3.8-flash'), 'gemini-3.8-flash');
      expect(ChatbotSettings.sanitizeModel('gemini-2.5-flash'), 'gemini-3.8-flash');
      expect(ChatbotSettings.sanitizeModel('gemini-2.0-flash'), 'gemini-3.8-flash');
      expect(ChatbotSettings.sanitizeModel(''), 'gemini-3.8-flash');
    });

    test('RAG lọc đúng danh mục điện thoại giá rẻ khi hỏi "dt giá rẻ" / "điện thoại giá rẻ"', () async {
      final mixedProducts = <Product>[
        const Product(
          id: 'cap-ugreen',
          name: 'Cáp Sạc Nhanh C to C Ugreen 100W Bọc Dù 2m',
          sku: 'CAP-UGREEN',
          price: 140000,
          categoryId: 'phu-kien',
          isAvailable: true,
        ),
        const Product(
          id: 'acer-predator',
          name: 'Acer Predator Helios 16',
          sku: 'PREDATOR-H16',
          price: 52990000,
          categoryId: 'laptop',
          isAvailable: true,
        ),
        const Product(
          id: 'vivo-y36i',
          name: 'vivo Y36i',
          sku: 'Y36I-128',
          price: 3790000,
          categoryId: 'dien-thoai',
          isAvailable: true,
        ),
        const Product(
          id: 'realme-c65',
          name: 'realme C65',
          sku: 'C65-128',
          price: 4290000,
          categoryId: 'dien-thoai',
          isAvailable: true,
        ),
        const Product(
          id: 'oppo-reno12',
          name: 'OPPO Reno 12 F 5G',
          sku: 'R12F-256',
          price: 8290000,
          categoryId: 'dien-thoai',
          isAvailable: true,
        ),
      ];
      final repo = _FakeCatalogRepository(mixedProducts, const {});
      const rag = RagKnowledgeService();

      for (final q in ['dt giá rẻ', 'điện thoại giá rẻ']) {
        final res = await rag.buildRagResult(
          query: q,
          catalogRepo: repo,
          storeSettings: sampleStore,
          cachedProducts: mixedProducts,
          topK: 5,
        );
        expect(
          res.items.map((e) => e.product.id).toList(),
          ['vivo-y36i', 'realme-c65', 'oppo-reno12'],
          reason: 'Câu hỏi "$q" chỉ được trả về đúng điện thoại theo giá tăng dần',
        );
      }
    });

    test('ChatbotSettings đọc/ghi max_output_tokens và clamp trong [128, 8192]', () {
      expect(ChatbotSettings.defaults().maxOutputTokens, 2048);

      final parsed = ChatbotSettings.fromFirestore({'max_output_tokens': 1024});
      expect(parsed.maxOutputTokens, 1024);
      expect(parsed.toMap()['max_output_tokens'], 1024);

      expect(ChatbotSettings.fromFirestore({'max_output_tokens': 50}).maxOutputTokens, 128);
      expect(ChatbotSettings.fromFirestore({'max_output_tokens': 99999}).maxOutputTokens, 8192);
    });

    test('GeminiChatService truyền đúng maxOutputTokens từ cấu hình Admin', () async {
      late Map<String, dynamic> capturedConfig;
      final mockClient = MockClient((request) async {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        capturedConfig = body['generationConfig'] as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'text': 'Trả lời ngắn gọn theo giới hạn token.'}
                  ],
                },
              }
            ],
          }),
          200,
        );
      });

      final container = createContainer(
        chatbotSettings: const ChatbotSettings(
          enabled: true,
          apiKey: 'test-gemini-key',
          model: 'gemini-3.8-flash',
          temperature: 0.5,
          ragTopK: 5,
          maxOutputTokens: 768,
          welcomeMessage: kChatWelcome,
          suggestions: kChatSuggestions,
          systemPrompt: '',
        ),
        httpClient: mockClient,
      );
      addTearDown(container.dispose);

      await container.read(chatbotSettingsProvider.future);
      await container.read(allCatalogProductsProvider.future);
      await container.read(inventoryStreamProvider.future);

      await container.read(chatControllerProvider.notifier).send('Chính sách bảo hành');
      expect(capturedConfig['maxOutputTokens'], 768);
    });

    test('GeminiChatService ưu tiên gọi qua Cloudflare Proxy và không gửi API key trên URL',
        () async {
      late Uri capturedUri;
      late Map<String, dynamic> capturedBody;
      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'text': 'Phản hồi an toàn qua dhhshop-gemini-proxy.'}
                  ],
                },
              }
            ],
          }),
          200,
        );
      });

      final container = createContainer(
        chatbotSettings: const ChatbotSettings(
          enabled: true,
          apiKey: '', // Client không cần giữ key khi đã dùng Worker proxy
          model: 'gemini-3.8-flash',
          temperature: 0.6,
          ragTopK: 5,
          maxOutputTokens: 1024,
          welcomeMessage: kChatWelcome,
          suggestions: kChatSuggestions,
          systemPrompt: '',
        ),
        httpClient: mockClient,
        proxyUrlOverride: 'https://dhhshop-gemini-proxy.blackkira2004.workers.dev/',
      );
      addTearDown(container.dispose);

      await container.read(chatbotSettingsProvider.future);
      await container.read(allCatalogProductsProvider.future);
      await container.read(inventoryStreamProvider.future);

      await container.read(chatControllerProvider.notifier).send('Chính sách bảo hành');

      expect(
        capturedUri.toString(),
        'https://dhhshop-gemini-proxy.blackkira2004.workers.dev',
      );
      expect(capturedUri.queryParameters.containsKey('key'), isFalse);
      expect(capturedBody['model'], 'gemini-3.8-flash');
      expect((capturedBody['generationConfig'] as Map)['maxOutputTokens'], 1024);
      final msgs = container.read(chatControllerProvider).messages;
      expect(msgs.last.text, contains('dhhshop-gemini-proxy'));
    });

    test('refreshProxyKeyCache gửi Bearer token Admin tới /admin/refresh-key', () async {
      late Uri capturedUri;
      String? authHeader;
      final okClient = MockClient((request) async {
        capturedUri = request.url;
        authHeader = request.headers['Authorization'];
        return http.Response(jsonEncode({'ok': true, 'refreshed': true}), 200);
      });

      final refreshed = await GeminiChatService.refreshProxyKeyCache(
        proxyBaseUrl: 'dhhshop-gemini-proxy.blackkira2004.workers.dev/',
        idToken: 'admin-firebase-id-token',
        httpClient: okClient,
      );

      expect(refreshed, isTrue);
      expect(
        capturedUri.toString(),
        'https://dhhshop-gemini-proxy.blackkira2004.workers.dev/admin/refresh-key',
      );
      expect(authHeader, 'Bearer admin-firebase-id-token');

      final denyClient = MockClient((_) async => http.Response('{}', 403));
      final denied = await GeminiChatService.refreshProxyKeyCache(
        proxyBaseUrl: 'https://dhhshop-gemini-proxy.blackkira2004.workers.dev',
        idToken: 'customer-token',
        httpClient: denyClient,
      );
      expect(denied, isFalse);
    });

    test('ChatDailyUsage.fromFirestore và ChatbotSettings.dailyTokenLimit parse đúng',
        () {
      final settings = ChatbotSettings.fromFirestore({
        'daily_token_limit': 250000,
        'max_output_tokens': 2048,
      });
      expect(settings.dailyTokenLimit, 250000);
      expect(settings.toMap()['daily_token_limit'], 250000);

      final usage = ChatDailyUsage.fromFirestore('2026-12-08', {
        'date': '2026-12-08',
        'prompt_tokens': 1200,
        'candidates_tokens': 450,
        'total_tokens': 1650,
        'request_count': 4,
      });
      expect(usage.dateId, '2026-12-08');
      expect(usage.promptTokens, 1200);
      expect(usage.candidatesTokens, 450);
      expect(usage.totalTokens, 1650);
      expect(usage.requestCount, 4);
    });

    test('GeminiChatService fallback Local RAG ngay khi vượt hạn mức token ngày',
        () async {
      var callCount = 0;
      final limitClient = MockClient((_) async {
        callCount++;
        return http.Response(
          jsonEncode({
            'error': {
              'code': 'DAILY_TOKEN_LIMIT_REACHED',
              'message': 'Hạn mức 250000 token/ngày đã đạt.',
            },
          }),
          429,
        );
      });

      final container = createContainer(
        chatbotSettings: const ChatbotSettings(
          enabled: true,
          apiKey: '',
          model: 'gemini-3.8-flash',
          temperature: 0.6,
          ragTopK: 5,
          maxOutputTokens: 1024,
          dailyTokenLimit: 250000,
          welcomeMessage: kChatWelcome,
          suggestions: kChatSuggestions,
          systemPrompt: '',
        ),
        httpClient: limitClient,
        proxyUrlOverride: 'https://dhhshop-gemini-proxy.blackkira2004.workers.dev',
      );
      addTearDown(container.dispose);

      await container.read(chatbotSettingsProvider.future);
      await container.read(allCatalogProductsProvider.future);
      await container.read(inventoryStreamProvider.future);

      await container.read(chatControllerProvider.notifier).send('Chính sách bảo hành');

      expect(callCount, 1);
      final msgs = container.read(chatControllerProvider).messages;
      expect(msgs.last.text.toLowerCase(), contains('bảo hành'));
    });
  });
}
