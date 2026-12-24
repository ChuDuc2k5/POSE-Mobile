part of 'chat_controller.dart';

extension ChatControllerLifecycle on ChatController {
  Future<void> _stopRequest() async {
    final bool requestRunning = _busy || _cancelToken != null;
    if (!requestRunning && !_preparingPhotos) {
      _photoPreparationGeneration++;
      return;
    }
    _generation++;
    _photoPreparationGeneration++;
    _cancelToken?.cancel();
    _cancelToken = null;
    _wakeTimer?.cancel();
    _wakeTimer = null;
    _revealTimer?.cancel();
    _revealTimer = null;
    if (!(_revealCompleter?.isCompleted ?? true)) {
      _revealCompleter!.complete();
    }
    _revealCompleter = null;
    _busy = false;
    _waking = false;
    _readingPhotos = 0;
    _preparingPhotos = false;
    _lastPhotoRequest = null;
    _lastConfirmRequest = null;
    final ChatMessage? current = requestRunning ? _assistantInProgress() : null;
    if (current != null &&
        (current.status == ChatStatus.sending ||
            current.status == ChatStatus.streaming)) {
      _updateAssistant(current.id, status: ChatStatus.stopped);
    }
    _notify();
  }

  void _resetConversation({Property? about}) {
    _generation++;
    _photoPreparationGeneration++;
    _messages = const <ChatMessage>[];
    _sessionId = null;
    _property = about;
    _criteria = null;
    _error = null;
    _offline = false;
    _waking = false;
    _lastFailedText = null;
    _lastOpenedId = null;
    _handoffKey = null;
    _historyRefreshed = false;
    _opening = false;
    _photos = const <ChatPhoto>[];
    _preparingPhotos = false;
    _photoNotice = null;
    _badPhoto = null;
    _restoredText = null;
    _readingPhotos = 0;
    _lastPhotoRequest = null;
    _lastConfirmRequest = null;
  }

  void _replaceFailedBubble() {
    _messages = _messages
        .where((ChatMessage message) => message.status != ChatStatus.failed)
        .toList(growable: false);
    _error = null;
    _offline = false;
    _lastFailedText = null;
    _lastPhotoRequest = null;
    _lastConfirmRequest = null;
  }

  Future<void> _openSession(String id) async {
    await _stopRequest();
    _resetConversation();
    final int generation = ++_generation;
    _opening = true;
    _lastOpenedId = id;
    _notify();
    try {
      final Map<String, dynamic> result = await service.session(id);
      if (!_isCurrent(generation)) return;
      final Map<String, dynamic>? session = _map(result['session']);
      _sessionId = _string(session?['id']).isEmpty
          ? id
          : _string(session?['id']);
      _messages = _messagesFrom(session?['messages']);
    } on ApiException catch (exception) {
      if (_isCurrent(generation)) {
        _error = exception.status == 404
            ? 'Cuộc trò chuyện không còn tồn tại.'
            : exception.message;
        _offline = _isOfflineFailure(exception);
        if (exception.status == 404) onSessionGone?.call(id);
      }
    } catch (_) {
      if (_isCurrent(generation)) {
        _error = 'Không thể mở cuộc trò chuyện. Vui lòng thử lại.';
        _offline = false;
      }
    } finally {
      if (_isCurrent(generation)) {
        _opening = false;
        _notify();
      }
    }
  }

  Future<void> _actionRequest(String id, bool confirm) async {
    if (_disposed) return;
    ChatMessage? owner;
    for (final ChatMessage message in _messages) {
      if (message.actions.any((ChatAction action) => action.id == id)) {
        owner = message;
        break;
      }
    }
    if (owner == null) return;
    ChatAction? action;
    for (final ChatAction item in owner.actions) {
      if (item.id == id) action = item;
    }
    if (action == null || action.state == ChatActionState.working) return;
    final ChatAction selected = action;
    _updateAction(id, _copyAction(selected, state: ChatActionState.working));
    try {
      final Map<String, dynamic> result = await service.action(
        id,
        confirm: confirm,
      );
      _updateAction(
        id,
        _copyAction(
          selected,
          state: _actionState(result['action'], confirm: confirm),
          message: _stringOrNull(result['message']),
        ),
      );
      if (confirm &&
          selected.tool == 'save_favorite' &&
          _actionState(result['action'], confirm: confirm) ==
              ChatActionState.confirmed) {
        final List<String> ids = _messages
            .expand(
              (ChatMessage message) => <ChatSource>[
                ...message.sources,
                ...message.related,
              ],
            )
            .map((ChatSource source) => source.property.id)
            .where((String value) => value.isNotEmpty)
            .toSet()
            .toList(growable: false);
        onFavoriteSaved?.call(ids);
      }
    } on ApiException catch (exception) {
      _updateAction(
        id,
        _copyAction(
          selected,
          state: exception.status == 410
              ? ChatActionState.expired
              : ChatActionState.failed,
          message: exception.message,
        ),
      );
    } catch (_) {
      _updateAction(
        id,
        _copyAction(
          selected,
          state: ChatActionState.failed,
          message: 'Không thể xử lý yêu cầu. Vui lòng thử lại.',
        ),
      );
    }
  }

  Future<HandoffResult> _handoff() async {
    if (_sessionId == null) {
      return const HandoffResult(
        sent: false,
        needsPhone: false,
        message: 'Hãy trò chuyện với trợ lý trước để chuyên viên nắm nhu cầu của bạn.',
      );
    }
    _handoffKey ??= _uuid();
    final CancelToken cancelToken = CancelToken();
    _handoffCancelToken = cancelToken;
    try {
      final Map<String, dynamic> result = await service.handoff(
        <String, dynamic>{
          'session_id': _sessionId,
          'summary': 'Khách yêu cầu chuyên viên tư vấn qua hội thoại TERAVA',
          'request_key': _handoffKey,
          'preferred_start': null,
          'preferred_end': null,
        },
        cancelToken: cancelToken,
      );
      _handoffKey = null;
      return HandoffResult(
        sent: true,
        needsPhone: false,
        message: _string(result['message']),
      );
    } on ApiException catch (exception) {
      return HandoffResult(
        sent: false,
        needsPhone: exception.code == 'PHONE_VERIFICATION_REQUIRED',
        message: exception.message,
      );
    } catch (_) {
      return const HandoffResult(
        sent: false,
        needsPhone: false,
        message: 'Không thể gửi yêu cầu. Vui lòng thử lại.',
      );
    } finally {
      if (identical(_handoffCancelToken, cancelToken)) {
        _handoffCancelToken = null;
      }
    }
  }

  ChatActionState _actionState(Object? value, {required bool confirm}) {
    final Map<String, dynamic>? map = _map(value);
    final String status = _string(map?['status']).toLowerCase();
    return ChatActionState.values.firstWhere(
      (ChatActionState item) => item.name == status,
      orElse: () =>
          confirm ? ChatActionState.confirmed : ChatActionState.cancelled,
    );
  }
}
