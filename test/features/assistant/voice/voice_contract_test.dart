// Acceptance cases for the voice page, written by the reviewer.
import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/features/assistant/controllers/chat_controller.dart';
import 'package:pose_mobile/features/assistant/controllers/voice_controller.dart';
import 'package:pose_mobile/features/assistant/models/chat_models.dart';
import 'package:pose_mobile/features/assistant/services/assistant_service.dart';
import 'package:pose_mobile/features/assistant/services/voice_service.dart';
import 'package:pose_mobile/features/assistant/views/voice_view.dart';
import 'package:provider/provider.dart';

class _Engine implements VoiceEngine {
  _Engine({this.allowed = true});

  /// What the phone says before asking; `initialize` shows the system dialog
  /// and the person agrees.
  bool allowed;
  bool listenFails = false;
  int initialised = 0;
  int listens = 0;
  final List<String> spoken = <String>[];
  Completer<void>? sentence;
  late ValueChanged<VoiceRecognitionResult> onResult;
  ValueChanged<VoiceEngineError>? onError;

  @override
  VoicePermission get permission =>
      allowed ? VoicePermission.granted : VoicePermission.denied;

  @override
  double get soundLevel => 0;

  @override
  Future<bool> hasPermission() async => allowed;

  @override
  Future<VoicePermission> initialize({
    required ValueChanged<VoiceRecognitionResult> onResult,
    required ValueChanged<double> onSoundLevel,
    ValueChanged<VoiceEngineStatus>? onStatus,
    ValueChanged<VoiceEngineError>? onError,
  }) async {
    initialised++;
    allowed = true;
    this.onResult = onResult;
    this.onError = onError;
    return VoicePermission.granted;
  }

  @override
  Future<void> listen() async {
    listens++;
    if (listenFails) throw StateError('microphone');
  }

  @override
  Future<void> speak(String text) async {
    spoken.add(text);
    await sentence?.future;
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> stopSpeaking() async {}

  void hear(String text) =>
      onResult(VoiceRecognitionResult(text: text, isFinal: true));
}

class _Chat extends ChatController {
  _Chat() : super(AssistantService(ApiClient(Dio(), const AppConfig())));

  List<ChatMessage> items = <ChatMessage>[];
  String? problem;
  bool isBusy = false;
  int retries = 0;
  final List<String> sent = <String>[];

  @override
  List<ChatMessage> get messages => items;
  @override
  String? get error => problem;
  @override
  bool get busy => isBusy;
  @override
  bool get waking => false;

  @override
  Future<void> send(String text) async => sent.add(text);

  @override
  Future<void> retry() async {
    retries++;
    problem = null;
  }

  void answer(String text) {
    items = <ChatMessage>[
      ...items,
      ChatMessage(
        id: 'a${items.length}',
        role: ChatRole.assistant,
        text: text,
        status: ChatStatus.done,
        createdAt: DateTime.utc(2026),
      ),
    ];
    notifyListeners();
  }

  void changed() => notifyListeners();
}

class _Timers {
  final List<_Timer> all = <_Timer>[];
  Timer create(Duration duration, void Function() callback) {
    final _Timer timer = _Timer(callback);
    all.add(timer);
    return timer;
  }

  void fire() {
    for (final _Timer timer in List<_Timer>.of(all)) {
      timer.fire();
    }
  }
}

class _Timer implements Timer {
  _Timer(this.callback);
  final void Function() callback;
  bool _active = true;
  void fire() {
    if (!_active) return;
    _active = false;
    callback();
  }

  @override
  void cancel() => _active = false;
  @override
  bool get isActive => _active;
  @override
  int get tick => 0;
}

Future<void> _tick() => Future<void>.delayed(Duration.zero);

Future<void> _settle(WidgetTester tester) async {
  for (int step = 0; step < 10; step++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _open(
  WidgetTester tester,
  _Engine engine,
  _Chat chat,
  _Timers timers, {
  Size size = const Size(390, 844),
  double scale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final GoRouter router = GoRouter(
    initialLocation: '/assistant',
    routes: <RouteBase>[
      GoRoute(
        path: '/assistant',
        builder: (BuildContext context, _) => Scaffold(
          body: TextButton(
            onPressed: () => context.push('/assistant/voice'),
            child: const Text('mở giọng nói'),
          ),
        ),
        routes: <RouteBase>[
          GoRoute(
            path: 'voice',
            builder: (_, _) =>
                VoiceView(engine: engine, timerFactory: timers.create),
          ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ChangeNotifierProvider<ChatController>.value(
      value: chat,
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.tap(find.text('mở giọng nói'));
  await _settle(tester);
}

void main() {
  group('controller', () {
    late _Engine engine;
    late _Chat chat;
    late _Timers timers;
    late VoiceController voice;
    setUp(() {
      engine = _Engine();
      chat = _Chat();
      timers = _Timers();
      voice = VoiceController(
        chat,
        engine: engine,
        timerFactory: timers.create,
      );
    });
    tearDown(() {
      voice.dispose();
      chat.dispose();
    });

    test('retry after a recogniser network error listens again', () async {
      await voice.prepare();
      engine.onError!(const VoiceEngineError(VoiceEngineErrorKind.network));
      await _tick();
      expect(voice.status, VoiceStatus.failed);
      await voice.retry();
      expect(voice.status, VoiceStatus.listening);
      expect(chat.retries, 0, reason: 'must not send the old question again');
      expect(engine.listens, 2);
    });

    test('retry after the microphone did not start listens again', () async {
      engine.listenFails = true;
      await voice.prepare();
      expect(voice.status, VoiceStatus.failed);
      engine.listenFails = false;
      await voice.retry();
      expect(voice.status, VoiceStatus.listening);
      expect(chat.retries, 0);
    });

    test('retry after a chat failure asks the chat again', () async {
      await voice.prepare();
      engine.hear('Căn hộ Quận 7');
      timers.fire();
      await _tick();
      chat.problem = 'Máy chủ bận.';
      chat.changed();
      expect(voice.status, VoiceStatus.failed);
      expect(voice.errorMessage, 'Máy chủ bận.');
      await voice.retry();
      expect(chat.retries, 1);
      chat.answer('Có hai căn.');
      await _tick();
      expect(engine.spoken, <String>['Có hai căn.']);
    });

    test('an old chat error does not break listening', () async {
      chat.problem = 'Lỗi của câu trước.';
      await voice.prepare();
      chat.changed();
      expect(voice.status, VoiceStatus.listening);
    });

    test('continue works when the engine was never started', () async {
      voice.pauseBeforePermission();
      expect(voice.status, VoiceStatus.paused);
      await voice.continueListening();
      expect(engine.initialised, 1);
      expect(voice.status, VoiceStatus.listening);
    });

    test('a question waiting for a busy chat is dropped by stop', () async {
      await voice.prepare();
      chat.isBusy = true;
      engine.hear('Căn hộ Quận 7');
      timers.fire();
      await _tick();
      expect(voice.status, VoiceStatus.thinking);
      await voice.pause();
      chat.isBusy = false;
      chat.changed();
      await _tick();
      expect(chat.sent, isEmpty);
      expect(voice.status, VoiceStatus.paused);
    });

    test('interrupting the first sentence never speaks the second', () async {
      await voice.prepare();
      engine.hear('Căn hộ Quận 7');
      timers.fire();
      await _tick();
      engine.sentence = Completer<void>();
      chat.answer('Câu một. Câu hai.');
      await _tick();
      expect(engine.spoken, <String>['Câu một.']);
      await voice.orbTapped();
      engine.sentence!.complete();
      await _tick();
      expect(engine.spoken, <String>['Câu một.']);
      expect(voice.status, VoiceStatus.listening);
    });
  });

  testWidgets('declining, then "Nói tiếp", asks again and then listens', (
    WidgetTester tester,
  ) async {
    final _Engine engine = _Engine(allowed: false);
    final _Chat chat = _Chat();
    await _open(tester, engine, chat, _Timers());
    expect(find.text('Cho phép micro'), findsOneWidget);
    expect(find.byType(BottomSheet), findsOneWidget);
    await tester.tapAt(const Offset(20, 20));
    await _settle(tester);
    expect(find.text('Cho phép micro'), findsNothing);
    expect(find.text('Đã tạm dừng'), findsOneWidget);
    await tester.tap(find.text('Nói tiếp'), warnIfMissed: false);
    await _settle(tester);
    if (find.text('Cho phép micro').evaluate().isEmpty) {
      await tester.tapAt(
        tester.getCenter(find.text('Nói tiếp')) - const Offset(0, 40),
      );
      await _settle(tester);
    }
    await tester.tap(find.text('Cho phép micro'));
    await _settle(tester);
    expect(engine.listens, 1);
    expect(find.textContaining('Đang nghe'), findsOneWidget);
  });

  testWidgets('back to chat leaves the voice page', (
    WidgetTester tester,
  ) async {
    final _Engine engine = _Engine();
    await _open(tester, engine, _Chat(), _Timers());
    await tester.tapAt(
      tester.getCenter(find.text('Về cuộc trò chuyện')) - const Offset(0, 40),
    );
    await _settle(tester);
    expect(find.text('mở giọng nói'), findsOneWidget);
    expect(find.byType(VoiceView), findsNothing);
  });

  testWidgets('the spoken sentence is kept in sight on a small phone', (
    WidgetTester tester,
  ) async {
    final _Engine engine = _Engine();
    final _Chat chat = _Chat();
    final _Timers timers = _Timers();
    await _open(
      tester,
      engine,
      chat,
      timers,
      size: const Size(320, 568),
      scale: 1.3,
    );
    engine.hear('Tìm căn hộ');
    timers.fire();
    await _settle(tester);
    engine.sentence = Completer<void>();
    final String long = List<String>.filled(14, 'căn hộ').join(' ');
    chat.answer('Một $long. Hai $long. Ba $long.');
    await _settle(tester);
    for (final String start in <String>['Hai', 'Ba']) {
      final Completer<void> done = engine.sentence!;
      engine.sentence = Completer<void>();
      done.complete();
      await _settle(tester);
      final Rect text = tester.getRect(find.textContaining('$start căn hộ'));
      final Rect bottom = tester.getRect(find.text('Dừng'));
      expect(text.top, greaterThanOrEqualTo(0));
      expect(text.top, lessThan(bottom.top - 60));
    }
    expect(tester.takeException(), isNull);
  });

  test('the voice files are formatted and small', () {
    final Iterable<File> files = Directory('lib/features/assistant')
        .listSync(recursive: true)
        .whereType<File>()
        .where((File file) => file.path.contains('voice'));
    expect(files, isNotEmpty);
    for (final File file in files) {
      final String text = file.readAsStringSync();
      expect(text, isNot(contains('dart format off')), reason: file.path);
      expect(
        text.split('\n').length,
        lessThanOrEqualTo(300),
        reason: file.path,
      );
    }
  });
}
