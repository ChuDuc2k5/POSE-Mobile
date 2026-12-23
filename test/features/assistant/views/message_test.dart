import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:pose_mobile/features/assistant/controllers/chat_controller.dart';
import 'package:pose_mobile/features/assistant/models/chat_models.dart';
import 'package:pose_mobile/features/assistant/views/widgets/chat_action_card.dart';
import 'package:pose_mobile/features/assistant/views/widgets/chat_message.dart';

import 'test_doubles.dart';

void main() {
  testWidgets('choice sends once and remains selected', (
    WidgetTester tester,
  ) async {
    final TestChatController chat = TestChatController();
    await _pumpMessage(
      tester,
      chat,
      testMessage(
        choices: const ChatChoices(
          question: 'Ngân sách?',
          options: <String>['Dưới 3 tỷ', '3 - 5 tỷ'],
        ),
      ),
    );
    await tester.tap(find.text('Dưới 3 tỷ'));
    await tester.tap(find.text('Dưới 3 tỷ'));
    expect(chat.sent, <String>['Dưới 3 tỷ']);
  });

  testWidgets('busy disables all choices', (WidgetTester tester) async {
    final TestChatController chat = TestChatController(testBusy: true);
    await _pumpMessage(
      tester,
      chat,
      testMessage(
        choices: const ChatChoices(
          question: 'Ngân sách?',
          options: <String>['Dưới 3 tỷ', '3 - 5 tỷ'],
        ),
      ),
      choicesEnabled: false,
    );
    await tester.tap(find.text('Dưới 3 tỷ'));
    expect(chat.sent, isEmpty);
  });

  testWidgets('waking state announces the waking sentence', (
    WidgetTester tester,
  ) async {
    final TestChatController chat = TestChatController(testWaking: true);
    await _pumpMessage(tester, chat, testMessage(status: ChatStatus.sending));
    expect(
      find.text('Máy chủ đang khởi động, vui lòng chờ thêm một chút…'),
      findsOneWidget,
    );
  });

  testWidgets('failed state keeps partial text and shows server error', (
    WidgetTester tester,
  ) async {
    final TestChatController chat = TestChatController(
      testError: 'Máy chủ bận',
    );
    await _pumpMessage(
      tester,
      chat,
      testMessage(text: 'Phần trả lời', status: ChatStatus.failed),
      lastFailed: true,
    );
    expect(find.text('Phần trả lời'), findsOneWidget);
    expect(find.text('Máy chủ bận'), findsOneWidget);
  });

  testWidgets('retry calls the controller and is not offered on old failures', (
    WidgetTester tester,
  ) async {
    final TestChatController chat = TestChatController(testError: 'Lỗi');
    await _pumpMessage(
      tester,
      chat,
      testMessage(status: ChatStatus.failed),
      lastFailed: true,
    );
    await tester.tap(find.text('Thử lại'));
    expect(chat.retryCalls, 1);
    await _pumpMessage(
      tester,
      chat,
      testMessage(id: 'old', status: ChatStatus.failed),
      lastFailed: false,
    );
    expect(find.text('Thử lại'), findsNothing);
  });

  testWidgets('action confirmation ignores a double tap', (
    WidgetTester tester,
  ) async {
    final TestChatController chat = TestChatController();
    chat.actionCompleter = Completer<void>();
    final ChatAction action = ChatAction(
      id: 'action-1',
      tool: 'booking',
      summary: 'Đặt lịch xem',
      state: ChatActionState.pending,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatActionCard(action: action, controller: chat),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Xác nhận'));
    await tester.tap(find.text('Xác nhận'));
    expect(chat.confirmCalls, 1);
  });
}

Future<void> _pumpMessage(
  WidgetTester tester,
  TestChatController chat,
  ChatMessage message, {
  bool choicesEnabled = true,
  bool lastFailed = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ChangeNotifierProvider<ChatController>.value(
          value: chat,
          child: ChatMessageView(
            message: message,
            choicesEnabled: choicesEnabled,
            lastFailed: lastFailed,
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}
