// lib/features/chat/gemini_chat_service.dart
// Triển khai ChatService kết nối Google Gemini API với RAG và rào chắn chủ đề.

import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../core/settings_providers.dart';
import '../../models/chatbot_settings.dart';
import '../catalog/catalog_providers.dart';
import 'chat_controller.dart';
import 'rag_knowledge_service.dart';

class GeminiChatService implements ChatService {
  const GeminiChatService(this._ref, {this.httpClient});

  final Ref _ref;
  final http.Client? httpClient;

  static const String _kFallbackModel = 'gemini-3.5-flash-lite';
  static const String _kDefaultHotline = '1900 6868';

  @override
  Future<String> reply(List<ChatMessage> history) async {
    final settings = _ref.read(chatbotSettingsProvider).value ??
        ChatbotSettings.defaults();

    if (!settings.enabled) {
      final store = _ref.read(storeSettingsProvider).value;
      final hotline = store?.phone.isNotEmpty == true ? store!.phone : _kDefaultHotline;
      return 'Dạ, Trợ lý AI DHHShop hiện đang tạm đóng để bảo trì hệ thống. '
          'Quý khách vui lòng gọi Hotline $hotline để được nhân viên hỗ trợ trực tiếp nhé!';
    }

    final apiKey = settings.apiKey.trim().isNotEmpty
        ? settings.apiKey.trim()
        : const String.fromEnvironment('GEMINI_API_KEY', defaultValue: '').trim();

    if (apiKey.isEmpty) {
      return 'Trợ lý AI chưa được kích hoạt API Key. '
          'Quản trị viên vui lòng nhập Google Gemini API Key trong trang Quản trị > Cấu hình hệ thống > Cấu hình Trợ lý Mua sắm AI, '
          'hoặc chạy lệnh với cờ --dart-define=GEMINI_API_KEY=... nhé!';
    }

    final effectiveModel = ChatbotSettings.sanitizeModel(
      settings.model.trim().isNotEmpty ? settings.model.trim() : _kFallbackModel,
    );

    // Lọc bỏ tin nhắn lỗi và lời chào mặc định ban đầu để giữ ngữ cảnh hội thoại sạch sẽ
    final relevantHistory = history
        .where((m) =>
            !m.isError &&
            m.text.trim() != kChatWelcome.trim() &&
            !m.text.startsWith('Xin lỗi anh/chị, kết nối đến Trợ lý AI đang bị gián đoạn') &&
            !m.text.startsWith('Trợ lý AI chưa được kích hoạt API Key'))
        .toList();

    if (relevantHistory.isEmpty) {
      return kChatWelcome;
    }

    final lastUserMsg = relevantHistory.last;
    final userQuery = lastUserMsg.text.trim();

    // 1. Thu thập dữ liệu tri thức RAG tức thì từ bộ nhớ đệm sản phẩm & tồn kho
    const ragService = RagKnowledgeService();
    final ragResult = await ragService.buildRagResult(
      query: userQuery,
      catalogRepo: _ref.read(catalogRepositoryProvider),
      storeSettings: _ref.read(storeSettingsProvider).value,
      cachedProducts: _ref.read(allCatalogProductsProvider).value,
      cachedStocks: _ref.read(inventoryStreamProvider).value,
      topK: settings.ragTopK,
    );
    final ragContext = ragResult.contextText;

    // 2. Chuẩn bị System Prompt với rào chắn chủ đề
    final systemInstruction = RagKnowledgeService.buildSystemPrompt(
      customAdminPrompt: settings.systemPrompt,
    );

    // 3. Xây dựng mảng contents theo chuẩn Google Gemini API
    final contents = <Map<String, dynamic>>[];

    // Các lượt hội thoại trước đó (nếu có)
    for (var i = 0; i < relevantHistory.length - 1; i++) {
      final msg = relevantHistory[i];
      final role = msg.role == ChatRole.user ? 'user' : 'model';
      final text = msg.text.trim();
      if (text.isNotEmpty) {
        contents.add({
          'role': role,
          'parts': [
            {'text': text}
          ],
        });
      }
    }

    // Lượt chat mới nhất của khách kèm theo dữ liệu RAG
    final enrichedLatestQuery = '''
[NGỮ CẢNH NỘI BỘ]:
$ragContext

[CÂU HỎI CỦA KHÁCH]:
$userQuery
''';

    contents.add({
      'role': 'user',
      'parts': [
        {'text': enrichedLatestQuery}
      ],
    });

    // 4. Gọi API Gemini với cơ chế ưu tiên model nhanh & fallback tự động khi quá tải/404/timeout
    final candidateModels = <String>{
      'gemini-3.5-flash-lite',
      effectiveModel,
      'gemini-3.8-flash',
      'gemini-3.1-flash-lite',
    }.toList();

    String? lastError;

    for (final candidate in candidateModels.take(3)) {
      try {
        final result = await _callGeminiApi(
          apiKey: apiKey,
          model: candidate,
          systemInstruction: systemInstruction,
          contents: contents,
          temperature: settings.temperature,
        );
        if (result != null && result.isNotEmpty) {
          return result;
        }
      } on TimeoutException {
        lastError = 'Timeout';
        continue;
      } catch (e) {
        lastError = e.toString();
        final errLower = lastError.toLowerCase();
        final isRetryable = errLower.contains('404') ||
            errLower.contains('503') ||
            errLower.contains('429') ||
            errLower.contains('unavailable') ||
            errLower.contains('high demand') ||
            errLower.contains('overloaded') ||
            errLower.contains('not found') ||
            errLower.contains('not_found') ||
            errLower.contains('no longer available') ||
            errLower.contains('not available') ||
            errLower.contains('deprecated') ||
            errLower.contains('retired') ||
            errLower.contains('not supported');
        if (!isRetryable) {
          // Lỗi xác thực API Key thì báo rõ cho quản trị viên
          return 'Xin lỗi anh/chị, kết nối đến Trợ lý AI đang bị gián đoạn ($lastError). '
              'Anh/chị vui lòng kiểm tra lại API Key hoặc liên hệ hotline để được phục vụ nhanh nhất ạ!';
        }
      }
    }

    // Fallback thông minh bằng dữ liệu RAG thật khi toàn bộ API Gemini bị timeout hoặc quá tải 503
    return RagKnowledgeService.buildLocalFallbackReply(
      query: userQuery,
      rag: ragResult,
    );
  }

  Future<String?> _callGeminiApi({
    required String apiKey,
    required String model,
    required String systemInstruction,
    required List<Map<String, dynamic>> contents,
    required double temperature,
  }) async {
    final cleanModel = model.replaceFirst(RegExp(r'^models/'), '').trim();
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$cleanModel:generateContent?key=$apiKey',
    );

    final generationConfig = <String, dynamic>{
      'temperature': temperature.clamp(0.0, 1.0),
      'maxOutputTokens': 1024,
      if (cleanModel.contains('flash-lite'))
        'thinkingConfig': const {'thinkingLevel': 'MINIMAL'}
      else if (cleanModel.contains('3.8') ||
          cleanModel.contains('3.7') ||
          cleanModel.contains('3.6') ||
          cleanModel.contains('2.5'))
        'thinkingConfig': const {'thinkingLevel': 'LOW'},
    };

    final payload = jsonEncode({
      'systemInstruction': {
        'parts': [
          {'text': systemInstruction}
        ],
      },
      'contents': contents,
      'generationConfig': generationConfig,
    });

    // Chỉ dùng Content-Type chuẩn để tránh CORS preflight OPTIONS check bị treo trên trình duyệt
    final postFuture = httpClient != null
        ? httpClient!.post(
            uri,
            headers: const {
              'Content-Type': 'application/json',
            },
            body: payload,
          )
        : http.post(
            uri,
            headers: const {
              'Content-Type': 'application/json',
            },
            body: payload,
          );
    final response = await postFuture.timeout(const Duration(seconds: 18));

    if (response.statusCode == 200) {
      final data = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      final candidates = data['candidates'] as List<dynamic>?;
      if (candidates != null && candidates.isNotEmpty) {
        final content = candidates[0]['content'] as Map<String, dynamic>?;
        final parts = content?['parts'] as List<dynamic>?;
        if (parts != null && parts.isNotEmpty) {
          final text = parts[0]['text'] as String?;
          return text?.trim();
        }
      }
      return null;
    }

    final bodyText = utf8.decode(response.bodyBytes);
    String? apiErrorMessage;
    try {
      final errData = jsonDecode(bodyText) as Map<String, dynamic>;
      final errObj = errData['error'] as Map<String, dynamic>?;
      apiErrorMessage = errObj?['message']?.toString();
    } catch (_) {}

    if (response.statusCode == 429) {
      throw Exception('Quá giới hạn số lượt gọi (Rate Limit 429)${apiErrorMessage != null ? ": $apiErrorMessage" : ""}');
    }

    if (response.statusCode == 400 || response.statusCode == 403) {
      if (bodyText.contains('API_KEY_INVALID')) {
        throw Exception('API Key không hợp lệ hoặc đã bị khoá');
      }
      throw Exception('Lỗi xác thực API Key (${response.statusCode})${apiErrorMessage != null ? ": $apiErrorMessage" : ""}');
    }

    if (apiErrorMessage != null && apiErrorMessage.isNotEmpty) {
      throw Exception(apiErrorMessage);
    }

    throw Exception('HTTP ${response.statusCode}: $bodyText');
  }
}
