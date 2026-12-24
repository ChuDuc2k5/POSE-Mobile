import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/features/assistant/controllers/chat_controller.dart';
import 'package:pose_mobile/features/assistant/controllers/voice_controller.dart';
import 'package:pose_mobile/features/assistant/models/chat_models.dart';
import 'package:pose_mobile/features/assistant/services/assistant_service.dart';
import 'package:pose_mobile/features/assistant/services/voice_service.dart';
import 'package:pose_mobile/features/property/models/property.dart';

class FakeVoiceEngine implements VoiceEngine {
  FakeVoiceEngine({this.permission = VoicePermission.granted});

  @override
  final VoicePermission permission;
  ValueChanged<VoiceRecognitionResult>? onResult;
  ValueChanged<double>? onLevel;
  ValueChanged<VoiceEngineStatus>? onStatus;
  ValueChanged<VoiceEngineError>? onError;
  final List<String> spoken = <String>[];
  int listenCalls = 0;
  int stopCalls = 0;
  int stopSpeakingCalls = 0;
  Completer<void>? speakCompleter;

  @override
  double get soundLevel => 0;

  @override
  Future<bool> hasPermission() async => permission != VoicePermission.denied;

  @override
  Future<VoicePermission> initialize({
    required ValueChanged<VoiceRecognitionResult> onResult,
    required ValueChanged<double> onSoundLevel,
    ValueChanged<VoiceEngineStatus>? onStatus,
    ValueChanged<VoiceEngineError>? onError,
  }) async {
    this.onResult = onResult;
    onLevel = onSoundLevel;
    this.onStatus = onStatus;
    this.onError = onError;
    return permission;
  }

  @override
  Future<void> listen() async => listenCalls++;

  @override
  Future<void> stop() async => stopCalls++;

  @override
  Future<void> speak(String text) async {
    spoken.add(text);
    final Completer<void>? completer = speakCompleter;
    if (completer != null) await completer.future;
  }

  @override
  Future<void> stopSpeaking() async => stopSpeakingCalls++;

  void result(String text, {bool isFinal = true}) {
    onResult?.call(VoiceRecognitionResult(text: text, isFinal: isFinal));
  }

  void level(double value) => onLevel?.call(value);

  void status(VoiceEngineStatus value) => onStatus?.call(value);

  void error(VoiceEngineError value) => onError?.call(value);
}

class FakeChatController extends ChatController {
  FakeChatController()
    : super(AssistantService(ApiClient(Dio(), const AppConfig())));

  List<ChatMessage> items = <ChatMessage>[];
  final List<String> sent = <String>[];
  int retryCalls = 0;
  bool wakingValue = false;
  String? errorValue;
  Completer<void>? sendCompleter;

  @override
  List<ChatMessage> get messages => items;

  @override
  bool get waking => wakingValue;

  @override
  String? get error => errorValue;

  @override
  Future<void> send(String text) async {
    sent.add(text);
    final Completer<void>? completer = sendCompleter;
    if (completer != null) await completer.future;
  }

  @override
  Future<void> retry() async {
    retryCalls++;
    errorValue = null;
  }

  void answer(
    String id,
    String text, {
    ChatStatus status = ChatStatus.done,
    List<ChatSource> sources = const <ChatSource>[],
    List<ChatSource> related = const <ChatSource>[],
    List<ChatAction> actions = const <ChatAction>[],
  }) {
    items = <ChatMessage>[
      ...items,
      ChatMessage(
        id: id,
        role: ChatRole.assistant,
        text: text,
        status: status,
        sources: sources,
        related: related,
        actions: actions,
        createdAt: DateTime.utc(2024),
      ),
    ];
    notifyListeners();
  }

  void fail(String message) {
    errorValue = message;
    notifyListeners();
  }
}

class ManualTimer implements Timer {
  ManualTimer(this.duration, this.callback);

  final Duration duration;
  final void Function() callback;
  bool active = true;
  int ticks = 0;

  void fire() {
    if (!active) return;
    active = false;
    ticks++;
    callback();
  }

  @override
  void cancel() => active = false;

  @override
  bool get isActive => active;

  @override
  int get tick => ticks;
}

class VoiceHarness {
  VoiceHarness({
    VoicePermission permission = VoicePermission.granted,
    Duration silenceDuration = const Duration(milliseconds: 1500),
    Duration emptySilenceDuration = const Duration(seconds: 8),
  }) {
    engine = FakeVoiceEngine(permission: permission);
    chat = FakeChatController();
    controller = VoiceController(
      chat,
      engine: engine,
      timerFactory: (Duration duration, void Function() callback) {
        final ManualTimer timer = ManualTimer(duration, callback);
        timers.add(timer);
        return timer;
      },
      silenceDuration: silenceDuration,
      emptySilenceDuration: emptySilenceDuration,
    );
  }

  late final FakeVoiceEngine engine;
  late final VoiceController controller;
  late final FakeChatController chat;
  final List<ManualTimer> timers = <ManualTimer>[];

  ManualTimer get timer => timers.last;

  Future<void> prepare() => controller.prepare();

  void dispose() {
    controller.dispose();
    chat.dispose();
  }
}

Property testProperty(String id) {
  return Property(
    id: id,
    code: id,
    name: 'Test property',
    location: 'Hanoi',
    description: '',
    propertyType: PropertyType.apartment,
    area: 50,
    bedrooms: 2,
    price: 100,
    currency: 'VND',
    availability: Availability.available,
    transactionType: TransactionType.sale,
    pricePeriod: 'Total',
    projectId: null,
    projectName: null,
    subdivisionName: null,
    amenities: '',
    coverId: null,
    updatedAt: null,
    bathrooms: 1,
    direction: null,
  );
}

Future<void> settle() => Future<void>.delayed(Duration.zero);
