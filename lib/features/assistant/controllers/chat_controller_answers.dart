part of 'chat_controller.dart';

extension ChatControllerAnswers on ChatController {
  Future<void> _applyJsonAnswer(
    Map<String, dynamic> answer,
    String id,
    int generation,
  ) async {
    if (!_isCurrent(generation)) return;
    _clearWakeHint();
    final Map<String, dynamic>? session = _map(answer['session']);
    final bool hadSession = _sessionId != null;
    _setSession(answer['session_id'] ?? session?['id']);
    _announceNewSession(hadSession);
    _setCriteriaFromEvent(answer, 'criteria');
    final String text = _string(answer['reply'] ?? answer['message']);
    final List<ChatSource> sources = _sources(answer['sources']);
    final List<ChatSource> related = _sources(answer['related']);
    final List<ChatAction> actions = <ChatAction>[
      ..._actions(answer['pending_actions'] ?? answer['actions']),
    ];
    final ChatAction? singular = _normalizeAction(answer['action']);
    if (singular != null &&
        !actions.any((ChatAction item) => item.id == singular.id)) {
      actions.add(singular);
    }
    await _revealAnswer(
      id,
      generation,
      text: text,
      sources: sources,
      related: related,
      clarify: _map(answer['clarify']),
      actions: _uniqueActions(actions),
      booking: _booking(answer['action']),
    );
  }

  void _applyFinalMessage(
    String id, {
    required String text,
    required List<ChatSource> sources,
    required List<ChatSource> related,
    required Map<String, dynamic>? clarify,
    required List<ChatAction> actions,
    Property? booking,
    PhotoAnswer? photoAnswer,
    String? photosOf,
  }) {
    final ChatAction? bookingAction = actions.cast<ChatAction?>().firstWhere(
      (ChatAction? action) => action?.tool == 'booking',
      orElse: () => null,
    );
    _updateAssistant(
      id,
      text: text,
      status: ChatStatus.done,
      sources: sources,
      related: related,
      choices: _choices(clarify),
      actions: actions,
      booking:
          booking ??
          (bookingAction == null ? null : _bookingFromAction(bookingAction)),
      photoAnswer: photoAnswer,
      photosOf: photosOf,
    );
  }

  ChatAction? _normalizeAction(Object? value) {
    final Map<String, dynamic>? map = _map(value);
    if (map == null) return null;
    if (map['type'] == 'booking_form') {
      final Property? property = _booking(map);
      final String id = _string(map['id']);
      if (property == null || id.isEmpty) return null;
      _bookingByAction[id] = property;
      return ChatAction(
        id: id,
        tool: 'booking',
        summary: _actionSummary(map, tool: 'booking'),
        expiresAt: _date(map['expires_at']),
        state: ChatActionState.pending,
      );
    }
    final String id = _string(map['id']);
    final String tool = _string(map['tool']);
    if (id.isEmpty || tool.isEmpty) return null;
    return ChatAction(
      id: id,
      tool: tool,
      summary: _actionSummary(map, tool: tool),
      expiresAt: _date(map['expires_at']),
      state: _actionState(map['status']),
      message: _stringOrNull(map['message']),
    );
  }

  Property? _booking(Object? value) {
    final Map<String, dynamic>? map = _map(value);
    if (map?['type'] != 'booking_form') return null;
    final Map<String, dynamic>? property = _map(map?['property']);
    return property == null ? null : Property.fromJson(property);
  }

  Property? _bookingFromAction(ChatAction action) =>
      _bookingByAction[action.id];

  ChatChoices? _choices(Map<String, dynamic>? clarify) {
    if (clarify == null) return null;
    final Map<String, dynamic>? choice = clarify['needed'] == true
        ? clarify
        : _map(clarify['refine']);
    if (choice == null || choice['options'] is! List) return null;
    final List<String> options = (choice['options'] as List)
        .whereType<String>()
        .toList(growable: false);
    return options.isEmpty
        ? null
        : ChatChoices(question: _string(choice['question']), options: options);
  }

  List<ChatMessage> _messagesFrom(Object? value) => value is List
      ? value
            .whereType<Map>()
            .map((Object item) {
              final ChatMessage message = ChatMessage.fromJson(
                Map<String, dynamic>.from(item as Map),
              );
              return message.copyWith(
                id: message.id.isEmpty ? 'stored-${_uuid()}' : message.id,
                clearChoices: true,
                actions: const <ChatAction>[],
              );
            })
            .toList(growable: false)
      : const <ChatMessage>[];

  List<ChatSource> _sources(Object? value) => value is List
      ? value
            .whereType<Map>()
            .map(
              (Map item) =>
                  ChatSource.fromJson(Map<String, dynamic>.from(item)),
            )
            .toList(growable: false)
      : const <ChatSource>[];
  List<ChatAction> _actions(Object? value) {
    if (value is! List) return const <ChatAction>[];
    final Set<String> ids = <String>{};
    return value
        .whereType<Map>()
        .map((Map item) => _normalizeAction(item))
        .whereType<ChatAction>()
        .where((ChatAction action) => ids.add(action.id))
        .toList(growable: false);
  }

  List<ChatAction> _uniqueActions(Iterable<ChatAction> source) {
    final Set<String> ids = <String>{};
    return source
        .where((ChatAction action) => ids.add(action.id))
        .toList(growable: false);
  }

  String _actionSummary(Map<String, dynamic> map, {required String tool}) {
    final String explicit = _string(map['summary_vi'] ?? map['summary']);
    if (explicit.isNotEmpty) return explicit;
    final Map<String, dynamic>? args = _map(map['args']);
    final String code = _string(args?['code']);
    final String summary = _string(args?['summary']);
    if (summary.isNotEmpty) return summary;
    if (tool == 'save_favorite' && code.isNotEmpty) {
      return 'Lưu $code vào yêu thích';
    }
    if (tool == 'propose_appointment' && code.isNotEmpty) {
      return 'Đề nghị lịch xem $code';
    }
    return code;
  }

  ChatActionState _actionState(Object? value) =>
      ChatActionState.values.firstWhere(
        (ChatActionState item) => item.name == '$value'.toLowerCase(),
        orElse: () => ChatActionState.pending,
      );
  Map<String, dynamic>? _map(Object? value) =>
      value is Map ? Map<String, dynamic>.from(value) : null;
  String _string(Object? value) => value is String ? value : '';
  String? _stringOrNull(Object? value) =>
      value is String && value.isNotEmpty ? value : null;
  DateTime? _date(Object? value) =>
      value is String ? DateTime.tryParse(value) : null;
  void _setSession(Object? value) {
    if (value is String && value.isNotEmpty && value != _sessionId) {
      _handoffKey = null;
      _sessionId = value;
    }
  }

  void _announceNewSession(bool hadSession) {
    if (!hadSession && _sessionId != null && !_historyRefreshed) {
      _historyRefreshed = true;
      onHistoryChanged?.call();
    }
  }

  void _setCriteriaFromEvent(Map<String, dynamic> value, String key) {
    if (value.containsKey(key)) _criteria = _map(value[key]);
  }

  bool _isCurrent(int generation) => !_disposed && generation == _generation;
  String _localId() => '${clock().microsecondsSinceEpoch}-${_messages.length}';
  String _uuid() {
    final Random random = Random.secure();
    String hex(int length) => List<String>.generate(
      length,
      (_) => random.nextInt(16).toRadixString(16),
    ).join();
    return '${hex(8)}-${hex(4)}-4${hex(3)}-${(8 + random.nextInt(4)).toRadixString(16)}${hex(3)}-${hex(12)}';
  }

  void _removeMessage(String id) => _messages = _messages
      .where((ChatMessage message) => message.id != id)
      .toList(growable: false);
  ChatMessage? _assistantInProgress() =>
      _messages.lastOrNull?.role == ChatRole.assistant ? _messages.last : null;
  void _failMessage(String id, String message, bool offline) {
    _updateAssistant(id, status: ChatStatus.failed);
    _wakeTimer?.cancel();
    _wakeTimer = null;
    _error = message;
    _offline = offline;
    _waking = false;
    _busy = false;
    _cancelToken = null;
    _lastFailedText = _messages
        .where((ChatMessage item) => item.role == ChatRole.user)
        .lastOrNull
        ?.text;
    _notify();
  }

  void _clearWakeHint() {
    final bool changed = _waking || _wakeTimer != null;
    _wakeTimer?.cancel();
    _wakeTimer = null;
    _waking = false;
    if (changed) _notify();
  }

  void _updateAssistant(
    String id, {
    String? text,
    ChatStatus? status,
    List<ChatSource>? sources,
    List<ChatSource>? related,
    ChatChoices? choices,
    List<ChatAction>? actions,
    Property? booking,
    PhotoAnswer? photoAnswer,
    String? photosOf,
  }) {
    _messages = _messages
        .map(
          (ChatMessage message) => message.id == id
              ? message.copyWith(
                  text: text,
                  status: status,
                  sources: sources,
                  related: related,
                  choices: choices,
                  actions: actions,
                  booking: booking,
                  photoAnswer: photoAnswer,
                  photosOf: photosOf,
                )
              : message,
        )
        .toList(growable: false);
    _notify();
  }

  void _updateAction(String id, ChatAction action) {
    _messages = _messages
        .map(
          (ChatMessage message) =>
              message.actions.any((ChatAction item) => item.id == id)
              ? message.copyWith(
                  actions: message.actions
                      .map((ChatAction item) => item.id == id ? action : item)
                      .toList(growable: false),
                )
              : message,
        )
        .toList(growable: false);
    _notify();
  }

  ChatAction _copyAction(
    ChatAction action, {
    ChatActionState? state,
    String? message,
  }) => ChatAction(
    id: action.id,
    tool: action.tool,
    summary: action.summary,
    expiresAt: action.expiresAt,
    state: state ?? action.state,
    message: message ?? action.message,
  );
}

extension<T> on List<T> {
  T? get lastOrNull => isEmpty ? null : last;
}
