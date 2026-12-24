import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/chat_models.dart';
import '../models/voice_text.dart';
import 'chat_controller.dart';
import 'voice_controller.dart';
import 'voice_question.dart';

ChatMessage? newestVoiceAnswer(ChatController chat, String? beforeId) {
  for (final ChatMessage message in chat.messages.reversed) {
    if (message.role == ChatRole.assistant && message.id != beforeId) {
      return message;
    }
  }
  return null;
}

ChatMessage? currentVoiceAnswer(ChatController chat, String? answerId) {
  for (final ChatMessage message in chat.messages.reversed) {
    if (message.role == ChatRole.assistant && message.id == answerId) {
      return message;
    }
  }
  return null;
}

String? lastVoiceAssistantId(ChatController chat) {
  for (final ChatMessage message in chat.messages.reversed) {
    if (message.role == ChatRole.assistant) return message.id;
  }
  return null;
}

class VoiceChat {
  VoiceChat({
    required this.chat,
    required this.question,
    required this.isDisposed,
    required this.status,
    required this.answerBeforeQuestion,
    required this.errorBeforeQuestion,
    required this.onFailure,
    required this.onAnswer,
    required this.onNotify,
    required this.answerSpoken,
    required this.markAnswerSpoken,
    required this.onSpeak,
  });

  final ChatController chat;
  final VoiceQuestion question;
  final bool Function() isDisposed;
  final VoiceStatus Function() status;
  final String? Function() answerBeforeQuestion;
  final String? Function() errorBeforeQuestion;
  final void Function(String message) onFailure;
  final void Function(ChatMessage answer) onAnswer;
  final VoidCallback onNotify;
  final bool Function() answerSpoken;
  final VoidCallback markAnswerSpoken;
  final void Function(String text) onSpeak;

  void changed() {
    if (isDisposed()) return;
    if (question.hasPendingQuestion && !chat.busy && !question.isSending) {
      unawaited(question.dispatch());
    }
    if (!<VoiceStatus>{
      VoiceStatus.listening,
      VoiceStatus.thinking,
      VoiceStatus.speaking,
      VoiceStatus.paused,
    }.contains(status())) {
      return;
    }
    final String? error = chat.error;
    if (question.isActive &&
        error != null &&
        error.trim().isNotEmpty &&
        error != errorBeforeQuestion()) {
      onFailure(error.trim());
      return;
    }
    final ChatMessage? answer = newestVoiceAnswer(chat, answerBeforeQuestion());
    if (answer == null) {
      onNotify();
      return;
    }
    question.answerReceived();
    onAnswer(answer);
    if (<VoiceStatus>{
          VoiceStatus.listening,
          VoiceStatus.thinking,
        }.contains(status()) &&
        answer.status == ChatStatus.done &&
        !answerSpoken()) {
      markAnswerSpoken();
      onSpeak(cleanVoiceText(answer.text));
    }
  }
}
