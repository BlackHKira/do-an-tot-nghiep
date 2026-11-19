// lib/features/chat/chat_controller.dart
// Trạng thái hội thoại chatbot + điểm cắm API.
//
// Muốn nối API thật: viết class mới `implements ChatService` (gọi LLM / Cloud
// Function...) rồi đổi `chatServiceProvider` trả về class đó. UI không cần sửa.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'gemini_chat_service.dart';

enum ChatRole { user, bot }

class ChatMessage {
  ChatMessage(this.role, this.text, {this.isError = false, DateTime? at})
      : at = at ?? DateTime.now();

  final ChatRole role;
  final String text;
  final bool isError;
  final DateTime at;
}

class ChatState {
  const ChatState({this.messages = const [], this.isSending = false});

  final List<ChatMessage> messages;
  final bool isSending;

  ChatState copyWith({List<ChatMessage>? messages, bool? isSending}) => ChatState(
        messages: messages ?? this.messages,
        isSending: isSending ?? this.isSending,
      );
}

/// Hợp đồng gọi chatbot. [history] đã gồm tin nhắn mới nhất của khách ở cuối.
abstract interface class ChatService {
  Future<String> reply(List<ChatMessage> history);
}

/// Bản giữ chỗ khi chưa có API — trả lời cố định để thử giao diện.
class PlaceholderChatService implements ChatService {
  const PlaceholderChatService();

  @override
  Future<String> reply(List<ChatMessage> history) async {
    await Future<void>.delayed(const Duration(milliseconds: 700));
    return 'Mình đã nhận câu hỏi: "${history.last.text}".\n'
        'Trợ lý AI chưa được kết nối API nên chưa thể tư vấn chi tiết. '
        'Bạn có thể gọi hotline hoặc xem danh mục sản phẩm trong lúc chờ nhé!';
  }
}

/// Dịch vụ Trợ lý AI kết nối Google Gemini API kèm mô hình RAG & Domain Guardrails.
final chatServiceProvider =
    Provider<ChatService>((ref) => GeminiChatService(ref));

const kChatWelcome =
    'Xin chào 👋 Mình là trợ lý mua sắm DHHShop. Bạn cần tư vấn sản phẩm, '
    'so sánh cấu hình hay hỏi chính sách bảo hành, giao hàng?';

const kChatSuggestions = [
  'Tư vấn laptop gaming dưới 25 triệu',
  'So sánh iPhone và Samsung',
  'Chính sách bảo hành thế nào?',
  'Phí giao hàng bao nhiêu?',
];

class ChatController extends Notifier<ChatState> {
  @override
  ChatState build() => ChatState(messages: [ChatMessage(ChatRole.bot, kChatWelcome)]);

  Future<void> send(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || state.isSending) return;

    final history = [...state.messages, ChatMessage(ChatRole.user, text)];
    state = state.copyWith(messages: history, isSending: true);

    ChatMessage answer;
    try {
      answer = ChatMessage(ChatRole.bot, await ref.read(chatServiceProvider).reply(history));
    } catch (_) {
      answer = ChatMessage(
        ChatRole.bot,
        'Xin lỗi, trợ lý đang gặp sự cố kết nối. Vui lòng thử lại sau.',
        isError: true,
      );
    }
    state = state.copyWith(messages: [...state.messages, answer], isSending: false);
  }

  void reset() => state = build();
}

final chatControllerProvider =
    NotifierProvider<ChatController, ChatState>(ChatController.new);

/// Khung chat nổi trên desktop đang mở hay không.
class ChatPanelOpen extends Notifier<bool> {
  @override
  bool build() => false;
  void toggle() => state = !state;
  void close() => state = false;
}

final chatPanelOpenProvider = NotifierProvider<ChatPanelOpen, bool>(ChatPanelOpen.new);

