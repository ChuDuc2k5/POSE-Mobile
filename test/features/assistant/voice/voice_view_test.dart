import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/core/theme/app_colors.dart';
import 'package:pose_mobile/core/theme/app_text_styles.dart';
import 'package:pose_mobile/features/assistant/controllers/voice_controller.dart';
import 'package:pose_mobile/features/assistant/models/chat_models.dart';
import 'package:pose_mobile/features/assistant/services/voice_service.dart';
import 'package:pose_mobile/features/assistant/views/voice_view.dart';
import 'package:pose_mobile/features/assistant/views/widgets/voice_actions.dart';
import 'package:pose_mobile/features/assistant/views/widgets/voice_content.dart';
import 'package:pose_mobile/features/assistant/views/widgets/voice_header.dart';
import 'package:pose_mobile/features/assistant/views/widgets/voice_orb.dart';
import 'package:provider/provider.dart';

import 'voice_test_fakes.dart';

class PageHarness {
  PageHarness({VoicePermission permission = VoicePermission.granted})
    : engine = FakeVoiceEngine(permission: permission),
      chat = FakeChatController();

  final FakeVoiceEngine engine;
  final FakeChatController chat;
  final List<ManualTimer> timers = <ManualTimer>[];

  Timer timerFactory(Duration duration, void Function() callback) {
    final ManualTimer timer = ManualTimer(duration, callback);
    timers.add(timer);
    return timer;
  }

  Widget app({bool reduced = false}) => MaterialApp.router(
    builder: (BuildContext context, Widget? child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
      child: child!,
    ),
    routerConfig: GoRouter(
      initialLocation: '/assistant/voice',
      routes: <RouteBase>[
        GoRoute(
          path: '/assistant/voice',
          builder: (_, _) => VoiceView(
            chatController: chat,
            engine: engine,
            timerFactory: timerFactory,
          ),
        ),
        GoRoute(path: '/user/assistant', builder: (_, _) => const Text('chat')),
      ],
    ),
  );

  void dispose() => chat.dispose();
}

Future<PageHarness> page(
  WidgetTester tester, {
  VoicePermission permission = VoicePermission.granted,
}) async {
  tester.view
    ..physicalSize = const Size(412, 892)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final PageHarness harness = PageHarness(permission: permission);
  addTearDown(harness.dispose);
  await tester.pumpWidget(harness.app());
  await _settle(tester);
  return harness;
}

Future<void> _settle(WidgetTester tester) async {
  for (int step = 0; step < 10; step++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

VoiceController controller(WidgetTester tester) => Provider.of<VoiceController>(
  tester.element(find.byType(VoiceContent)),
  listen: false,
);

Future<void> ask(WidgetTester tester, PageHarness harness) async {
  harness.engine.result('câu hỏi');
  harness.timers.last.fire();
  await _settle(tester);
}

void main() {
  testWidgets('granted permission skips the sheet and listens', (t) async {
    await page(t);
    expect(find.byType(VoicePermissionSheet), findsNothing);
    expect(find.text('Đang nghe… hãy nói câu hỏi của bạn'), findsOneWidget);
  });
  testWidgets('missing permission shows the explanation sheet', (t) async {
    await page(t, permission: VoicePermission.denied);
    expect(find.byType(VoicePermissionSheet), findsOneWidget);
  });
  testWidgets('closing the sheet leaves paused copy', (t) async {
    await page(t, permission: VoicePermission.denied);
    await t.tap(find.byType(ModalBarrier).last);
    await _settle(t);
    expect(find.text('Đã tạm dừng'), findsOneWidget);
  });
  testWidgets('accepting denied permission shows denied copy', (t) async {
    await page(t, permission: VoicePermission.denied);
    await t.tap(find.text('Cho phép micro'));
    await _settle(t);
    expect(find.text('TERAVA chưa được cấp quyền micro.'), findsOneWidget);
  });
  testWidgets('unavailable recognition shows device copy', (t) async {
    await page(t, permission: VoicePermission.unavailable);
    await t.tap(find.byType(ModalBarrier).last);
    await _settle(t);
    expect(
      find.text('Thiết bị chưa hỗ trợ nhận dạng tiếng Việt.'),
      findsOneWidget,
    );
  });
  testWidgets('thinking and waking titles are live', (t) async {
    final PageHarness h = await page(t);
    await ask(t, h);
    expect(find.text('Đang suy nghĩ…'), findsOneWidget);
    h.chat.wakingValue = true;
    h.chat.notifyListeners();
    await _settle(t);
    expect(find.text('Đang đánh thức trợ lý…'), findsOneWidget);
  });
  testWidgets('speaking shows its interruption prompt', (t) async {
    final PageHarness h = await page(t);
    await ask(t, h);
    h.engine.speakCompleter = Completer<void>();
    h.chat.answer('answer', 'Câu trả lời.');
    await _settle(t);
    expect(find.text('Đang trả lời'), findsOneWidget);
    expect(find.text('Chạm vào vòng tròn để ngắt lời.'), findsOneWidget);
    h.engine.speakCompleter!.complete();
  });
  testWidgets('paused shows continue', (t) async {
    await page(t);
    await controller(t).pause();
    await _settle(t);
    expect(find.text('Đã tạm dừng'), findsOneWidget);
    expect(find.text('Nói tiếp'), findsOneWidget);
  });
  testWidgets('recognizer ending without words pauses', (t) async {
    final PageHarness h = await page(t);
    h.engine.status(VoiceEngineStatus.done);
    await _settle(t);
    expect(controller(t).status, VoiceStatus.paused);
  });
  testWidgets('stop remains available while thinking', (t) async {
    final PageHarness h = await page(t);
    await ask(t, h);
    await t.tap(find.bySemanticsLabel('Dừng'));
    expect(controller(t).status, VoiceStatus.paused);
  });
  testWidgets('recognition failure shows retry', (t) async {
    final PageHarness h = await page(t);
    h.engine.error(
      const VoiceEngineError(
        VoiceEngineErrorKind.network,
        message: voiceNetworkError,
      ),
    );
    await _settle(t);
    expect(find.text(voiceNetworkError), findsOneWidget);
    expect(find.text('Thử lại'), findsOneWidget);
  });
  testWidgets('permission problem offers keyboard entry', (t) async {
    await page(t, permission: VoicePermission.denied);
    await t.tap(find.text('Cho phép micro'));
    await _settle(t);
    expect(find.text('Nhập bằng bàn phím'), findsOneWidget);
  });
  testWidgets('round actions have one semantic label each', (t) async {
    await page(t);
    expect(find.bySemanticsLabel('Dừng'), findsOneWidget);
    expect(find.bySemanticsLabel('Về cuộc trò chuyện'), findsOneWidget);
  });
  testWidgets('orb tap pauses the microphone', (t) async {
    final PageHarness h = await page(t);
    await t.tap(find.bySemanticsLabel('Điều khiển giọng nói'));
    expect(controller(t).status, VoiceStatus.paused);
    expect(h.engine.stopCalls, greaterThan(0));
  });
  testWidgets('orb Enter activates its action', (t) async {
    var calls = 0;
    await t.pumpWidget(
      MaterialApp(
        home: VoiceOrb(
          status: VoiceStatus.paused,
          soundLevel: 0,
          autofocus: true,
          onPressed: () => calls++,
        ),
      ),
    );
    await _settle(t);
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(calls, 1);
  });
  testWidgets('listings link returns to chat', (t) async {
    final PageHarness h = await page(t);
    await ask(t, h);
    h.engine.speakCompleter = Completer<void>();
    h.chat.answer(
      'answer',
      'Có một căn.',
      sources: <ChatSource>[ChatSource(property: testProperty('one'))],
    );
    await _settle(t);
    await t.tap(find.text('Xem 1 căn trong cuộc trò chuyện'));
    await _settle(t);
    expect(find.text('chat'), findsOneWidget);
    h.engine.speakCompleter!.complete();
  });
  testWidgets('confirmation link returns to chat without voice confirm', (
    t,
  ) async {
    final PageHarness h = await page(t);
    await ask(t, h);
    h.chat.answer(
      'answer',
      'Xác nhận.',
      actions: <ChatAction>[
        const ChatAction(
          id: 'confirm',
          tool: 'booking',
          summary: 'Xác nhận',
          state: ChatActionState.pending,
        ),
      ],
    );
    await _settle(t);
    expect(find.text('Xem thẻ xác nhận trong cuộc trò chuyện'), findsOneWidget);
  });
  testWidgets('answer is cleaned before display', (t) async {
    final PageHarness h = await page(t);
    await ask(t, h);
    h.chat.answer('answer', '# **Sáng** [1].');
    await _settle(t);
    expect(find.text('Sáng.'), findsOneWidget);
    expect(find.text('# **Sáng** [1].'), findsNothing);
  });
  testWidgets('hover enters the orb state', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: VoiceOrb(
          status: VoiceStatus.listening,
          soundLevel: .5,
          onPressed: _noop,
        ),
      ),
    );
    final TestGesture gesture = await t.createGesture(
      kind: PointerDeviceKind.mouse,
    );
    await gesture.addPointer();
    await gesture.moveTo(t.getCenter(find.byType(VoiceOrb)));
    await _settle(t);
    expect(find.byType(VoiceOrb), findsOneWidget);
    await gesture.removePointer();
  });
  testWidgets('compact scaled layout has no exception', (t) async {
    final PageHarness h = await page(t);
    t.view.devicePixelRatio = 1.3;
    t.view.physicalSize = const Size(416, 738.4);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await ask(t, h);
    h.chat.answer('answer', 'Dòng một. Dòng hai. Dòng ba.');
    await _settle(t);
    expect(t.takeException(), isNull);
  });
  testWidgets('reduced motion settles', (t) async {
    final PageHarness h = PageHarness();
    addTearDown(h.dispose);
    await t.pumpWidget(h.app(reduced: true));
    await t.pumpAndSettle();
    expect(find.byType(VoiceOrb), findsOneWidget);
  });
  testWidgets('voice header keeps its title centred', (t) async {
    t.view
      ..physicalSize = const Size(412, 100)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    const String title = 'CHẾ ĐỘ GIỌNG NÓI';
    final TextStyle style = AppTextStyles.mono(
      color: AppColors.onDark,
      fontSize: 10,
    );
    await t.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 412,
          height: 56,
          child: Center(child: Text(title, style: style)),
        ),
      ),
    );
    final double naturalHeight = t.getRect(find.text(title)).height;
    await t.pumpWidget(
      const MaterialApp(
        home: SizedBox(
          width: 412,
          height: 56,
          child: VoiceHeader(onBack: _noop, listening: true),
        ),
      ),
    );
    final Rect titleRect = t.getRect(find.text(title));
    expect(titleRect.center.dx, closeTo(206, 1));
    expect(titleRect.height, closeTo(naturalHeight, .01));
  });
  testWidgets('voice header fits 320 px at text scale 1.3', (t) async {
    t.view
      ..physicalSize = const Size(320, 100)
      ..devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpWidget(
      const MaterialApp(
        home: SizedBox(
          width: 320,
          height: 56,
          child: VoiceHeader(onBack: _noop, listening: true),
        ),
      ),
    );
    final Rect titleRect = t.getRect(find.text('CHẾ ĐỘ GIỌNG NÓI'));
    final Rect recordingRect = t.getRect(find.text('ĐANG GHI ÂM'));
    expect(titleRect.center.dx, closeTo(160, 1));
    expect(titleRect.right, lessThanOrEqualTo(recordingRect.left));
    expect(t.takeException(), isNull);
  });
  testWidgets('voice orb rings use most of the width', (t) async {
    await page(t);
    final Rect orbRect = t.getRect(find.byType(VoiceOrb));
    expect(orbRect.width, greaterThanOrEqualTo(412 * .7));
    expect(orbRect.height, closeTo(orbRect.width, .01));
  });
  testWidgets(
    'voice content has no scroll extent while listening without an answer',
    (t) async {
      await page(t);
      final ScrollableState scrollable = t.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      expect(scrollable.position.maxScrollExtent, closeTo(0, .01));
    },
  );
  testWidgets('back releases microphone and speech', (t) async {
    final PageHarness h = await page(t);
    h.engine.speakCompleter = Completer<void>();
    await ask(t, h);
    h.chat.answer('answer', 'Đang đọc.');
    await _settle(t);
    await t.tap(find.bySemanticsLabel('Quay lại'));
    await _settle(t);
    expect(h.engine.stopCalls, greaterThan(0));
    expect(h.engine.stopSpeakingCalls, greaterThan(0));
    h.engine.speakCompleter!.complete();
  });
}

void _noop() {}
