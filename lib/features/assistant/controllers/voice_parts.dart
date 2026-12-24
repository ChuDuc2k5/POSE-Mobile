import 'package:flutter/foundation.dart';

import '../services/voice_service.dart';
import 'chat_controller.dart';
import 'voice_lifecycle.dart';
import 'voice_question.dart';
import 'voice_recognizer.dart';
import 'voice_speaker.dart';

class VoiceParts {
  VoiceParts._(this.question, this.recognizer, this.speaker, this.lifecycle);

  final VoiceQuestion question;
  final VoiceRecognizer recognizer;
  final VoiceSpeaker speaker;
  final VoiceLifecycle lifecycle;

  factory VoiceParts.create({
    required ChatController chat,
    required VoiceEngine engine,
    required VoiceQuestionTimerFactory timerFactory,
    required Duration silenceDuration,
    required Duration emptySilenceDuration,
    required Duration answerWaitDuration,
    required bool Function() isDisposed,
    required bool Function() isListening,
    required String Function() currentText,
    required bool Function() hasAnswer,
    required void Function(String) onText,
    required void Function(double) onLevel,
    required VoidCallback onListenFailure,
    required void Function(String) onQuestionFailure,
    required VoidCallback onSilence,
    required VoidCallback onQuestion,
    required VoidCallback onPrepareFinished,
    required VoidCallback onUnavailable,
    required VoidCallback onDenied,
    required void Function(String?) onNetworkError,
    required VoidCallback onPaused,
    required ValueChanged<int> onSentence,
    required VoidCallback onSpeechFailure,
    required VoidCallback onSpeechFinished,
    required bool Function() canPrepare,
    required bool Function() canPause,
    required bool Function() isFailed,
    required bool Function() microphoneFailure,
    required VoidCallback setPreparing,
    required VoidCallback setThinking,
    required VoidCallback setPaused,
    required VoidCallback setDenied,
    required VoidCallback setUnavailable,
    required VoidCallback clearError,
    required VoidCallback setInitialized,
    required VoidCallback setPermissionGranted,
    required bool Function() isInitialized,
    required bool Function() permissionGranted,
    required Future<void> Function() beginListening,
    required VoidCallback pauseState,
    required Future<void> Function() stopAudio,
    required Future<void> Function() retryChat,
    required VoidCallback retryQuestion,
    required VoidCallback onInitializeFailure,
  }) {
    final VoiceQuestion question = VoiceQuestion(
      chat: chat,
      timerFactory: timerFactory,
      answerWaitDuration: answerWaitDuration,
      isDisposed: isDisposed,
      stopAudio: stopAudio,
      hasAnswer: hasAnswer,
      onFailure: onQuestionFailure,
    );
    final VoiceSpeaker speaker = VoiceSpeaker(
      engine: engine,
      isDisposed: isDisposed,
      onSentence: onSentence,
      onFailure: onSpeechFailure,
      onFinished: onSpeechFinished,
    );
    final VoiceRecognizer recognizer = VoiceRecognizer(
      engine: engine,
      timerFactory: timerFactory,
      silenceDuration: silenceDuration,
      emptySilenceDuration: emptySilenceDuration,
      isDisposed: isDisposed,
      isListening: isListening,
      currentText: currentText,
      onText: onText,
      onLevel: onLevel,
      onListenFailure: onListenFailure,
      onSilence: onSilence,
      onQuestion: onQuestion,
      onPrepareFinished: onPrepareFinished,
      onUnavailable: onUnavailable,
      onDenied: onDenied,
      onNetworkError: onNetworkError,
      onPaused: onPaused,
    );
    final VoiceLifecycle lifecycle = VoiceLifecycle(
      engine: engine,
      recognizer: recognizer,
      isDisposed: isDisposed,
      canPrepare: canPrepare,
      canPause: canPause,
      isFailed: isFailed,
      microphoneFailure: microphoneFailure,
      setPreparing: setPreparing,
      setThinking: setThinking,
      setPaused: setPaused,
      setDenied: setDenied,
      setUnavailable: setUnavailable,
      clearError: clearError,
      setInitialized: setInitialized,
      setPermissionGranted: setPermissionGranted,
      isInitialized: isInitialized,
      permissionGranted: permissionGranted,
      beginListening: beginListening,
      pauseState: pauseState,
      stopAudio: stopAudio,
      stopSpeaking: engine.stopSpeaking,
      cancelSpeaker: speaker.cancel,
      retryChat: retryChat,
      retryQuestion: retryQuestion,
      onInitializeFailure: onInitializeFailure,
    );
    return VoiceParts._(question, recognizer, speaker, lifecycle);
  }
}
