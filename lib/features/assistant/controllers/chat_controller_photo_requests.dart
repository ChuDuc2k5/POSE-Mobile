part of 'chat_controller.dart';

class _PhotoRetry {
  const _PhotoRetry(this.photos, this.text, this.userId);

  final List<ChatPhoto> photos;
  final String text;
  final String userId;
}

class _ConfirmRetry {
  const _ConfirmRetry({
    required this.body,
    required this.choiceText,
    required this.photosOf,
  });

  final Map<String, dynamic> body;
  final String choiceText;
  final String photosOf;
}

typedef _PhotoResender = Future<void> Function({
  required bool automaticRetry,
  required bool conflictRetry,
});

extension ChatControllerPhotoRequests on ChatController {
  Future<void> sendPhotos(String text) async {
    if (_disposed ||
        _busy ||
        _preparingPhotos ||
        _photos.isEmpty ||
        _badPhoto != null) {
      return;
    }
    final String value = text.trim();
    if (value.length > 1000) {
      _photoNotice = 'Tin nhắn kèm ảnh tối đa 1.000 ký tự.';
      _notify();
      return;
    }
    final List<ChatPhoto> selected = _numberPhotos(_photos);
    final String userId = _localId();
    _messages = <ChatMessage>[
      ..._messages,
      ChatMessage(
        id: userId,
        role: ChatRole.user,
        text: value,
        rawText: value.isEmpty ? null : value,
        photos: selected,
        status: ChatStatus.done,
        createdAt: clock().toUtc(),
      ),
    ];
    _photos = const <ChatPhoto>[];
    _photoNotice = null;
    _badPhoto = null;
    _restoredText = null;
    _lastPhotoRequest = _PhotoRetry(selected, value, userId);
    await _sendPhotoRequest(selected, value, userId: userId);
  }

  Future<void> choosePhotoMode(String messageId, {required bool same}) async {
    final ChatMessage? answer = _findMessage(messageId);
    final PhotoAnswer? photoAnswer = answer?.photoAnswer;
    final ChatMessage? original = _findMessage(answer?.photosOf);
    if (answer == null || photoAnswer == null || original == null || _busy) {
      return;
    }
    final _ConfirmRetry request = _ConfirmRetry(
      body: <String, dynamic>{
        'session_id': _sessionId ??= _uuid(),
        'listings': photoAnswer.listings
            .map((PhotoListing item) => item.toJson())
            .toList(growable: false),
        'mode': same ? 'same' : 'separate',
        if (original.text.isNotEmpty) 'message': original.text,
        'store_transcript': true,
      },
      choiceText: same ? 'Cùng một căn' : 'Các căn khác nhau',
      photosOf: original.id,
    );
    _addConfirmUser(request.choiceText);
    await _sendConfirmRequest(request);
  }

  Future<void> confirmListings(
    String messageId,
    List<PhotoListing> edited,
  ) async {
    final ChatMessage? answer = _findMessage(messageId);
    final PhotoAnswer? photoAnswer = answer?.photoAnswer;
    final ChatMessage? original = _findMessage(answer?.photosOf);
    if (answer == null || photoAnswer == null || original == null || _busy) {
      return;
    }
    final bool same =
        photoAnswer.relation == PhotoRelation.same &&
        edited.where((PhotoListing item) => item.usable).length > 1;
    final _ConfirmRetry request = _ConfirmRetry(
      body: <String, dynamic>{
        'session_id': _sessionId ??= _uuid(),
        'listings': edited
            .map((PhotoListing item) => item.toJson())
            .toList(growable: false),
        'mode': same ? 'same' : 'separate',
        if (original.text.isNotEmpty) 'message': original.text,
        'store_transcript': true,
      },
      choiceText: 'Mình đã sửa lại thông tin đọc từ ảnh',
      photosOf: original.id,
    );
    _addConfirmUser(request.choiceText);
    await _sendConfirmRequest(request);
  }

  Future<void> _sendPhotoRequest(
    List<ChatPhoto> selected,
    String text, {
    required String userId,
    bool automaticRetry = true,
    bool conflictRetry = true,
  }) {
    _lastPhotoRequest = _PhotoRetry(selected, text, userId);
    _lastConfirmRequest = null;
    return _runPhotoRequest(
      photosOf: userId,
      readingPhotos: selected.length,
      wakeAfter: const Duration(seconds: 20),
      call: (CancelToken token) => service.sendPhotos(
        selected,
        message: text,
        sessionId: _sessionId,
        cancelToken: token,
      ),
      resend: ({required bool automaticRetry, required bool conflictRetry}) =>
          _sendPhotoRequest(
            selected,
            text,
            userId: userId,
            automaticRetry: automaticRetry,
            conflictRetry: conflictRetry,
          ),
      automaticRetry: automaticRetry,
      conflictRetry: conflictRetry,
      onInvalidFile: (ApiException exception) async {
        _removeMessage(userId);
        _photos = selected;
        _restoredText = text;
        _badPhoto = _photoNumber(exception.message);
        _photoNotice = exception.message;
      },
    );
  }

  Future<void> _sendConfirmRequest(
    _ConfirmRetry request, {
    bool automaticRetry = true,
    bool conflictRetry = true,
  }) {
    _lastConfirmRequest = request;
    _lastPhotoRequest = null;
    return _runPhotoRequest(
      photosOf: request.photosOf,
      readingPhotos: 0,
      wakeAfter: const Duration(seconds: 6),
      call: (CancelToken token) => service.confirmPhotos(request.body, token),
      resend: ({required bool automaticRetry, required bool conflictRetry}) {
        final String session = _sessionId ??= _uuid();
        final _ConfirmRetry next = _ConfirmRetry(
          body: <String, dynamic>{...request.body, 'session_id': session},
          choiceText: request.choiceText,
          photosOf: request.photosOf,
        );
        return _sendConfirmRequest(
          next,
          automaticRetry: automaticRetry,
          conflictRetry: conflictRetry,
        );
      },
      automaticRetry: automaticRetry,
      conflictRetry: conflictRetry,
      onInvalidFile: (_) async {},
    );
  }

  Future<void> _runPhotoRequest({
    required String photosOf,
    required int readingPhotos,
    required Duration wakeAfter,
    required Future<Map<String, dynamic>> Function(CancelToken) call,
    required _PhotoResender resend,
    required bool automaticRetry,
    required bool conflictRetry,
    required Future<void> Function(ApiException) onInvalidFile,
  }) async {
    final int generation = ++_generation;
    final ChatMessage pending = ChatMessage(
      id: _localId(),
      role: ChatRole.assistant,
      text: '',
      status: ChatStatus.sending,
      photosOf: photosOf,
      createdAt: clock().toUtc(),
    );
    _messages = <ChatMessage>[..._messages, pending];
    _busy = true;
    _readingPhotos = readingPhotos;
    _error = null;
    _offline = false;
    _cancelToken = CancelToken();
    _startWakeTimer(generation, wakeAfter);
    _notify();
    try {
      final Map<String, dynamic> response = await call(_cancelToken!);
      if (!_isCurrent(generation)) return;
      await _applyPhotoAnswer(response, pending.id, photosOf, generation);
      if (!_isCurrent(generation)) return;
      _finishPhotoRequest(clearRetries: true);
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
        _finishPhotoRequest();
        await resend(automaticRetry: false, conflictRetry: false);
        return;
      }
      if (automaticRetry && exception.status == 502) {
        _removeMessage(pending.id);
        _finishPhotoRequest();
        await resend(automaticRetry: false, conflictRetry: conflictRetry);
        return;
      }
      if (exception.code == 'INVALID_FILE') {
        _removeMessage(pending.id);
        await onInvalidFile(exception);
        _finishPhotoRequest(clearRetries: true);
        _notify();
        return;
      }
      _failPhoto(pending.id, exception);
    } catch (_) {
      if (_isCurrent(generation)) {
        _failPhoto(
          pending.id,
          const ApiException(
            kind: ApiFailureKind.unknown,
            message: 'Chưa thể xử lý yêu cầu. Vui lòng thử lại.',
          ),
        );
      }
    }
  }

  void _addConfirmUser(String text) {
    _messages = <ChatMessage>[
      ..._messages,
      ChatMessage(
        id: _localId(),
        role: ChatRole.user,
        text: text,
        status: ChatStatus.done,
        createdAt: clock().toUtc(),
      ),
    ];
  }

  List<ChatPhoto> _numberPhotos(List<ChatPhoto> source) => [
    for (int index = 0; index < source.length; index++)
      ChatPhoto(
        bytes: source[index].bytes,
        filename: 'anh-${index + 1}.jpg',
        contentType: source[index].contentType,
      ),
  ];
}
