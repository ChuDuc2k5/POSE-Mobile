import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/core/widgets/link_button.dart';
import 'package:pose_mobile/features/assistant/models/chat_models.dart';
import 'package:pose_mobile/features/assistant/views/widgets/chat_welcome.dart';

import 'test_doubles.dart';

void main() {
  testWidgets('suggestion sends its exact text', (WidgetTester tester) async {
    final TestChatController chat = TestChatController();
    await _pump(tester, chat, TestHistoryController());
    await tester.tap(find.text('Căn hộ dưới 3,5 tỷ ở Thủ Đức'));
    expect(chat.sent, <String>['Căn hộ dưới 3,5 tỷ ở Thủ Đức']);
  });

  testWidgets('suggestions render as four lively cards', (
    WidgetTester tester,
  ) async {
    await _pump(tester, TestChatController(), TestHistoryController());
    expect(find.byType(LinkButton), findsNWidgets(4));
  });

  testWidgets('cards use one column at 320 and scale 1.3', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
        child: MaterialApp(
          home: Scaffold(
            body: ChatWelcome(
              chat: TestChatController(),
              history: TestHistoryController(),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(LinkButton), findsNWidgets(4));
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty history titles use the conversation fallback', (
    WidgetTester tester,
  ) async {
    final TestHistoryController history = TestHistoryController(
      items: <ChatSessionSummary>[_summary(id: 'empty', title: '')],
    );
    await _pump(tester, TestChatController(), history);
    expect(find.text('Cuộc trò chuyện'), findsOneWidget);
  });

  testWidgets('recent rows show calendar-day labels in Vietnam time', (
    WidgetTester tester,
  ) async {
    final TestHistoryController history = TestHistoryController(
      items: <ChatSessionSummary>[
        _summary(
          id: 'today',
          title: 'Căn hôm nay',
          at: DateTime.utc(2026, 12, 23, 18),
        ),
        _summary(
          id: 'yesterday',
          title: 'Căn hôm qua',
          at: DateTime.utc(2026, 12, 22, 18),
        ),
      ],
    );
    await _pump(
      tester,
      TestChatController(),
      history,
      clock: () => DateTime.utc(2026, 12, 24, 1),
    );
    expect(find.text('Hôm nay'), findsOneWidget);
    expect(find.text('Hôm qua'), findsOneWidget);
  });

  testWidgets('recent row opens the selected conversation', (
    WidgetTester tester,
  ) async {
    final TestHistoryController history = TestHistoryController(
      items: <ChatSessionSummary>[_summary(id: 'session-1', title: 'Căn hộ')],
    );
    final TestChatController chat = TestChatController();
    await _pump(tester, chat, history);
    await tester.tap(find.text('Căn hộ'));
    expect(chat.opened, <String>['session-1']);
  });

  testWidgets('recent rows include the conversation icon', (
    WidgetTester tester,
  ) async {
    final TestHistoryController history = TestHistoryController(
      items: <ChatSessionSummary>[_summary(id: 'session-1', title: 'Căn hộ')],
    );
    await _pump(tester, TestChatController(), history);
    expect(find.byIcon(LucideIcons.messageCircle), findsOneWidget);
  });

  testWidgets('recent row exposes one combined semantic action', (
    WidgetTester tester,
  ) async {
    final TestHistoryController history = TestHistoryController(
      items: <ChatSessionSummary>[_summary(id: 'session-1', title: 'Căn hộ')],
    );
    await _pump(tester, TestChatController(), history);
    await tester.pump(const Duration(seconds: 1));
    expect(find.bySemanticsLabel('Mở Căn hộ'), findsOneWidget);
  });

  testWidgets('suggestion exposes one combined semantic action', (
    WidgetTester tester,
  ) async {
    await _pump(tester, TestChatController(), TestHistoryController());
    expect(
      find.bySemanticsLabel('Căn hộ dưới 3,5 tỷ ở Thủ Đức'),
      findsOneWidget,
    );
  });

  testWidgets('older history rows use a relative day label', (
    WidgetTester tester,
  ) async {
    final TestHistoryController history = TestHistoryController(
      items: <ChatSessionSummary>[
        _summary(id: 'older', title: 'Căn cũ', at: DateTime.utc(2026, 12, 20)),
      ],
    );
    await _pump(
      tester,
      TestChatController(),
      history,
      clock: () => DateTime.utc(2026, 12, 24),
    );
    expect(find.text('4 ngày trước'), findsOneWidget);
  });
}

ChatSessionSummary _summary({
  required String id,
  required String title,
  DateTime? at,
}) {
  return ChatSessionSummary(
    id: id,
    title: title,
    updatedAt: at ?? DateTime.utc(2026, 12, 24),
    messageCount: 2,
    pinned: false,
  );
}

Future<void> _pump(
  WidgetTester tester,
  TestChatController chat,
  TestHistoryController history, {
  DateTime Function()? clock,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ChatWelcome(chat: chat, history: history, clock: clock),
      ),
    ),
  );
  await tester.pump();
}
