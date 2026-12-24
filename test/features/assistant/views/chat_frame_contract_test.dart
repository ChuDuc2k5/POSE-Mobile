// Acceptance cases for the chat page, written by the reviewer.
import 'package:dio/dio.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/features/assistant/controllers/chat_controller.dart';
import 'package:pose_mobile/features/assistant/controllers/history_controller.dart';
import 'package:pose_mobile/features/assistant/models/chat_models.dart';
import 'package:pose_mobile/features/assistant/services/assistant_service.dart';
import 'package:pose_mobile/features/assistant/views/assistant_view.dart';
import 'package:pose_mobile/features/assistant/views/widgets/chat_composer.dart';
import 'package:pose_mobile/features/assistant/views/widgets/chat_header.dart';

import 'test_doubles.dart' show TestHistoryController;

AssistantService _service() =>
    AssistantService(ApiClient(Dio(), const AppConfig()));

class _Chat extends ChatController {
  _Chat([this._items = const <ChatMessage>[]]) : super(_service());

  List<ChatMessage> _items;
  bool isBusy = false;
  bool isOpening = false;
  bool isOffline = false;
  final List<String> sent = <String>[];

  @override
  List<ChatMessage> get messages => _items;
  @override
  bool get busy => isBusy;
  @override
  bool get opening => isOpening;
  @override
  bool get offline => isOffline;
  @override
  bool get waking => false;
  @override
  String? get error => 'Máy chủ bận.';

  void put(List<ChatMessage> value) {
    _items = value;
    notifyListeners();
  }

  void change(VoidCallback update) {
    update();
    notifyListeners();
  }

  @override
  Future<void> send(String text) async => sent.add(text);
}

ChatMessage _message(
  String id,
  String text, {
  ChatRole role = ChatRole.assistant,
  ChatStatus status = ChatStatus.done,
}) => ChatMessage(
  id: id,
  role: role,
  text: text,
  status: status,
  createdAt: DateTime.utc(2026, 12, 24),
);

List<ChatMessage> _long([int count = 30]) => <ChatMessage>[
  for (int index = 0; index < count; index++)
    _message(
      'm$index',
      'Tin nhắn số $index',
      role: index.isEven ? ChatRole.user : ChatRole.assistant,
    ),
];

Future<void> _pump(
  WidgetTester tester,
  _Chat chat, {
  Size size = const Size(390, 844),
  double scale = 1,
  double keyboard = 0,
  bool reduced = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<ChatController>.value(value: chat),
        ChangeNotifierProvider<HistoryController>.value(
          value: TestHistoryController(),
        ),
      ],
      child: MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(scale),
            viewInsets: EdgeInsets.only(bottom: keyboard),
            disableAnimations: reduced,
          ),
          child: const AssistantView(),
        ),
      ),
    ),
  );
  await _settle(tester);
}

/// The page has endless pulses, so it never settles by itself.
Future<void> _settle(WidgetTester tester) async {
  for (int step = 0; step < 12; step++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

ScrollPosition _position(WidgetTester tester) => tester
    .state<ScrollableState>(
      find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    )
    .position;

double _toEnd(WidgetTester tester) =>
    _position(tester).maxScrollExtent - _position(tester).pixels;

Finder _button(String label) => find.byWidgetPredicate(
  (Widget widget) => widget is Semantics && widget.properties.label == label,
);

double _opacityOf(WidgetTester tester, Finder finder) => tester
    .widgetList<Widget>(
      find.ancestor(
        of: finder,
        matching: find.byWidgetPredicate(
          (Widget widget) => widget is Opacity || widget is FadeTransition,
        ),
      ),
    )
    .fold<double>(
      1,
      (double value, Widget widget) =>
          value *
          (widget is Opacity
              ? widget.opacity
              : (widget as FadeTransition).opacity.value),
    );

void main() {
  testWidgets('opens at the newest message', (WidgetTester tester) async {
    await _pump(tester, _Chat(_long()));
    expect(_position(tester).maxScrollExtent, greaterThan(300));
    expect(_toEnd(tester), lessThan(1));
  });

  testWidgets('a message sent while reading old ones scrolls to the end', (
    WidgetTester tester,
  ) async {
    final _Chat chat = _Chat(_long());
    await _pump(tester, chat);
    await tester.drag(find.byType(ListView), const Offset(0, 600));
    await _settle(tester);
    expect(_toEnd(tester), greaterThan(300));
    chat.put(<ChatMessage>[
      ..._long(),
      _message('new', 'Câu hỏi mới', role: ChatRole.user),
      _message('wait', '', status: ChatStatus.sending),
    ]);
    await _settle(tester);
    expect(_toEnd(tester), lessThan(1));
  });

  testWidgets('a long answer is shown from its question, not from its end', (
    WidgetTester tester,
  ) async {
    final _Chat chat = _Chat(_long());
    await _pump(tester, chat);
    final ChatMessage question = _message(
      'new',
      'Câu hỏi mới',
      role: ChatRole.user,
    );
    for (int size = 0; size <= 60; size += 10) {
      chat.put(<ChatMessage>[
        ..._long(),
        question,
        _message(
          'answer',
          List<String>.filled(size, 'Một dòng trả lời.').join('\n'),
          status: ChatStatus.sending,
        ),
      ]);
      await _settle(tester);
    }
    expect(find.text('Câu hỏi mới').hitTestable(), findsOneWidget);
    expect(_toEnd(tester), greaterThan(300));
    await tester.tap(_button('Xuống cuối'));
    await _settle(tester);
    expect(_toEnd(tester), lessThan(1));
  });

  testWidgets('the message field has one border only', (
    WidgetTester tester,
  ) async {
    await _pump(tester, _Chat());
    final InputDecorator field = tester.widget(find.byType(InputDecorator));
    expect(field.decoration.enabledBorder, InputBorder.none);
    expect(field.decoration.focusedBorder, InputBorder.none);
    expect(field.decoration.filled, isFalse);
  });

  testWidgets('sending during a fling still reaches the end', (
    WidgetTester tester,
  ) async {
    final _Chat chat = _Chat(_long(60));
    await _pump(tester, chat);
    await tester.fling(find.byType(ListView), const Offset(0, 300), 2500);
    await tester.pump(const Duration(milliseconds: 50));
    chat.put(<ChatMessage>[
      ..._long(60),
      _message('new', 'Câu hỏi mới', role: ChatRole.user),
      _message('wait', '', status: ChatStatus.sending),
    ]);
    await _settle(tester);
    await _settle(tester);
    expect(_toEnd(tester), lessThan(1));
  });

  testWidgets('a growing answer does not move someone reading old messages', (
    WidgetTester tester,
  ) async {
    final _Chat chat = _Chat(<ChatMessage>[
      ..._long(),
      _message('answer', 'Một', status: ChatStatus.sending),
    ]);
    await _pump(tester, chat);
    await tester.drag(find.byType(ListView), const Offset(0, 600));
    await _settle(tester);
    final double before = _position(tester).pixels;
    chat.put(<ChatMessage>[
      ..._long(),
      _message('answer', 'Một dòng\n' * 20, status: ChatStatus.sending),
    ]);
    await _settle(tester);
    expect(_position(tester).pixels, closeTo(before, 1));
    expect(_button('Xuống cuối'), findsWidgets);
    await tester.tap(find.byIcon(LucideIcons.arrowDown).last);
    await _settle(tester);
    expect(_toEnd(tester), lessThan(1));
    expect(find.byIcon(LucideIcons.arrowDown), findsNothing);
  });

  testWidgets('a growing answer is followed at the end', (
    WidgetTester tester,
  ) async {
    final _Chat chat = _Chat(<ChatMessage>[
      ..._long(),
      _message('answer', 'Một', status: ChatStatus.sending),
    ]);
    await _pump(tester, chat);
    for (final int lines in <int>[4, 9, 25]) {
      chat.put(<ChatMessage>[
        ..._long(),
        _message('answer', 'Một dòng\n' * lines, status: ChatStatus.sending),
      ]);
      await _settle(tester);
      expect(_toEnd(tester), lessThan(1));
    }
  });

  testWidgets('a finger on the list is never pulled away', (
    WidgetTester tester,
  ) async {
    final _Chat chat = _Chat(<ChatMessage>[
      ..._long(),
      _message('answer', 'Một', status: ChatStatus.sending),
    ]);
    await _pump(tester, chat);
    final TestGesture finger = await tester.startGesture(
      tester.getCenter(find.byType(ListView)),
    );
    await finger.moveBy(const Offset(0, 40));
    await finger.moveBy(const Offset(0, 40));
    await tester.pump();
    final double before = _position(tester).pixels;
    chat.put(<ChatMessage>[
      ..._long(),
      _message('answer', 'Một dòng\n' * 20, status: ChatStatus.sending),
    ]);
    await tester.pump();
    await tester.pump();
    expect(_position(tester).pixels, closeTo(before, 1));
    await finger.up();
    await _settle(tester);
  });

  testWidgets('the keyboard does not hide the newest message', (
    WidgetTester tester,
  ) async {
    final _Chat chat = _Chat(_long());
    await _pump(tester, chat);
    await _pump(tester, chat, keyboard: 300);
    expect(_toEnd(tester), lessThan(1));
  });

  testWidgets('a new message enters with a full, uninterrupted animation', (
    WidgetTester tester,
  ) async {
    final _Chat chat = _Chat(<ChatMessage>[
      _message('old', 'Cũ', role: ChatRole.user),
    ]);
    await _pump(tester, chat);
    chat.put(<ChatMessage>[
      _message('old', 'Cũ', role: ChatRole.user),
      _message('new', 'Mới'),
    ]);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    final double early = _opacityOf(tester, find.textContaining('Mới'));
    expect(early, inExclusiveRange(0, 1));
    chat.change(() {});
    await tester.pump(const Duration(milliseconds: 10));
    final double next = _opacityOf(tester, find.textContaining('Mới'));
    expect(next, inExclusiveRange(0, 1));
    await _settle(tester);
    expect(_opacityOf(tester, find.textContaining('Mới')), 1);
  });

  testWidgets('an old message that scrolls back is not animated again', (
    WidgetTester tester,
  ) async {
    final _Chat chat = _Chat(_long(60));
    await _pump(tester, chat);
    _position(tester).jumpTo(0);
    await tester.pump();
    expect(_opacityOf(tester, find.text('Tin nhắn số 0')), 1);
    expect(_opacityOf(tester, find.textContaining('Tin nhắn số 1').first), 1);
  });

  testWidgets('an opened conversation appears at once, not one by one', (
    WidgetTester tester,
  ) async {
    final _Chat chat = _Chat()..isOpening = true;
    await _pump(tester, chat);
    chat.change(() {
      chat.isOpening = false;
      chat._items = _long(4);
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(_opacityOf(tester, find.text('Tin nhắn số 0')), greaterThan(.99));
  });

  testWidgets('long press copies the whole answer once, without marks', (
    WidgetTester tester,
  ) async {
    final List<String> copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (MethodCall call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add(
            (call.arguments as Map<Object?, Object?>)['text']! as String,
          );
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await _pump(
      tester,
      _Chat(<ChatMessage>[_message('a', '**Giá** tốt\nDòng hai')]),
    );
    await tester.longPress(find.textContaining('Dòng hai'));
    await _settle(tester);
    expect(copied, <String>['Giá tốt\nDòng hai']);
    expect(find.text('Đã sao chép'), findsOneWidget);
    expect(find.byType(SelectableText), findsNothing);
  });

  testWidgets('user bubble hugs short text and stops at 78 percent', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      _Chat(<ChatMessage>[
        _message('a', 'Ok', role: ChatRole.user),
        _message('b', 'dài ' * 60, role: ChatRole.user),
      ]),
    );
    double bubble(Finder text) => tester
        .getSize(
          find.ancestor(of: text, matching: find.byType(DecoratedBox)).first,
        )
        .width;
    expect(bubble(find.text('Ok')), lessThan(90));
    final double wide = bubble(find.textContaining('dài'));
    expect(wide, inInclusiveRange(200, 390 * .78 + 1));
  });

  testWidgets('the online dot keeps pulsing', (WidgetTester tester) async {
    await _pump(tester, _Chat());
    final Finder dot = find.descendant(
      of: find.byType(ChatHeader),
      matching: find.byType(Opacity),
    );
    await tester.pump(const Duration(seconds: 6));
    final Set<String> values = <String>{};
    for (int step = 0; step < 6; step++) {
      await tester.pump(const Duration(milliseconds: 170));
      values.add(tester.widget<Opacity>(dot.first).opacity.toStringAsFixed(3));
    }
    expect(values.length, greaterThan(3));
  });

  testWidgets('the offline strip opens and closes smoothly', (
    WidgetTester tester,
  ) async {
    final _Chat chat = _Chat(_long(2));
    await _pump(tester, chat);
    double top() => tester.getTopLeft(find.byType(ListView)).dy;
    final double closed = top();
    chat.change(() => chat.isOffline = true);
    await _settle(tester);
    final double open = top();
    expect(open, greaterThan(closed + 20));
    chat.change(() => chat.isOffline = false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(top(), inExclusiveRange(closed, open));
    await _settle(tester);
    expect(top(), closed);
    expect(find.textContaining('Mất kết nối'), findsNothing);
  });

  testWidgets('spaces alone leave the send button off', (
    WidgetTester tester,
  ) async {
    final _Chat chat = _Chat();
    await _pump(tester, chat);
    await tester.enterText(find.byType(TextField), '   ');
    await tester.pump();
    final IconButton send = tester.widget<IconButton>(
      find
          .descendant(
            of: find.byType(ChatComposer),
            matching: find.byType(IconButton),
          )
          .last,
    );
    expect(send.onPressed, isNull);
  });

  testWidgets('small screen, large text and keyboard fit in every state', (
    WidgetTester tester,
  ) async {
    for (final _Chat chat in <_Chat>[
      _Chat(),
      _Chat(_long()),
      _Chat(<ChatMessage>[
        _message('q', 'Hỏi', role: ChatRole.user),
        _message('f', '', status: ChatStatus.failed),
      ]),
      _Chat(_long(2))..isOffline = true,
    ]) {
      await _pump(
        tester,
        chat,
        size: const Size(320, 568),
        scale: 1.3,
        keyboard: 260,
      );
      expect(tester.takeException(), isNull);
      expect(
        tester.getBottomLeft(find.byType(TextField)).dy,
        lessThanOrEqualTo(568 - 260),
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('reduced motion leaves nothing running', (
    WidgetTester tester,
  ) async {
    await _pump(
      tester,
      _Chat(<ChatMessage>[
        _message('q', 'Hỏi', role: ChatRole.user),
        _message('a', '', status: ChatStatus.sending),
      ]),
      reduced: true,
    );
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('hover changes a suggestion card', (WidgetTester tester) async {
    await _pump(tester, _Chat());
    final Finder card = find.text('Tư vấn đất nền TP.HCM');
    List<String> look() => tester
        .widgetList<Transform>(
          find.ancestor(of: card, matching: find.byType(Transform)),
        )
        .map((Transform value) => value.transform.toString())
        .toList();
    final List<String> before = look();
    final TestGesture mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
    );
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(card));
    await _settle(tester);
    expect(look(), isNot(before));
  });
}
