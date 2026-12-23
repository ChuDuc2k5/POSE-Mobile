import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:pose_mobile/features/assistant/controllers/chat_controller.dart';
import 'package:pose_mobile/features/assistant/controllers/history_controller.dart';
import 'package:pose_mobile/features/assistant/models/chat_models.dart';
import 'package:pose_mobile/features/assistant/views/assistant_view.dart';
import 'package:pose_mobile/features/assistant/views/widgets/chat_header.dart';
import 'package:pose_mobile/features/assistant/views/widgets/chat_message.dart';

import 'test_doubles.dart';

void main() {
  testWidgets('header exposes the three navigation actions', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatHeader(
            hasMessages: true,
            onHistory: _noop,
            onNew: _noop,
            onHandoff: _noop,
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Lịch sử trò chuyện'), findsOneWidget);
    expect(find.bySemanticsLabel('Cuộc trò chuyện mới'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Chuyển sang nhân viên tư vấn'),
      findsOneWidget,
    );
  });

  testWidgets('new conversation is hidden without messages', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatHeader(
            hasMessages: false,
            onHistory: _noop,
            onNew: _noop,
            onHandoff: _noop,
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Cuộc trò chuyện mới'), findsNothing);
  });

  testWidgets('offline banner shows the requested message', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: ChatOfflineBanner())),
    );
    await tester.pump();
    expect(
      find.text('Mất kết nối. Kiểm tra mạng rồi thử lại.'),
      findsOneWidget,
    );
  });

  testWidgets('frame loads recent history once after its first frame', (
    WidgetTester tester,
  ) async {
    final TestChatController chat = TestChatController();
    final TestHistoryController history = TestHistoryController();
    await tester.pumpWidget(
      MaterialApp(
        home: ChangeNotifierProvider<ChatController>.value(
          value: chat,
          child: ChangeNotifierProvider<HistoryController>.value(
            value: history,
            child: const AssistantView(),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(history.loadCalls, 1);
  });

  testWidgets('opening mode shows the animated skeleton', (
    WidgetTester tester,
  ) async {
    final TestChatController chat = TestChatController(testOpening: true);
    await _pumpAssistant(tester, chat, TestHistoryController());
    expect(find.byType(ChatOpeningSkeleton), findsOneWidget);
  });

  testWidgets('opening mode cross-fades to the conversation', (
    WidgetTester tester,
  ) async {
    final TestChatController chat = TestChatController(testOpening: true);
    await _pumpAssistant(tester, chat, TestHistoryController());
    chat.testOpening = false;
    chat.setMessages(<ChatMessage>[testMessage(text: 'Xin chào')]);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(ChatMessageView), findsOneWidget);
  });

  testWidgets('offline mode exposes the connection strip', (
    WidgetTester tester,
  ) async {
    final TestChatController chat = TestChatController(testOffline: true);
    await _pumpAssistant(tester, chat, TestHistoryController());
    expect(find.byType(ChatOfflineBanner), findsOneWidget);
  });

  testWidgets('reconnecting removes the offline strip', (
    WidgetTester tester,
  ) async {
    final TestChatController chat = TestChatController(testOffline: true);
    await _pumpAssistant(tester, chat, TestHistoryController());
    chat.testOffline = false;
    chat.notifyListeners();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(find.byType(ChatOfflineBanner), findsNothing);
  });

  testWidgets('conversation mode renders both message roles', (
    WidgetTester tester,
  ) async {
    final TestChatController chat = TestChatController(
      messages: <ChatMessage>[
        testMessage(id: 'assistant', text: 'Xin chào'),
        testMessage(id: 'user', role: ChatRole.user, text: 'Ok'),
      ],
    );
    await _pumpAssistant(tester, chat, TestHistoryController());
    expect(find.byType(ChatMessageView), findsNWidgets(2));
    expect(find.text('Ok'), findsOneWidget);
  });

  testWidgets('new messages render after the controller changes', (
    WidgetTester tester,
  ) async {
    final TestChatController chat = TestChatController();
    await _pumpAssistant(tester, chat, TestHistoryController());
    chat.setMessages(<ChatMessage>[testMessage(text: 'Mới')]);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Mới'), findsOneWidget);
  });

  testWidgets('a short user message keeps its intrinsic bubble width', (
    WidgetTester tester,
  ) async {
    final TestChatController chat = TestChatController(
      messages: <ChatMessage>[
        testMessage(id: 'user', role: ChatRole.user, text: 'Ok'),
      ],
    );
    await _pumpAssistant(tester, chat, TestHistoryController());
    final Size bubbleText = tester.getSize(find.text('Ok'));
    expect(bubbleText.width, lessThan(100));
  });

  testWidgets('long conversation provides a scrollable message list', (
    WidgetTester tester,
  ) async {
    final List<ChatMessage> messages = <ChatMessage>[
      for (int index = 0; index < 14; index++)
        testMessage(id: 'message-$index', text: 'Dòng $index'),
    ];
    await _pumpAssistant(
      tester,
      TestChatController(messages: messages),
      TestHistoryController(),
    );
    expect(find.byType(ListView), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, 500));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('history remains limited to the two newest visible rows', (
    WidgetTester tester,
  ) async {
    final TestHistoryController history = TestHistoryController(
      items: <ChatSessionSummary>[
        _summary(id: 'one', title: 'Một'),
        _summary(id: 'two', title: 'Hai'),
        _summary(id: 'three', title: 'Ba'),
      ],
    );
    await _pumpAssistant(tester, TestChatController(), history);
    expect(find.text('Một'), findsOneWidget);
    expect(find.text('Hai'), findsOneWidget);
    expect(find.text('Ba'), findsNothing);
  });

  testWidgets('message updates preserve keyed message identity', (
    WidgetTester tester,
  ) async {
    final TestChatController chat = TestChatController(
      messages: <ChatMessage>[testMessage(id: 'stable', text: 'Cũ')],
    );
    await _pumpAssistant(tester, chat, TestHistoryController());
    final Finder message = find.byKey(const ValueKey<String>('stable'));
    expect(message, findsOneWidget);
    chat.setMessages(<ChatMessage>[testMessage(id: 'stable', text: 'Mới')]);
    await tester.pump();
    expect(find.byKey(const ValueKey<String>('stable')), findsOneWidget);
  });

  testWidgets('empty conversation shows the welcome surface', (
    WidgetTester tester,
  ) async {
    await _pumpAssistant(tester, TestChatController(), TestHistoryController());
    expect(find.text('Xin chào! Tôi có thể giúp gì cho bạn?'), findsOneWidget);
  });

  testWidgets('history is not loaded again when chat state changes', (
    WidgetTester tester,
  ) async {
    final TestChatController chat = TestChatController();
    final TestHistoryController history = TestHistoryController();
    await _pumpAssistant(tester, chat, history);
    chat.notifyListeners();
    await tester.pump();
    expect(history.loadCalls, 1);
  });
}

void _noop() {}

Future<void> _pumpAssistant(
  WidgetTester tester,
  TestChatController chat,
  TestHistoryController history,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: ChangeNotifierProvider<ChatController>.value(
        value: chat,
        child: ChangeNotifierProvider<HistoryController>.value(
          value: history,
          child: const AssistantView(),
        ),
      ),
    ),
  );
  await tester.pump();
}

ChatSessionSummary _summary({required String id, required String title}) {
  return ChatSessionSummary(
    id: id,
    title: title,
    updatedAt: DateTime.utc(2026, 12, 24),
    messageCount: 2,
    pinned: false,
  );
}
