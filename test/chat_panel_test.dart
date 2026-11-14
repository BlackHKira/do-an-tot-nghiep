import 'package:do_an_tot_nghiem/features/chat/chat_controller.dart';
import 'package:do_an_tot_nghiem/features/chat/chat_panel.dart';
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
}

