part of 'chat_controller.dart';

extension ChatControllerRequests on ChatController {
  Future<void> _send(
    String value, {
    required bool addUser,
    required bool automaticRetry,
    bool conflictRetry = true,
  }) async {
    final int generation = ++_generation;
    if (addUser) {
      _messages = <ChatMessage>[
        ..._messages,
        ChatMessage(
          id: _localId(),
          role: ChatRole.user,
          text: value,
          status: ChatStatus.done,
          createdAt: clock().toUtc(),
        ),
      ];
    }
    final ChatMessage pending = ChatMessage(
      id: _localId(),
      role: ChatRole.assistant,
      text: '',
      status: ChatStatus.sending,
      createdAt: clock().toUtc(),
    );
    _messages = <ChatMessage>[..._messages, pending];
    _busy = true;
    _error = null;
    _offline = false;
    _waking = false;
    _lastFailedText = null;
    _lastPhotoRequest = null;
    _lastConfirmRequest = null;
    _cancelToken = CancelToken();
    _startWakeTimer(generation, const Duration(seconds: 6));
    _notify();
    try {
      final ApiStream response = await service.chat(
        _body(value),
        cancelToken: _cancelToken!,
      );
      if (!_isCurrent(generation)) return;
      await _consume(response, pending.id, generation);
      if (!_isCurrent(generation)) return;
      _busy = false;
      _cancelToken = null;
      _notify();
    } on ApiException catch (exception) {
      if (!_isCurrent(generation) ||
          exception.kind == ApiFailureKind.cancelled) {
        return;
      }
      if (conflictRetry && exception.code == 'SESSION_CONFLICT') {
        _removeMessage(pending.id);
        _sessionId = null;
        _handoffKey = null;
        _historyRefreshed = false;
        _busy = false;
        _cancelToken = null;
        _wakeTimer?.cancel();
        _wakeTimer = null;
        _waking = false;
        await _send(
          value,
          addUser: false,
          automaticRetry: false,
          conflictRetry: false,
        );
        return;
      }
      if (automaticRetry &&
          (exception.status == 502 || exception.status == 503)) {
        _removeMessage(pending.id);
        _busy = false;
        _cancelToken = null;
        _wakeTimer?.cancel();
        _wakeTimer = null;
        _waking = false;
        await _send(
          value,
          addUser: false,
          automaticRetry: false,
          conflictRetry: false,
        );
        return;
      }
      _failMessage(pending.id, exception.message, _isOfflineFailure(exception));
    } catch (_) {
      if (_isCurrent(generation)) {
        _failMessage(pending.id, 'Chưa thể gửi tin nhắn.', false);
      }
    } finally {
      if (_isCurrent(generation)) {
        _wakeTimer?.cancel();
        _wakeTimer = null;
        _waking = false;
      }
    }
  }

  bool _isOfflineFailure(ApiException exception) =>
      exception.kind == ApiFailureKind.network || exception.timedOut;

  Map<String, dynamic> _body(String value) {
    final List<Map<String, dynamic>> history = <Map<String, dynamic>>[];
    bool skippedCurrentUser = false;
    for (final ChatMessage message in _messages.reversed) {
      if (!skippedCurrentUser &&
          message.role == ChatRole.user &&
          message.text == value) {
        skippedCurrentUser = true;
        continue;
      }
      if (message.status != ChatStatus.done ||
          (message.text.isEmpty && message.photoCount == 0)) {
        continue;
      }
      final String content = _historyContent(message);
      final Map<String, dynamic> item = <String, dynamic>{
        'role': message.role.name,
        'content': content,
      };
      if (message.role == ChatRole.assistant) {
        final List<ChatSource> cards = message.sources.isNotEmpty
            ? message.sources
            : message.related;
        if (cards.isNotEmpty) {
          item['sources'] = cards
              .map(
                (ChatSource source) => <String, dynamic>{
                  'id': source.property.id,
                  'price': source.property.price,
                  'code': source.property.code,
                },
              )
              .toList(growable: false);
        }
      }
      history.add(item);
    }
    final List<Map<String, dynamic>> turns = history.reversed.toList();
    final int start = turns.length > 10 ? turns.length - 10 : 0;
    return <String, dynamic>{
      if (_sessionId != null) 'session_id': _sessionId,
      'message': value.substring(0, min(2000, value.length)),
      'history': turns.sublist(start).toList(growable: false),
      if (_criteria != null) 'criteria': _criteria,
      'store_transcript': true,
      'property_id': _property?.id,
    };
  }

  String _historyContent(ChatMessage message) {
    final String content = message.rawText ?? message.text;
    final String value = content.isEmpty && message.photoCount > 0
        ? 'Đọc ảnh bất động sản'
        : content;
    return value.substring(0, min(8000, value.length));
  }

  void _startWakeTimer(int generation, Duration delay) {
    _wakeTimer?.cancel();
    _waking = false;
    _wakeTimer = timerFactory(delay, () {
      if (_isCurrent(generation) && _busy) {
        _readingPhotos = 0;
        _waking = true;
        _notify();
      }
    });
  }

  Future<void> _consume(ApiStream response, String id, int generation) async {
    if (response.json != null) {
      await _applyJsonAnswer(response.json!, id, generation);
      return;
    }
    String text = '';
    List<ChatSource> sources = const <ChatSource>[];
    List<ChatSource> related = const <ChatSource>[];
    Map<String, dynamic>? clarify;
    final List<ChatAction> actions = <ChatAction>[];
    Property? booking;
    bool done = false;
    await for (final ServerEvent event in response.events!) {
      if (!_isCurrent(generation)) return;
      _clearWakeHint();
      if (event.type == 'meta') {
        final bool hadSession = _sessionId != null;
        _setSession(event.data['session_id']);
        _announceNewSession(hadSession);
        sources = _sources(event.data['sources']);
        related = _sources(event.data['related']);
        _setCriteriaFromEvent(event.data, 'criteria');
        clarify = _map(event.data['clarify']);
      } else if (event.type == 'delta') {
        text += _string(event.data['text']);
        _updateAssistant(
          id,
          text: text,
          status: ChatStatus.streaming,
          sources: sources,
          related: related,
        );
      } else if (event.type == 'action') {
        final ChatAction? action = _normalizeAction(event.data['action']);
        if (action != null) actions.add(action);
        booking ??= _booking(event.data['action']);
      } else if (event.type == 'done') {
        done = true;
        final String message = _string(event.data['message']);
        if (message.isNotEmpty) text = message;
        _setCriteriaFromEvent(event.data, 'criteria');
        clarify = _map(event.data['clarify']) ?? clarify;
      }
    }
    if (!done) {
      _failMessage(
        id,
        'Máy chủ chưa hoàn tất câu trả lời. Vui lòng thử lại.',
        false,
      );
      return;
    }
    _applyFinalMessage(
      id,
      text: text,
      sources: sources,
      related: related,
      clarify: clarify,
      actions: _uniqueActions(actions),
      booking: booking,
    );
  }
}
