import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../models/message_models.dart';
import '../services/messages_realtime.dart';
import '../services/messages_service.dart';

class ConversationsController extends ChangeNotifier {
  ConversationsController(this.service);

  final MessagesService service;
  final List<ConversationItem> _items = <ConversationItem>[];
  final Set<String> _eventIds = <String>{};
  final Map<String, String> drafts = <String, String>{};
  StreamSubscription<Map<String, dynamic>>? _events;
  MessagesRealtimeOwner? _owner;
  String? _cursor;
  String? error;
  String? pageError;
  bool loading = false;
  bool paging = false;
  bool badgeLoaded = false;
  bool _loaded = false;
  int unreadCount = 0;
  int _generation = 0;
  int _mutation = 0;
  bool _disposed = false;

  List<ConversationItem> get items => UnmodifiableListView(_items);
  bool get hasMore => _cursor != null;
  ConversationItem? item(String id) {
    for (final ConversationItem value in _items) {
      if (value.id == id) return value;
    }
    return null;
  }

  Future<ConversationItem> create({String? propertyId}) async {
    final ConversationItem created = await service.create(
      propertyId: propertyId,
    );
    if (!_disposed && created.id.isNotEmpty) {
      if (item(created.id) == null) {
        _items.insert(0, created);
        _mutation++;
        _notify();
      }
      unawaited(refresh());
    }
    return created;
  }

  void bindRealtime(MessagesRealtimeOwner owner) {
    if (identical(_owner, owner)) return;
    _events?.cancel();
    _owner = owner;
    _events = owner.events.listen(_onEvent);
  }

  /// Merges the newest page into the list, so that a background reload never
  /// shortens a list the customer is scrolling. With [reset] (pull to refresh)
  /// the list starts over and rows that are gone disappear.
  Future<void> refresh({bool reset = false}) async {
    if (_disposed) return;
    final int generation = ++_generation;
    final int mutation = _mutation;
    loading = !_loaded;
    error = null;
    _notify();
    try {
      final ConversationPage page = await service.conversations();
      if (!_current(generation)) return;
      // An event that arrived meanwhile is newer than this answer.
      final bool changed = mutation != _mutation;
      final Map<String, ConversationItem> rows = <String, ConversationItem>{
        if (!reset || changed)
          for (final ConversationItem row in _items) row.id: row,
      };
      for (final ConversationItem row in page.items) {
        if (!changed || !rows.containsKey(row.id)) rows[row.id] = row;
      }
      _items
        ..clear()
        ..addAll(rows.values);
      _sort();
      if (!_loaded || reset) _cursor = page.nextCursor;
      _loaded = true;
      loading = false;
      _notify();
      await _loadBadge(generation, mutation);
    } catch (failure) {
      if (_current(generation)) error = _error(failure);
    } finally {
      if (_current(generation)) {
        loading = false;
        _notify();
      }
    }
  }

  Future<void> _loadBadge(int generation, int mutation) async {
    try {
      final int count = await service.unreadCount();
      if (_current(generation) && mutation == _mutation) {
        unreadCount = count;
        badgeLoaded = true;
        _notify();
      }
    } catch (_) {
      // The list is still usable when its independent badge request fails.
    }
  }

  Future<void> loadMore() async {
    final String? cursor = _cursor;
    if (cursor == null || paging || _disposed) return;
    paging = true;
    pageError = null;
    _notify();
    try {
      final ConversationPage page = await service.conversations(cursor: cursor);
      // Pull to refresh or sign-out started the list over.
      if (_disposed || _cursor != cursor) return;
      for (final ConversationItem value in page.items) {
        if (item(value.id) == null) _items.add(value);
      }
      _cursor = page.items.isEmpty || page.nextCursor == cursor
          ? null
          : page.nextCursor;
      _sort();
    } catch (failure) {
      if (!_disposed && _cursor == cursor) pageError = _error(failure);
    } finally {
      paging = false;
      _notify();
    }
  }

  Future<ConversationItem?> findItem(String id) async {
    // Called while a screen is being built: do not notify within that build.
    await Future<void>.value();
    if (_disposed) return null;
    final ConversationItem? loaded = item(id);
    if (loaded != null) return loaded;
    if (_items.isEmpty) await refresh();
    for (int page = 1; page < 5 && item(id) == null && hasMore; page++) {
      await loadMore();
      if (pageError != null) break;
    }
    return item(id);
  }

  List<ConversationItem> search(String query) {
    final String needle = _fold(query.trim());
    return _items
        .where(
          (ConversationItem row) =>
              _fold('${row.name} ${row.preview}').contains(needle),
        )
        .toList();
  }

  void upsertMessage(
    String id,
    ConversationMessage message, {
    bool open = false,
  }) {
    if (_disposed || !_eventIds.add(message.id)) return;
    final int index = _items.indexWhere((row) => row.id == id);
    bool advances = true;
    if (index >= 0) {
      final ConversationItem old = _items.removeAt(index);
      final bool newer =
          old.createdAt == null || !old.createdAt!.isAfter(message.createdAt);
      advances = newer;
      _items.insert(
        0,
        newer
            ? old.copyWith(
                preview: message.kind == MessageKind.text
                    ? message.body
                    : message.kind == MessageKind.image
                    ? 'Ảnh'
                    : message.kind == MessageKind.property
                    ? 'Bất động sản'
                    : 'Lịch xem nhà',
                createdAt: message.createdAt,
                mine: message.mine,
                unreadCount: open || message.mine
                    ? old.unreadCount
                    : old.unreadCount + 1,
              )
            : old,
      );
    }
    if (advances && !open && !message.mine) unreadCount++;
    badgeLoaded = true;
    _mutation++;
    _notify();
  }

  void markRead(String id) {
    final int index = _items.indexWhere((row) => row.id == id);
    if (index < 0) {
      // Opened from a push before its row was loaded.
      unawaited(_loadBadge(_generation, _mutation));
      return;
    }
    if (_items[index].unreadCount == 0) return;
    unreadCount = (unreadCount - _items[index].unreadCount).clamp(0, 1 << 30);
    _items[index] = _items[index].copyWith(unreadCount: 0);
    badgeLoaded = true;
    _mutation++;
    _notify();
  }

  void _onEvent(Map<String, dynamic> event) {
    if (event['event'] != 'message:new') return;
    final String? id = event['conversationId'] as String?;
    final Object? raw = event['message'];
    if (id == null || raw is! Map) return;
    final bool missing = item(id) == null;
    upsertMessage(
      id,
      ConversationMessage.fromJson(Map<String, dynamic>.from(raw)),
      open: _owner?.isConversationVisible(id) ?? false,
    );
    if (missing) {
      unawaited(refresh());
    }
  }

  void clear() {
    ++_generation;
    _mutation++;
    _items.clear();
    _eventIds.clear();
    drafts.clear();
    _cursor = null;
    error = null;
    pageError = null;
    loading = false;
    paging = false;
    badgeLoaded = false;
    _loaded = false;
    unreadCount = 0;
    _notify();
  }

  void _sort() => _items.sort((a, b) {
    final DateTime? left = a.createdAt;
    final DateTime? right = b.createdAt;
    if (left == null) return right == null ? 0 : 1;
    if (right == null) return -1;
    return right.compareTo(left);
  });

  bool _current(int generation) => !_disposed && generation == _generation;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  String _error(Object failure) =>
      failure is ApiException ? failure.message : 'Không thể tải tin nhắn.';

  String _fold(String value) => value
      .toLowerCase()
      .replaceAll(RegExp(r'[àáảãạăằắẳẵặâầấẩẫậ]'), 'a')
      .replaceAll(RegExp(r'[èéẻẽẹêềếểễệ]'), 'e')
      .replaceAll(RegExp(r'[ìíỉĩị]'), 'i')
      .replaceAll(RegExp(r'[òóỏõọôồốổỗộơờớởỡợ]'), 'o')
      .replaceAll(RegExp(r'[ùúủũụưừứửữự]'), 'u')
      .replaceAll(RegExp(r'[ỳýỷỹỵ]'), 'y')
      .replaceAll('đ', 'd');

  @override
  void dispose() {
    _disposed = true;
    ++_generation;
    _events?.cancel();
    super.dispose();
  }
}
