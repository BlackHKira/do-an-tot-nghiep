// lib/models/chatbot_settings.dart
// Cấu hình Chatbot AI — map doc cố định `settings/chatbot`.

import 'package:cloud_firestore/cloud_firestore.dart';

class ChatbotSettings {
  final bool enabled;
  final String apiKey;
  final String model;
  final double temperature;
  final int ragTopK;
  final int maxOutputTokens;
  final int dailyTokenLimit;
  final String welcomeMessage;
  final List<String> suggestions;
  final String systemPrompt;
  final DateTime? updatedAt;

  const ChatbotSettings({
    required this.enabled,
    this.apiKey = '',
    required this.model,
    required this.temperature,
    required this.ragTopK,
    this.maxOutputTokens = 2048,
    this.dailyTokenLimit = 0,
    required this.welcomeMessage,
    required this.suggestions,
    required this.systemPrompt,
    this.updatedAt,
  });

  factory ChatbotSettings.defaults() => const ChatbotSettings(
        enabled: true,
        apiKey: String.fromEnvironment('GEMINI_API_KEY', defaultValue: ''),
        model: 'gemini-3.8-flash',
        temperature: 0.7,
        ragTopK: 5,
        maxOutputTokens: 2048,
        dailyTokenLimit: 0,
        welcomeMessage:
            'Xin chào 👋 Mình là trợ lý mua sắm DHHShop. Bạn cần tư vấn sản phẩm, '
            'so sánh cấu hình hay hỏi chính sách bảo hành, giao hàng?',
        suggestions: [
          'Tư vấn laptop gaming dưới 25 triệu',
          'So sánh iPhone và Samsung',
          'Chính sách bảo hành thế nào?',
          'Phí giao hàng bao nhiêu?',
        ],
        systemPrompt: '',
      );

  static String sanitizeModel(String raw) {
    final clean = raw.replaceFirst(RegExp(r'^models/'), '').trim();
    if (clean.isEmpty ||
        clean == 'gemini-2.5-flash' ||
        clean == 'gemini-3.1-flash-lite' ||
        clean == 'gemini-2.0-flash' ||
        clean == 'gemini-1.5-flash' ||
        clean == 'gemini-1.5-pro' ||
        clean == 'gemini-pro') {
      return 'gemini-3.8-flash';
    }
    return clean;
  }

  factory ChatbotSettings.fromFirestore(Map<String, dynamic> data) {
    final fallback = ChatbotSettings.defaults();

    List<String> parseSuggestions(dynamic raw) {
      if (raw is List) {
        return raw
            .map((e) => e?.toString().trim() ?? '')
            .where((s) => s.isNotEmpty)
            .toList();
      }
      return fallback.suggestions;
    }

    final rawModel = data['model'] is String ? (data['model'] as String).trim() : '';
    final rawApiKey = data['api_key'] is String ? (data['api_key'] as String).trim() : '';
    final rawWelcome = data['welcome_message'] is String
        ? (data['welcome_message'] as String).trim()
        : '';

    return ChatbotSettings(
      enabled: data['enabled'] is bool ? data['enabled'] as bool : fallback.enabled,
      apiKey: rawApiKey.isNotEmpty
          ? rawApiKey
          : const String.fromEnvironment('GEMINI_API_KEY', defaultValue: ''),
      model: sanitizeModel(rawModel.isNotEmpty ? rawModel : fallback.model),
      temperature: data['temperature'] is num
          ? (data['temperature'] as num).toDouble().clamp(0.0, 2.0)
          : fallback.temperature,
      ragTopK: data['rag_top_k'] is num
          ? (data['rag_top_k'] as num).toInt().clamp(1, 20)
          : fallback.ragTopK,
      maxOutputTokens: data['max_output_tokens'] is num
          ? (data['max_output_tokens'] as num).toInt().clamp(128, 8192)
          : fallback.maxOutputTokens,
      dailyTokenLimit: data['daily_token_limit'] is num
          ? (data['daily_token_limit'] as num).toInt().clamp(0, 100000000)
          : fallback.dailyTokenLimit,
      welcomeMessage: rawWelcome.isNotEmpty ? rawWelcome : fallback.welcomeMessage,
      suggestions: data.containsKey('suggestions')
          ? parseSuggestions(data['suggestions'])
          : fallback.suggestions,
      systemPrompt: data['system_prompt'] is String
          ? data['system_prompt'] as String
          : fallback.systemPrompt,
      updatedAt: data['updated_at'] is Timestamp
          ? (data['updated_at'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'enabled': enabled,
        'model': model.trim(),
        'temperature': temperature,
        'rag_top_k': ragTopK,
        'max_output_tokens': maxOutputTokens,
        'daily_token_limit': dailyTokenLimit,
        'welcome_message': welcomeMessage.trim(),
        'suggestions': suggestions
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toList(),
        'system_prompt': systemPrompt.trim(),
      };

  ChatbotSettings copyWith({
    bool? enabled,
    String? apiKey,
    String? model,
    double? temperature,
    int? ragTopK,
    int? maxOutputTokens,
    int? dailyTokenLimit,
    String? welcomeMessage,
    List<String>? suggestions,
    String? systemPrompt,
    DateTime? updatedAt,
  }) {
    return ChatbotSettings(
      enabled: enabled ?? this.enabled,
      apiKey: apiKey ?? this.apiKey,
      model: model ?? this.model,
      temperature: temperature ?? this.temperature,
      ragTopK: ragTopK ?? this.ragTopK,
      maxOutputTokens: maxOutputTokens ?? this.maxOutputTokens,
      dailyTokenLimit: dailyTokenLimit ?? this.dailyTokenLimit,
      welcomeMessage: welcomeMessage ?? this.welcomeMessage,
      suggestions: suggestions ?? this.suggestions,
      systemPrompt: systemPrompt ?? this.systemPrompt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
