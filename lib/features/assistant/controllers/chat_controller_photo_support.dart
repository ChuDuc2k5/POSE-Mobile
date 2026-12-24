part of 'chat_controller.dart';

extension ChatControllerPhotoSupport on ChatController {
  Future<void> _applyPhotoAnswer(
    Map<String, dynamic> answer,
    String id,
    String photosOf,
    int generation,
  ) async {
    if (!_isCurrent(generation)) return;
    final Map<String, dynamic>? session = _map(answer['session']);
    final bool hadSession = _sessionId != null;
    _setSession(answer['session_id'] ?? session?['id']);
    _announceNewSession(hadSession);
    _setCriteriaFromEvent(answer, 'criteria');
    await _revealAnswer(
      id,
      generation,
      text: _string(answer['reply'] ?? answer['message']),
      sources: _sources(answer['sources']),
      related: _sources(answer['related']),
      clarify: _map(answer['clarify']),
      actions: _actions(answer['pending_actions'] ?? answer['actions']),
      booking: null,
      photoAnswer: PhotoAnswer.fromJson(answer),
      photosOf: photosOf,
    );
  }

  void _failPhoto(String id, ApiException exception) {
    _updateAssistant(id, status: ChatStatus.failed);
    _error = exception.message;
    _offline = _isOfflineFailure(exception);
    _finishPhotoRequest();
    _notify();
  }

  void _finishPhotoRequest({bool clearRetries = false}) {
    _busy = false;
    _readingPhotos = 0;
    _cancelToken = null;
    _clearWakeHint();
    if (clearRetries) {
      _lastPhotoRequest = null;
      _lastConfirmRequest = null;
    }
  }

  int? _photoNumber(String message) {
    final Match? match = RegExp(r'\b(\d+)\b').firstMatch(message);
    return match == null ? null : int.tryParse(match.group(1)!);
  }
}
