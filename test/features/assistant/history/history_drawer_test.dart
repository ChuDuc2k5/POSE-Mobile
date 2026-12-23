import 'dart:async';
import 'dart:ui' show Tristate;

import 'package:dio/dio.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/features/assistant/controllers/chat_controller.dart';
import 'package:pose_mobile/features/assistant/controllers/history_controller.dart';
import 'package:pose_mobile/features/assistant/services/assistant_service.dart';
import 'package:pose_mobile/features/assistant/views/history_drawer.dart';
import 'package:provider/provider.dart';

import '../../../support/test_doubles.dart';

Map<String, dynamic> _row(String id, {bool pinned = false}) =>
    <String, dynamic>{
      'id': id,
      'title': 'Conversation $id',
      'updated_at': '2026-12-24T02:00:00Z',
      'pinned': pinned,
    };

class _DrawerHarness {
  _DrawerHarness({
    required this.history,
    required this.chat,
    required this.adapter,
  });

  final HistoryController history;
  final ChatController chat;
  final FakeHttpAdapter adapter;
}

_DrawerHarness _harness({
  List<Map<String, dynamic>> rows = const <Map<String, dynamic>>[],
  int sessionsStatus = 200,
  String? deleteMessage,
  Completer<ResponseBody>? pendingSessions,
}) {
  late final FakeHttpAdapter adapter;
  int sessionCalls = 0;
  adapter = FakeHttpAdapter((RequestOptions options) async {
    if (options.method == 'GET' &&
        options.path.contains('/ai/sessions') &&
        !options.path.contains('/ai/sessions/')) {
      if (pendingSessions != null) return pendingSessions.future;
      sessionCalls++;
      return jsonResponse(
        <String, dynamic>{'items': rows},
        statusCode: sessionsStatus == 500 && sessionCalls > 1
            ? 200
            : sessionsStatus,
      );
    }
    if (options.method == 'DELETE') {
      return jsonResponse(<String, dynamic>{
        'message': deleteMessage ?? 'deleted',
      }, statusCode: deleteMessage == null ? 200 : 500);
    }
    if (options.path.endsWith('/ai/sessions/s1')) {
      return jsonResponse(<String, dynamic>{
        'session': <String, dynamic>{'id': 's1', 'messages': <dynamic>[]},
      });
    }
    return jsonResponse(<String, dynamic>{});
  });
  final Dio dio = Dio()..httpClientAdapter = adapter;
  final AssistantService service = AssistantService(
    ApiClient(dio, const AppConfig()),
  );
  final HistoryController history = HistoryController(
    service,
    MemorySecureStore(),
    userId: () => 'drawer-user',
    now: () => DateTime.utc(2026, 12, 24, 3),
  );
  final ChatController chat = ChatController(service, instantResponses: true);
  return _DrawerHarness(history: history, chat: chat, adapter: adapter);
}

Future<void> _pumpDrawer(WidgetTester tester, _DrawerHarness h) async {
  await tester.pumpWidget(
    MultiProvider(
      providers: <ChangeNotifierProvider<ChangeNotifier>>[
        ChangeNotifierProvider<HistoryController>.value(value: h.history),
        ChangeNotifierProvider<ChatController>.value(value: h.chat),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (BuildContext context) => TextButton(
              onPressed: () => showHistoryDrawer(context),
              child: const Text('open history'),
            ),
          ),
        ),
      ),
    ),
  );
  unawaited(h.history.load());
  await tester.pump();
  await tester.tap(find.text('open history'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void _dispose(_DrawerHarness h) {
  h.history.dispose();
  h.chat.dispose();
}

/// Lets requests answer and transitions finish; the page has endless pulses.
Future<void> _settle(WidgetTester tester) async {
  for (int step = 0; step < 10; step++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('drawer shows its loading skeleton before history arrives', (
    WidgetTester tester,
  ) async {
    final Completer<ResponseBody> pending = Completer<ResponseBody>();
    final _DrawerHarness h = _harness(pendingSessions: pending);
    addTearDown(() => _dispose(h));
    await _pumpDrawer(tester, h);
    expect(find.byType(ListView), findsOneWidget);
    pending.complete(jsonResponse(<String, dynamic>{'items': <dynamic>[]}));
    await _settle(tester);
  });

  testWidgets('drawer shows the empty state', (WidgetTester tester) async {
    final _DrawerHarness h = _harness();
    addTearDown(() => _dispose(h));
    await _pumpDrawer(tester, h);
    await _settle(tester);
    expect(find.textContaining('Chưa có'), findsOneWidget);
  });

  testWidgets('drawer shows a retry action after a list failure', (
    WidgetTester tester,
  ) async {
    final _DrawerHarness h = _harness(sessionsStatus: 500);
    addTearDown(() => _dispose(h));
    await _pumpDrawer(tester, h);
    await _settle(tester);
    expect(find.text('Thử lại'), findsOneWidget);
  });

  testWidgets('retry reloads the drawer rows', (WidgetTester tester) async {
    final _DrawerHarness h = _harness(
      rows: <Map<String, dynamic>>[_row('s1')],
      sessionsStatus: 500,
    );
    addTearDown(() => _dispose(h));
    await _pumpDrawer(tester, h);
    await _settle(tester);
    expect(find.text('Thử lại'), findsOneWidget);
    h.adapter.requests.clear();
    await tester.tap(find.text('Thử lại'));
    await _settle(tester);
    expect(h.history.items, hasLength(1));
  });

  testWidgets('drawer renders a loaded conversation row', (
    WidgetTester tester,
  ) async {
    final _DrawerHarness h = _harness(rows: <Map<String, dynamic>>[_row('s1')]);
    addTearDown(() => _dispose(h));
    await _pumpDrawer(tester, h);
    expect(find.text('Conversation s1'), findsOneWidget);
    expect(find.text('HÔM NAY'), findsOneWidget);
  });

  testWidgets('new conversation closes the drawer and clears chat', (
    WidgetTester tester,
  ) async {
    final _DrawerHarness h = _harness(rows: <Map<String, dynamic>>[_row('s1')]);
    addTearDown(() => _dispose(h));
    h.chat.startNew();
    await _pumpDrawer(tester, h);
    await tester.tap(find.textContaining('Cuộc trò chuyện mới'));
    await _settle(tester);
    expect(find.text('Conversation s1'), findsNothing);
    expect(h.chat.sessionId, isNull);
  });

  testWidgets('tapping a row closes the drawer and opens its session', (
    WidgetTester tester,
  ) async {
    final _DrawerHarness h = _harness(rows: <Map<String, dynamic>>[_row('s1')]);
    addTearDown(() => _dispose(h));
    await _pumpDrawer(tester, h);
    await tester.tap(find.text('Conversation s1'));
    await _settle(tester);
    expect(find.text('Conversation s1'), findsNothing);
    expect(h.chat.sessionId, 's1');
  });

  testWidgets('swiping a row reveals pin and delete actions', (
    WidgetTester tester,
  ) async {
    final _DrawerHarness h = _harness(rows: <Map<String, dynamic>>[_row('s1')]);
    addTearDown(() => _dispose(h));
    await _pumpDrawer(tester, h);
    await tester.drag(find.text('Conversation s1'), const Offset(-240, 0));
    await _settle(tester);
    expect(find.text('Ghim'), findsOneWidget);
    expect(find.text('Xoá'), findsOneWidget);
  });

  testWidgets('swipe pin updates the row state', (WidgetTester tester) async {
    final _DrawerHarness h = _harness(rows: <Map<String, dynamic>>[_row('s1')]);
    addTearDown(() => _dispose(h));
    await _pumpDrawer(tester, h);
    await tester.drag(find.text('Conversation s1'), const Offset(-240, 0));
    await _settle(tester);
    await tester.tap(find.text('Ghim'));
    await _settle(tester);
    expect(h.history.items.single.pinned, isTrue);
  });

  testWidgets('more options can pin a conversation', (
    WidgetTester tester,
  ) async {
    final _DrawerHarness h = _harness(rows: <Map<String, dynamic>>[_row('s1')]);
    addTearDown(() => _dispose(h));
    await _pumpDrawer(tester, h);
    await tester.tap(find.bySemanticsLabel('Tuỳ chọn'));
    await _settle(tester);
    await tester.tap(find.text('Ghim'));
    await _settle(tester);
    expect(h.history.items.single.pinned, isTrue);
  });

  testWidgets('delete confirmation cancel keeps the conversation', (
    WidgetTester tester,
  ) async {
    final _DrawerHarness h = _harness(rows: <Map<String, dynamic>>[_row('s1')]);
    addTearDown(() => _dispose(h));
    await _pumpDrawer(tester, h);
    await tester.drag(find.text('Conversation s1'), const Offset(-240, 0));
    await _settle(tester);
    await tester.tap(find.text('Xoá'));
    await _settle(tester);
    await tester.tap(find.text('Huỷ'));
    await _settle(tester);
    expect(h.history.items, hasLength(1));
  });

  testWidgets('successful deletion removes the conversation', (
    WidgetTester tester,
  ) async {
    final _DrawerHarness h = _harness(rows: <Map<String, dynamic>>[_row('s1')]);
    addTearDown(() => _dispose(h));
    await _pumpDrawer(tester, h);
    await tester.drag(find.text('Conversation s1'), const Offset(-240, 0));
    await _settle(tester);
    await tester.tap(find.text('Xoá'));
    await _settle(tester);
    await tester.tap(find.text('Xoá').last);
    await _settle(tester);
    expect(h.history.items, isEmpty);
  });

  testWidgets('failed deletion restores the row and reports the error', (
    WidgetTester tester,
  ) async {
    final _DrawerHarness h = _harness(
      rows: <Map<String, dynamic>>[_row('s1')],
      deleteMessage: 'delete failed',
    );
    addTearDown(() => _dispose(h));
    await _pumpDrawer(tester, h);
    await tester.drag(find.text('Conversation s1'), const Offset(-240, 0));
    await _settle(tester);
    await tester.tap(find.text('Xoá'));
    await _settle(tester);
    await tester.tap(find.text('Xoá').last);
    await _settle(tester);
    expect(h.history.items, hasLength(1));
    expect(find.text('delete failed'), findsOneWidget);
  });

  testWidgets('drawer fits a compact 320 logical pixel viewport', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(416, 738);
    tester.view.devicePixelRatio = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    final _DrawerHarness h = _harness(rows: <Map<String, dynamic>>[_row('s1')]);
    addTearDown(() => _dispose(h));
    await _pumpDrawer(tester, h);
    expect(find.text('Conversation s1'), findsOneWidget);
  });

  testWidgets('pinned group is rendered before dated groups', (
    WidgetTester tester,
  ) async {
    final _DrawerHarness h = _harness(rows: <Map<String, dynamic>>[_row('s1')]);
    addTearDown(() => _dispose(h));
    await h.history.store.write(h.history.pinsKey, '["s1"]');
    await _pumpDrawer(tester, h);
    expect(h.history.groups().first.items.single.id, 's1');
  });

  testWidgets('drawer renders yesterday date labels', (
    WidgetTester tester,
  ) async {
    final _DrawerHarness h = _harness(
      rows: <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'yesterday',
          'title': 'Yesterday conversation',
          'updated_at': '2026-12-23T02:00:00Z',
        },
      ],
    );
    addTearDown(() => _dispose(h));
    await _pumpDrawer(tester, h);
    expect(find.text('Hôm qua'), findsOneWidget);
  });

  testWidgets('tapping an open row closes it without opening the session', (
    WidgetTester tester,
  ) async {
    final _DrawerHarness h = _harness(rows: <Map<String, dynamic>>[_row('s1')]);
    addTearDown(() => _dispose(h));
    await _pumpDrawer(tester, h);
    await tester.drag(find.text('Conversation s1'), const Offset(-240, 0));
    await _settle(tester);
    await tester.tap(find.text('Conversation s1'));
    await _settle(tester);
    expect(find.text('open history'), findsOneWidget);
    expect(h.chat.sessionId, isNull);
  });

  testWidgets('scrolling closes the open row', (WidgetTester tester) async {
    final _DrawerHarness h = _harness(
      rows: <Map<String, dynamic>>[_row('s1'), _row('s2')],
    );
    addTearDown(() => _dispose(h));
    await _pumpDrawer(tester, h);
    await tester.drag(find.text('Conversation s1'), const Offset(-240, 0));
    await _settle(tester);
    await tester.drag(find.byType(ListView).last, const Offset(0, -120));
    await _settle(tester);
    expect(find.text('Ghim'), findsNothing);
  });

  testWidgets('back closes the history drawer', (WidgetTester tester) async {
    final _DrawerHarness h = _harness();
    addTearDown(() => _dispose(h));
    await _pumpDrawer(tester, h);
    await tester.binding.handlePopRoute();
    await _settle(tester);
    expect(find.text('Lịch sử trò chuyện'), findsNothing);
  });

  testWidgets('left swipe closes the drawer', (WidgetTester tester) async {
    final _DrawerHarness h = _harness();
    addTearDown(() => _dispose(h));
    await _pumpDrawer(tester, h);
    await tester.dragFrom(const Offset(250, 300), const Offset(-260, 0));
    await _settle(tester);
    expect(find.text('Lịch sử trò chuyện'), findsNothing);
  });

  testWidgets('opening one row closes another row', (
    WidgetTester tester,
  ) async {
    final _DrawerHarness h = _harness(
      rows: <Map<String, dynamic>>[_row('s1'), _row('s2')],
    );
    addTearDown(() => _dispose(h));
    await _pumpDrawer(tester, h);
    await tester.drag(find.text('Conversation s1'), const Offset(-240, 0));
    await _settle(tester);
    await tester.drag(find.text('Conversation s2'), const Offset(-240, 0));
    await _settle(tester);
    expect(find.text('Ghim'), findsOneWidget);
  });

  testWidgets('current row exposes selected semantics', (
    WidgetTester tester,
  ) async {
    final _DrawerHarness h = _harness(rows: <Map<String, dynamic>>[_row('s1')]);
    addTearDown(() => _dispose(h));
    unawaited(h.chat.open('s1'));
    await _settle(tester);
    await _pumpDrawer(tester, h);
    final SemanticsNode row = tester.getSemantics(find.text('Conversation s1'));
    expect(row.flagsCollection.isSelected, Tristate.isTrue);
    expect('Conversation s1'.allMatches(row.label), hasLength(1));
  });

  testWidgets('deleting the current row starts a new conversation', (
    WidgetTester tester,
  ) async {
    final _DrawerHarness h = _harness(rows: <Map<String, dynamic>>[_row('s1')]);
    addTearDown(() => _dispose(h));
    unawaited(h.chat.open('s1'));
    await _settle(tester);
    await _pumpDrawer(tester, h);
    await tester.drag(find.text('Conversation s1'), const Offset(-240, 0));
    await _settle(tester);
    await tester.tap(find.text('Xoá'));
    await _settle(tester);
    await tester.tap(find.text('Xoá').last);
    await _settle(tester);
    expect(h.chat.sessionId, isNull);
  });

  testWidgets('drawer renders a six-day weekday label', (
    WidgetTester tester,
  ) async {
    final _DrawerHarness h = _harness(
      rows: <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'six-days',
          'title': 'Six days',
          'updated_at': '2026-12-18T02:00:00Z',
        },
      ],
    );
    addTearDown(() => _dispose(h));
    await _pumpDrawer(tester, h);
    expect(find.text('Thứ sáu'), findsOneWidget);
  });

  testWidgets('drawer renders a date after the weekday window', (
    WidgetTester tester,
  ) async {
    final _DrawerHarness h = _harness(
      rows: <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'seven-days',
          'title': 'Seven days',
          'updated_at': '2026-12-17T02:00:00Z',
        },
      ],
    );
    addTearDown(() => _dispose(h));
    await _pumpDrawer(tester, h);
    expect(find.text('17/12'), findsOneWidget);
  });

  testWidgets('drawer includes the year for an older conversation', (
    WidgetTester tester,
  ) async {
    final _DrawerHarness h = _harness(
      rows: <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'last-year',
          'title': 'Last year',
          'updated_at': '2025-12-24T02:00:00Z',
        },
      ],
    );
    addTearDown(() => _dispose(h));
    await _pumpDrawer(tester, h);
    expect(find.text('24/12/2025'), findsOneWidget);
  });
}
