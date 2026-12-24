import 'dart:async';
import 'dart:collection';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../models/message_models.dart';
import '../services/messages_realtime.dart';
import '../services/messages_service.dart';

part 'conversation_controller_send.dart';

class ConversationController extends ChangeNotifier {
  ConversationController(
    this.id,
    this.service, {
    DateTime Function()? clock,
    this.owner,
    this.onRead,
    this.onSent,
  }) : _clock = clock ?? DateTime.now {
    _events = owner?.events.listen(_onEvent);
  }

  final String id;
  final MessagesService service;
  final MessagesRealtimeOwner? owner;
  final VoidCallback? onRead;
  final ValueChanged<ConversationMessage>? onSent;
  final DateTime Function() _clock;
  final List<ConversationMessage> _messages = <ConversationMessage>[];
  final Map<String, String> _echoByClient = <String, String>{};
  final Map<String, Uint8List> _imageBytes = <String, Uint8List>{};
  final Map<String, String?> _imagePage = <String, String?>{};
  final Map<String, DateTime> _imageReloadedAt = <String, DateTime>{};
  final Map<String, String> _sendErrors = <String, String>{};
  StreamSubscription<Map<String, dynamic>>? _events;
  Timer? _typingTimer;
  DateTime? _lastTyping;
  DateTime? seenAt;
  String? cursor;
  String? error;
  String? olderError;
  bool loading = false;
  bool paging = false;
  bool unavailable = false;
  bool typing = false;
  bool visible = false;
  bool _loaded = false;
  bool _disposed = false;
  int _generation = 0;

  List<ConversationMessage> get messages => UnmodifiableListView(_messages);
  bool get hasMore => cursor != null;
  bool seen(ConversationMessage message) =>
      message.mine && seenAt != null && !seenAt!.isBefore(message.createdAt);

  /// Why this message could not be sent, in words for the customer.
  String? sendError(String? clientId) => _sendErrors[clientId];

  Future<void> refresh() async {
    if (_disposed) return;
    final int generation = ++_generation;
    loading = !_loaded;
    error = null;
    _notify();
    try {
      final MessagePage page = await service.messages(id);
      if (!_current(generation)) return;
      final bool unread = _loaded && page.items.any(_isNewFromAdvisor);
      _takeNewestPage(page);
      unavailable = false;
      if (unread) unawaited(markRead());
    } catch (failure) {
      if (_current(generation)) _failure(failure);
    } finally {
      if (_current(generation)) {
        loading = false;
        _notify();
      }
    }
  }

  bool _isNewFromAdvisor(ConversationMessage message) =>
      !message.mine && !_messages.any((known) => known.id == message.id);

  /// Merges the newest page. Older pages stay loaded, unless so much was missed
  /// that the page no longer touches them: then they are fetched again, because
  /// the messages in between would be missing without a trace.
  void _takeNewestPage(MessagePage page) {
    final Iterable<ConversationMessage> known = _messages.where(
      (message) => message.delivery == MessageDelivery.sent,
    );
    final bool touches =
        known.isEmpty ||
        page.items.any((item) => known.any((message) => message.id == item.id));
    final bool gap = _loaded && !touches && page.nextCursor != null;
    if (gap) {
      _messages.removeWhere(
        (message) => message.delivery == MessageDelivery.sent,
      );
    }
    if (!_loaded || gap) cursor = page.nextCursor;
    _loaded = true;
    _merge(page.items, pageCursor: null);
  }

  Future<void> older() async {
    final String? before = cursor;
    if (before == null || paging || _disposed) return;
    paging = true;
    olderError = null;
    _notify();
    try {
      final MessagePage page = await service.messages(id, before: before);
      // A refresh that found a gap has started over from the newest page.
      if (_disposed || cursor != before) return;
      _merge(page.items, pageCursor: before);
      cursor = page.items.isEmpty || page.nextCursor == before
          ? null
          : page.nextCursor;
    } catch (failure) {
      if (_disposed) return;
      olderError = _error(failure);
      if (_unavailable(failure)) unavailable = true;
    } finally {
      paging = false;
      _notify();
    }
  }

  /// Image links expire. Fetches a fresh one, at most once a minute per image
  /// so that a photo that is really gone does not cause endless requests.
  Future<void> refreshImage(String messageId) async {
    final DateTime now = _clock();
    final DateTime? last = _imageReloadedAt[messageId];
    if (_disposed ||
        (last != null && now.difference(last) < const Duration(minutes: 1))) {
      return;
    }
    _imageReloadedAt[messageId] = now;
    try {
      final MessagePage page = await service.messages(
        id,
        before: _imagePage[messageId],
      );
      if (_disposed) return;
      for (final ConversationMessage fresh in page.items) {
        final int index = _messages.indexWhere((m) => m.id == fresh.id);
        if (index >= 0 && fresh.url != null) {
          _messages[index] = _messages[index].copyWith(url: fresh.url);
        }
      }
      _notify();
    } catch (_) {
      // The tile keeps its placeholder; opening the chat again retries.
    }
  }

  void setVisible(bool value) {
    if (visible == value || _disposed) return;
    visible = value;
    if (value) unawaited(markRead());
  }

  Future<void> markRead() async {
    if (!visible ||
        (owner != null && !owner!.isConversationVisible(id)) ||
        unavailable ||
        _disposed) {
      return;
    }
    try {
      await service.markRead(id);
      if (_disposed ||
          !visible ||
          (owner != null && !owner!.isConversationVisible(id))) {
        return;
      }
      onRead?.call();
    } catch (failure) {
      if (_unavailable(failure)) {
        unavailable = true;
        _notify();
      }
    }
  }

  void receive(ConversationMessage message) {
    if (_disposed) return;
    _merge(<ConversationMessage>[message], pageCursor: null);
    _typingTimer?.cancel();
    typing = false;
    _notify();
    if (!message.mine) unawaited(markRead());
  }

  void showTyping() {
    if (_disposed) return;
    typing = true;
    _typingTimer?.cancel();
    _typingTimer = Timer(const Duration(seconds: 5), () {
      typing = false;
      _notify();
    });
    _notify();
  }

  void customerTyping() {
    if (!visible ||
        owner?.foreground == false ||
        owner?.realtime.connected != true ||
        (owner != null && !owner!.isConversationVisible(id))) {
      return;
    }
    final DateTime now = _clock();
    if (_lastTyping != null &&
        now.difference(_lastTyping!) < const Duration(seconds: 3)) {
      return;
    }
    _lastTyping = now;
    owner!.realtime.typing(id);
  }

  void _onEvent(Map<String, dynamic> event) {
    if (event['conversationId'] != id) return;
    switch (event['event']) {
      case 'message:new':
        final Object? raw = event['message'];
        if (raw is Map) {
          receive(ConversationMessage.fromJson(Map<String, dynamic>.from(raw)));
        }
      case 'conversation:read':
        if (event['readerRole'] == 'Sales') {
          final DateTime? time = DateTime.tryParse(
            event['readAt']?.toString() ?? '',
          )?.toUtc();
          if (time != null && (seenAt == null || time.isAfter(seenAt!))) {
            seenAt = time;
            _notify();
          }
        }
      case 'typing':
        showTyping();
    }
  }

  void _merge(
    List<ConversationMessage> incoming, {
    required String? pageCursor,
  }) {
    for (final ConversationMessage value in incoming) {
      if (value.kind == MessageKind.image) _imagePage[value.id] = pageCursor;
      final int index = _messages.indexWhere((m) => m.id == value.id);
      if (index >= 0) {
        // Every answer signs a new link. Keep the one already on screen, or
        // each reload would download the photo again.
        if (value.url != null && _messages[index].url == null) {
          _messages[index] = _messages[index].copyWith(url: value.url);
        }
        continue;
      }
      final int pending = value.mine
          ? _messages.indexWhere(
              (m) =>
                  m.clientId != null &&
                  !_echoByClient.containsKey(m.clientId) &&
                  m.delivery == MessageDelivery.sending &&
                  m.kind == value.kind &&
                  m.body == value.body &&
                  m.propertyId == value.propertyId &&
                  m.createdAt.difference(value.createdAt).abs() <
                      const Duration(minutes: 2),
            )
          : -1;
      if (pending >= 0) {
        _echoByClient[_messages[pending].clientId!] = value.id;
        _messages.removeAt(pending);
      }
      _messages.add(value);
    }
    _messages.sort((a, b) {
      final int time = a.createdAt.compareTo(b.createdAt);
      return time != 0 ? time : a.id.compareTo(b.id);
    });
  }

  void _failure(Object failure) {
    error = _error(failure);
    unavailable = _unavailable(failure);
  }

  bool _unavailable(Object failure) =>
      failure is ApiException &&
      (failure.status == 403 ||
          failure.status == 404 ||
          failure.code == 'FORBIDDEN' ||
          failure.code == 'NOT_FOUND');
  String _error(Object failure) => failure is ApiException
      ? failure.message
      : 'Không thể tải cuộc trò chuyện.';
  bool _current(int generation) => !_disposed && _generation == generation;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    ++_generation;
    _typingTimer?.cancel();
    _events?.cancel();
    super.dispose();
  }
}
