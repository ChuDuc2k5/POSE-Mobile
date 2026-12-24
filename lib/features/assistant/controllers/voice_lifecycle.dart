import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/voice_service.dart';
import 'voice_recognizer.dart';

class VoiceLifecycle {
  VoiceLifecycle({
    required this.engine,
    required this.recognizer,
    required this.isDisposed,
    required this.canPrepare,
    required this.canPause,
    required this.isFailed,
    required this.microphoneFailure,
    required this.setPreparing,
    required this.setThinking,
    required this.setPaused,
    required this.setDenied,
    required this.setUnavailable,
    required this.clearError,
    required this.setInitialized,
    required this.setPermissionGranted,
    required this.isInitialized,
    required this.permissionGranted,
    required this.beginListening,
    required this.pauseState,
    required this.stopAudio,
    required this.stopSpeaking,
    required this.cancelSpeaker,
    required this.retryChat,
    required this.retryQuestion,
    required this.onInitializeFailure,
  });

  final VoiceEngine engine;
  final VoiceRecognizer recognizer;
  final bool Function() isDisposed;
  final bool Function() canPrepare;
  final bool Function() canPause;
  final bool Function() isFailed;
  final bool Function() microphoneFailure;
  final VoidCallback setPreparing;
  final VoidCallback setThinking;
  final VoidCallback setPaused;
  final VoidCallback setDenied;
  final VoidCallback setUnavailable;
  final VoidCallback clearError;
  final VoidCallback setInitialized;
  final VoidCallback setPermissionGranted;
  final bool Function() isInitialized;
  final bool Function() permissionGranted;
  final Future<void> Function() beginListening;
  final VoidCallback pauseState;
  final Future<void> Function() stopAudio;
  final Future<void> Function() stopSpeaking;
  final VoidCallback cancelSpeaker;
  final Future<void> Function() retryChat;
  final VoidCallback retryQuestion;
  final VoidCallback onInitializeFailure;

  Future<void> prepare() async {
    if (!isDisposed() && canPrepare()) await _initialize();
  }

  Future<void> retryPermission() async {
    if (isDisposed()) return;
    if (await engine.hasPermission()) {
      await _initialize();
    } else {
      setDenied();
    }
  }

  Future<void> continueListening() async {
    if (isDisposed()) return;
    if (!isInitialized()) {
      await _initialize();
    } else if (permissionGranted()) {
      await beginListening();
    }
  }

  Future<void> pause() async {
    if (isDisposed() || !canPause()) return;
    pauseState();
    await stopAudio();
  }

  Future<void> retry() async {
    if (isDisposed() || !isFailed()) return;
    final bool microphone = microphoneFailure();
    clearError();
    if (microphone) {
      setPaused();
      if (isInitialized()) {
        await beginListening();
      } else {
        await _initialize();
      }
      return;
    }
    setThinking();
    await retryChat();
    if (!isDisposed()) retryQuestion();
  }

  Future<void> pauseForLifecycle() async {
    if (!isDisposed() && canPause()) await pause();
  }

  Future<void> _initialize() async {
    setPreparing();
    try {
      final VoicePermission permission = await recognizer.initialize();
      if (isDisposed()) return;
      if (permission == VoicePermission.denied) {
        setDenied();
      } else if (permission == VoicePermission.unavailable) {
        setUnavailable();
      } else {
        setInitialized();
        setPermissionGranted();
        await beginListening();
      }
    } catch (_) {
      onInitializeFailure();
    }
  }
}
