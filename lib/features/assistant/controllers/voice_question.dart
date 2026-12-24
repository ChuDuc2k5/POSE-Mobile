import 'dart:async';

import 'chat_controller.dart';

typedef VoiceQuestionTimerFactory = Timer Function(
  Duration duration,
  void Function() callback,
);

class VoiceQuestion {
  VoiceQuestion({
    required this.chat,
    required this.timerFactory,
    required this.answerWaitDuration,
    required this.isDisposed,
    required this.stopAudio,
    required this.hasAnswer,
    required this.onFailure,
  });

  final ChatController chat;
  final VoiceQuestionTimerFactory timerFactory;
  final Duration answerWaitDuration;
  final bool Function() isDisposed;
  final Future<void> Function() stopAudio;
  final bool Function() hasAnswer;
  final void Function(String message) onFailure;

  Timer? _answerTimer;
  String? _pendingQuestion;
  bool _active = false;
  bool _sending = false;
  bool _waitingForAnswer = false;

  bool get isActive => _active;
  bool get isSending => _sending;
  bool get hasPendingQuestion => _pendingQuestion != null;

  void queue(String question) {
    _pendingQuestion = question;
    _active = true;
    _waitingForAnswer = false;
    _answerTimer?.cancel();
    _answerTimer = null;
    unawaited(dispatch());
  }

  Future<void> dispatch() async {
    await stopAudio();
    if (isDisposed() || _pendingQuestion == null || _sending) return;
    if (chat.busy) {
      _waitingForAnswer = true;
      _armAnswerTimer();
      return;
    }

    final String question = _pendingQuestion!;
    _pendingQuestion = null;
    _sending = true;
    _answerTimer?.cancel();
    _answerTimer = null;
    try {
      await chat.send(question);
      if (isDisposed() || !_active) return;
      if (!hasAnswer()) {
        _waitingForAnswer = true;
        _armAnswerTimer();
      }
    } catch (_) {
      onFailure(chat.error ?? 'Không thể nhận câu trả lời.');
    } finally {
      _sending = false;
    }
  }

  void answerReceived() {
    _waitingForAnswer = false;
    _answerTimer?.cancel();
    _answerTimer = null;
    _active = false;
  }

  void retryWaiting() {
    _active = true;
    _waitingForAnswer = true;
    _armAnswerTimer();
  }

  void cancel() {
    _active = false;
    _pendingQuestion = null;
    _waitingForAnswer = false;
    _answerTimer?.cancel();
    _answerTimer = null;
  }

  void _armAnswerTimer() {
    _answerTimer?.cancel();
    _answerTimer = timerFactory(answerWaitDuration, () {
      if (isDisposed() || !_active || !_waitingForAnswer || _sending) return;
      _active = false;
      _waitingForAnswer = false;
      onFailure('Chưa nhận được câu trả lời.');
    });
  }
}
