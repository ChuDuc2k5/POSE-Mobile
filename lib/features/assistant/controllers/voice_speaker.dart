import 'package:flutter/foundation.dart';

import '../models/voice_text.dart';
import '../services/voice_service.dart';

class VoiceSpeaker {
  VoiceSpeaker({
    required this.engine,
    required this.isDisposed,
    required this.onSentence,
    required this.onFailure,
    required this.onFinished,
  });

  final VoiceEngine engine;
  final bool Function() isDisposed;
  final ValueChanged<int> onSentence;
  final VoidCallback onFailure;
  final VoidCallback onFinished;

  int _generation = 0;

  int get generation => _generation;

  void cancel() => _generation++;

  Future<void> speak(String text) async {
    if (isDisposed()) return;
    final int generation = ++_generation;
    final List<String> sentences = spokenVoiceSentences(text);
    if (sentences.isEmpty) {
      onFinished();
      return;
    }

    for (int index = 0; index < sentences.length; index++) {
      if (!_isCurrent(generation)) return;
      onSentence(index);
      try {
        await engine.speak(sentences[index]);
      } catch (_) {
        if (_isCurrent(generation)) onFailure();
        return;
      }
    }
    if (_isCurrent(generation)) onFinished();
  }

  bool _isCurrent(int generation) {
    return !isDisposed() && generation == _generation;
  }
}
