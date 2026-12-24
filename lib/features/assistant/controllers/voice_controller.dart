import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/chat_models.dart';
import '../models/voice_text.dart';
import '../services/voice_service.dart';
import 'chat_controller.dart';
import 'voice_chat.dart';
import 'voice_audio.dart';
import 'voice_lifecycle.dart';
import 'voice_parts.dart';
import 'voice_presentation.dart';
import 'voice_question.dart';
import 'voice_recognizer.dart';
import 'voice_speaker.dart';

enum VoiceStatus {
  preparing,
  listening,
  thinking,
  speaking,
  paused,
  denied,
  unavailable,
  failed,
}

typedef TimerFactory = Timer Function(
  Duration duration,
  void Function() callback,
);

class VoiceController extends ChangeNotifier {
  VoiceController(
    this.chat, {
    VoiceEngine? engine,
    TimerFactory? timerFactory,
    this.silenceDuration = const Duration(milliseconds: 1500),
    this.emptySilenceDuration = const Duration(seconds: 8),
    this.answerWaitDuration = const Duration(seconds: 20),
  }) : engine = engine ?? PluginVoiceEngine(),
       _timerFactory = timerFactory ?? Timer.new {
    final VoiceParts parts = VoiceParts.create(
      chat: chat,
      engine: this.engine,
      timerFactory: _timerFactory,
      silenceDuration: silenceDuration,
      emptySilenceDuration: emptySilenceDuration,
      answerWaitDuration: answerWaitDuration,
      isDisposed: () => _disposed,
      isListening: () => isListening,
      currentText: () => _userText,
      hasAnswer: () => newestVoiceAnswer(chat, _answerBeforeQuestion) != null,
      onText: (String text) {
        _userText = text;
        notifyListeners();
      },
      onLevel: (double level) {
        if (!_disposed && isListening) {
          soundLevel.value = level.clamp(0, 1).toDouble();
        }
      },
      onListenFailure: () =>
          _fail('Không thể bắt đầu ghi âm.', microphone: true),
      onQuestionFailure: _fail,
      onSilence: () => unawaited(pause()),
      onQuestion: _queueQuestion,
      onPrepareFinished: () => _setStatus(VoiceStatus.paused),
      onUnavailable: () => _setStatus(VoiceStatus.unavailable),
      onDenied: () => _setStatus(VoiceStatus.denied),
      onNetworkError: (String? message) =>
          _fail(message ?? voiceNetworkError, microphone: true),
      onPaused: () {
        _pauseState();
        unawaited(stopVoiceAudio(this.engine));
      },
      onSentence: (int index) {
        _spokenIndex = index;
        notifyListeners();
      },
      onSpeechFailure: () {
        _errorMessage = 'Thiết bị chưa có giọng đọc tiếng Việt.';
        _pauseState();
      },
      onSpeechFinished: () {
        if (!_disposed && _status == VoiceStatus.speaking) {
          unawaited(_beginListening());
        }
      },
      canPrepare: () =>
          !_initialized ||
          <VoiceStatus>{
            VoiceStatus.denied,
            VoiceStatus.unavailable,
            VoiceStatus.failed,
          }.contains(_status),
      canPause: () =>
          _status != VoiceStatus.preparing && _status != VoiceStatus.paused,
      isFailed: () => _status == VoiceStatus.failed,
      microphoneFailure: () => _microphoneFailure,
      setPreparing: () => _setStatus(VoiceStatus.preparing),
      setThinking: () => _setStatus(VoiceStatus.thinking),
      setPaused: () => _setStatus(VoiceStatus.paused),
      setDenied: () => _setStatus(VoiceStatus.denied),
      setUnavailable: () => _setStatus(VoiceStatus.unavailable),
      clearError: () => _errorMessage = null,
      setInitialized: () => _initialized = true,
      setPermissionGranted: () => _permissionGranted = true,
      isInitialized: () => _initialized,
      permissionGranted: () => _permissionGranted,
      beginListening: _beginListening,
      pauseState: _pauseState,
      stopAudio: () => stopVoiceAudio(this.engine),
      retryChat: () async {
        try {
          await chat.retry();
        } catch (_) {}
      },
      retryQuestion: () => _question.retryWaiting(),
      onInitializeFailure: () =>
          _fail('Không thể khởi động chế độ giọng nói.', microphone: true),
    );
    _question = parts.question;
    _recognizer = parts.recognizer;
    _speaker = parts.speaker;
    _lifecycle = parts.lifecycle;
    _chatHandler = VoiceChat(
      chat: chat,
      question: _question,
      isDisposed: () => _disposed,
      status: () => _status,
      answerBeforeQuestion: () => _answerBeforeQuestion,
      errorBeforeQuestion: () => _chatErrorBeforeQuestion,
      onFailure: _fail,
      onNotify: notifyListeners,
      onAnswer: (ChatMessage answer) {
        _answerId = answer.id;
        _answerText = cleanVoiceText(answer.text);
        notifyListeners();
      },
      answerSpoken: () => _answerSpoken,
      markAnswerSpoken: () => _answerSpoken = true,
      onSpeak: _speak,
    );
    _presentation = VoicePresentation(
      status: () => _status,
      userText: () => _userText,
      answerText: () => _answerText,
      errorMessage: () => _errorMessage,
      spokenIndex: () => _spokenIndex,
      currentAnswer: () => currentVoiceAnswer(chat, _answerId),
      wakingText: () => chat.waking ? 'Đang đánh thức trợ lý…' : '',
    );
    chat.addListener(_chatHandler.changed);
  }
  final ChatController chat;
  final VoiceEngine engine;
  final TimerFactory _timerFactory;
  final Duration silenceDuration;
  final Duration emptySilenceDuration;
  final Duration answerWaitDuration;
  final ValueNotifier<double> soundLevel = ValueNotifier<double>(0);
  late final VoiceQuestion _question;
  late final VoiceRecognizer _recognizer;
  late final VoiceSpeaker _speaker;
  late final VoiceLifecycle _lifecycle;
  late final VoiceChat _chatHandler;
  late final VoicePresentation _presentation;
  VoiceStatus _status = VoiceStatus.preparing;
  String _userText = '';
  String _answerText = '';
  String? _errorMessage;
  String? _answerId;
  String? _answerBeforeQuestion;
  String? _chatErrorBeforeQuestion;
  int _spokenIndex = 0;
  bool _answerSpoken = false;
  bool _disposed = false;
  bool _permissionGranted = false;
  bool _initialized = false;
  bool _microphoneFailure = false;
  VoiceStatus get status => _presentation.voiceStatus;
  String get userText => _presentation.voiceUserText;
  String get answerText => _presentation.voiceAnswerText;
  String? get errorMessage => _presentation.voiceErrorMessage;
  int get spokenIndex => _presentation.voiceSpokenIndex;
  bool get isListening => _presentation.isListening;
  bool get isSpeaking => _presentation.isSpeaking;
  bool get isThinking => _presentation.isThinking;
  bool get hasListings => _presentation.hasListings;
  int get listingCount => _presentation.listingCount;
  bool get hasConfirmationAction => _presentation.hasConfirmationAction;
  String get wakingText => chat.waking ? 'Đang đánh thức trợ lý…' : '';
  Future<bool> hasPermission() => engine.hasPermission();
  void pauseBeforePermission() {
    if (!_disposed && _status == VoiceStatus.preparing) {
      _setStatus(VoiceStatus.paused);
    }
  }

  Future<void> prepare() => _lifecycle.prepare();
  Future<void> retryPermission() => _lifecycle.retryPermission();
  Future<void> continueListening() => _lifecycle.continueListening();
  Future<void> pause() => _lifecycle.pause();
  Future<void> retry() => _lifecycle.retry();
  Future<void> pauseForLifecycle() => _lifecycle.pauseForLifecycle();
  Future<void> resumeAfterLifecycle() async {}
  Future<void> orbTapped() async {
    if (_status == VoiceStatus.speaking) {
      _speaker.cancel();
      _setStatus(VoiceStatus.paused);
      await engine.stopSpeaking();
      if (!_disposed) await _beginListening();
    } else if (_status == VoiceStatus.listening) {
      await pause();
    } else if (_status == VoiceStatus.paused) {
      await continueListening();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _recognizer.cancel();
    _question.cancel();
    _speaker.cancel();
    chat.removeListener(_chatHandler.changed);
    unawaited(stopVoiceAudio(engine));
    soundLevel.dispose();
    super.dispose();
  }

  Future<void> _beginListening() async {
    if (_disposed ||
        !_permissionGranted ||
        !<VoiceStatus>{
          VoiceStatus.paused,
          VoiceStatus.speaking,
          VoiceStatus.preparing,
        }.contains(_status)) {
      return;
    }
    _question.cancel();
    _userText = '';
    _answerBeforeQuestion = lastVoiceAssistantId(chat);
    _chatErrorBeforeQuestion = null;
    _errorMessage = null;
    _spokenIndex = 0;
    _answerSpoken = false;
    _recognizer.cancel();
    _setStatus(VoiceStatus.listening);
    await _recognizer.start();
  }

  void _queueQuestion() {
    if (_disposed || _userText.trim().isEmpty) return;
    _answerBeforeQuestion = lastVoiceAssistantId(chat);
    _chatErrorBeforeQuestion = chat.error;
    _answerText = '';
    _answerId = null;
    _recognizer.cancel();
    _setStatus(VoiceStatus.thinking);
    _question.queue(_userText.trim());
  }

  Future<void> _speak(String text) async {
    if (_disposed) return;
    _setStatus(VoiceStatus.speaking);
    await stopVoiceMicrophone(engine);
    await _speaker.speak(text);
  }

  void _pauseState() {
    _recognizer.cancel();
    _question.cancel();
    _speaker.cancel();
    if (_status != VoiceStatus.paused) _setStatus(VoiceStatus.paused);
  }

  void _fail(String message, {bool microphone = false}) {
    if (_disposed) return;
    _recognizer.cancel();
    _question.cancel();
    _microphoneFailure = microphone;
    _errorMessage = message;
    _setStatus(VoiceStatus.failed);
    unawaited(stopVoiceAudio(engine));
  }

  void _setStatus(VoiceStatus value) {
    if (!_disposed && _status != value) {
      _status = value;
      notifyListeners();
    }
  }
}
