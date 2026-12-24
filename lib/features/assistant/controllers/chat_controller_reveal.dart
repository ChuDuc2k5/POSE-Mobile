part of 'chat_controller.dart';

extension ChatControllerReveal on ChatController {
  Future<void> _revealAnswer(
    String id,
    int generation, {
    required String text,
    required List<ChatSource> sources,
    required List<ChatSource> related,
    required Map<String, dynamic>? clarify,
    required List<ChatAction> actions,
    required Property? booking,
    PhotoAnswer? photoAnswer,
    String? photosOf,
  }) async {
    if (instantResponses || text.length < 2) {
      _updateAssistant(
        id,
        text: text,
        status: ChatStatus.done,
        sources: sources,
        related: related,
        choices: _choices(clarify),
        actions: actions,
        booking: booking,
        photoAnswer: photoAnswer,
        photosOf: photosOf,
      );
      return;
    }
    _updateAssistant(id, status: ChatStatus.streaming);
    final int step = max(1, (text.length / 8).ceil());
    for (int end = step; end < text.length; end += step) {
      if (!_isCurrent(generation)) return;
      _updateAssistant(
        id,
        text: text.substring(0, end),
        status: ChatStatus.streaming,
        sources: sources,
        related: related,
        photoAnswer: photoAnswer,
        photosOf: photosOf,
      );
      await _delay(const Duration(milliseconds: 75));
    }
    if (!_isCurrent(generation)) return;
    _applyFinalMessage(
      id,
      text: text,
      sources: sources,
      related: related,
      clarify: clarify,
      actions: actions,
      booking: booking,
      photoAnswer: photoAnswer,
      photosOf: photosOf,
    );
  }

  Future<void> _delay(Duration duration) {
    final Completer<void> completer = Completer<void>();
    _revealCompleter = completer;
    _revealTimer?.cancel();
    _revealTimer = timerFactory(duration, () {
      if (!completer.isCompleted) completer.complete();
      if (identical(_revealCompleter, completer)) _revealCompleter = null;
    });
    return completer.future;
  }
}
