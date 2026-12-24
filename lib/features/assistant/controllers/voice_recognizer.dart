import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/voice_service.dart';

typedef VoiceRecognizerTimerFactory = Timer Function(
  Duration duration,
  void Function() callback,
);

class VoiceRecognizer {
  VoiceRecognizer({
    required this.engine,
    required this.timerFactory,
    required this.silenceDuration,
    required this.emptySilenceDuration,
    required this.isDisposed,
    required this.isListening,
    required this.currentText,
    required this.onText,
    required this.onLevel,
    required this.onListenFailure,
    required this.onSilence,
    required this.onQuestion,
    required this.onPrepareFinished,
    required this.onUnavailable,
    required this.onDenied,
    required this.onNetworkError,
    required this.onPaused,
  });

  final VoiceEngine engine;
  final VoiceRecognizerTimerFactory timerFactory;
  final Duration silenceDuration;
  final Duration emptySilenceDuration;
  final bool Function() isDisposed;
  final bool Function() isListening;
  final String Function() currentText;
  final void Function(String text) onText;
  final void Function(double level) onLevel;
  final VoidCallback onListenFailure;
  final VoidCallback onSilence;
  final VoidCallback onQuestion;
  final VoidCallback onPrepareFinished;
  final VoidCallback onUnavailable;
  final VoidCallback onDenied;
  final void Function(String? message) onNetworkError;
  final VoidCallback onPaused;

  Timer? _silenceTimer;

  Future<VoicePermission> initialize() {
    return engine.initialize(
      onResult: _recognitionChanged,
      onSoundLevel: onLevel,
      onStatus: _statusChanged,
      onError: _errorChanged,
    );
  }

  Future<void> start() async {
    arm(empty: true);
    try {
      await engine.listen();
    } catch (_) {
      onListenFailure();
    }
  }

  void arm({required bool empty}) {
    _silenceTimer?.cancel();
    _silenceTimer = timerFactory(
      empty ? emptySilenceDuration : silenceDuration,
      () {
        if (isDisposed() || !isListening()) return;
        if (currentText().trim().isEmpty) {
          onSilence();
        } else {
          onQuestion();
        }
      },
    );
  }

  void cancel() {
    _silenceTimer?.cancel();
    _silenceTimer = null;
  }

  void _recognitionChanged(VoiceRecognitionResult result) {
    if (isDisposed() || !isListening()) return;
    final String text = result.text.trim();
    if (text.isNotEmpty) {
      onText(text);
      arm(empty: false);
    }
  }

  void _statusChanged(VoiceEngineStatus value) {
    if (!isListening()) {
      if (value == VoiceEngineStatus.done ||
          value == VoiceEngineStatus.notListening) {
        onPrepareFinished();
      }
      return;
    }
    if (value == VoiceEngineStatus.unavailable) {
      onUnavailable();
    } else if (value == VoiceEngineStatus.done ||
        value == VoiceEngineStatus.notListening) {
      if (currentText().trim().isEmpty) {
        onSilence();
      } else {
        arm(empty: false);
      }
    } else if (value == VoiceEngineStatus.interrupted) {
      onPaused();
    }
  }

  void _errorChanged(VoiceEngineError error) {
    if (isDisposed() || !isListening()) return;
    switch (error.kind) {
      case VoiceEngineErrorKind.silence:
        if (currentText().trim().isEmpty) {
          onSilence();
        } else {
          arm(empty: false);
        }
      case VoiceEngineErrorKind.denied:
        onDenied();
      case VoiceEngineErrorKind.unavailable:
        onUnavailable();
      case VoiceEngineErrorKind.network:
        onNetworkError(error.message);
      case VoiceEngineErrorKind.paused:
        onPaused();
    }
  }
}
