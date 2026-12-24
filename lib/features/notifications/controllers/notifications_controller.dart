import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../models/notification.dart';
import '../services/notifications_service.dart';

part 'notifications_controller_optimistic.dart';

enum NotificationsStatus { idle, loading, loaded, error }

class NotificationsController extends ChangeNotifier {
  NotificationsController(this.service, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final NotificationsService service;
  final DateTime Function() _clock;
  final List<NotificationItem> _items = <NotificationItem>[];
  final Set<String> _readOverrides = <String>{};
  final Set<String> _deleteOverrides = <String>{};
  final Set<String> _deletedUnreadIds = <String>{};

  /// Changes the server has confirmed: any page requested from then on already
  /// contains them, so they must no longer be subtracted from its count.
  final Set<String> _confirmedIds = <String>{};
  final Map<String, NotificationItem> _markAllSnapshot =
      <String, NotificationItem>{};
  Future<void>? _refreshFuture;
  Future<void>? _pageFuture;
  int _requestGeneration = 0;
  int _accountGeneration = 0;
  bool _disposed = false;
  bool _firstLoad = true;
  bool _hasMore = false;
  bool _loading = false;
  bool _paging = false;
  bool _markAllPending = false;
  String? _nextCursor;
  String? _errorMessage;
  String? _pageErrorMessage;
  NotificationKind? _kind;
  int _serverUnreadCount = 0;
  int _unreadCount = 0;
  int _unreadMessages = 0;
  int _messageBadgeGeneration = 0;
  bool _messageBadgeOwned = false;
  int? _markAllPreviousCount;
  NotificationsStatus _status = NotificationsStatus.idle;

  int get unreadCount => _unreadCount;
  int get unreadMessages => _unreadMessages;
  void setUnreadMessages(int value) {
    _messageBadgeGeneration++;
    _messageBadgeOwned = true;
    final int next = value.clamp(0, 1 << 30).toInt();
    if (_unreadMessages == next) return;
    _unreadMessages = next;
    _safeNotify();
  }

  List<NotificationItem> get items =>
      UnmodifiableListView<NotificationItem>(_items);
  NotificationKind? get kind => _kind;
  NotificationsStatus get status => _status;
  bool get isLoading => _loading;
  bool get isPaging => _paging;
  bool get hasLoaded => _status == NotificationsStatus.loaded;
  bool get hasMore => _hasMore;
  String? get errorMessage => _errorMessage;
  String? get pageErrorMessage => _pageErrorMessage;
  DateTime get now => _clock();

  Future<void> refresh() {
    final Future<void>? current = _refreshFuture;
    if (current != null) return current;
    final int generation = ++_requestGeneration;
    final bool useWakeUp = _firstLoad;
    _firstLoad = false;
    _loading = true;
    _paging = false;
    _errorMessage = null;
    _pageErrorMessage = null;
    _status = _items.isEmpty
        ? NotificationsStatus.loading
        : NotificationsStatus.loaded;
    _safeNotify();
    final Future<void> future = _refreshPage(generation, useWakeUp);
    _refreshFuture = future;
    future.whenComplete(() {
      if (identical(_refreshFuture, future)) _refreshFuture = null;
    });
    return future;
  }

  Future<void> _refreshPage(int generation, bool useWakeUp) async {
    await Future.wait<void>(<Future<void>>[
      _loadFirstPage(generation, useWakeUp),
      _loadMessageBadge(generation),
    ]);
  }

  Future<void> _loadFirstPage(int generation, bool useWakeUp) async {
    final Set<String> confirmed = Set<String>.of(_confirmedIds);
    try {
      final NotificationPage page = await service.page(
        kind: _kind,
        wakeUp: useWakeUp,
      );
      if (!_isCurrentRequest(generation)) return;
      _forget(confirmed);
      _replaceItems(page.items);
      _serverUnreadCount = _clampCount(page.unreadCount);
      _recomputeUnreadCount();
      _nextCursor = page.nextCursor;
      _hasMore = page.nextCursor != null && page.items.isNotEmpty;
      _loading = false;
      _status = NotificationsStatus.loaded;
      _safeNotify();
    } catch (error) {
      if (!_isCurrentRequest(generation)) return;
      _loading = false;
      _status = _items.isEmpty
          ? NotificationsStatus.error
          : NotificationsStatus.loaded;
      _errorMessage = _errorText(error);
      _safeNotify();
    }
  }

  Future<void> _loadMessageBadge(int generation) async {
    final int badgeGeneration = _messageBadgeGeneration;
    try {
      final int count = await service.unreadMessageCount();
      if (!_messageBadgeOwned &&
          _isCurrentRequest(generation) &&
          badgeGeneration == _messageBadgeGeneration) {
        _unreadMessages = _clampCount(count);
        _safeNotify();
      }
    } catch (_) {
      // The message badge is deliberately silent and retains its last value.
    }
  }

  void _replaceItems(List<NotificationItem> incoming) {
    final Set<String> seen = <String>{};
    _items
      ..clear()
      ..addAll(
        incoming
            .map(_applyOptimisticState)
            .whereType<NotificationItem>()
            .where((NotificationItem item) => seen.add(item.id)),
      );
  }

  Future<void> selectKind(NotificationKind? kind) {
    if (_kind == kind) return refresh();
    _kind = kind;
    ++_requestGeneration;
    _refreshFuture = null;
    _pageFuture = null;
    _items.clear();
    _nextCursor = null;
    _hasMore = false;
    _loading = true;
    _paging = false;
    _errorMessage = null;
    _pageErrorMessage = null;
    _status = NotificationsStatus.loading;
    _safeNotify();
    return refresh();
  }

  Future<void> loadNextPage({bool retry = false}) {
    if (!_hasMore || _nextCursor == null || _paging) {
      return Future<void>.value();
    }
    if (_pageErrorMessage != null && !retry) return Future<void>.value();
    final int generation = _requestGeneration;
    final String cursor = _nextCursor!;
    _paging = true;
    _pageErrorMessage = null;
    _safeNotify();
    final Future<void> future = _loadNext(generation, cursor);
    _pageFuture = future;
    future.whenComplete(() {
      if (identical(_pageFuture, future)) _pageFuture = null;
    });
    return future;
  }

  Future<void> _loadNext(int generation, String cursor) async {
    final Set<String> confirmed = Set<String>.of(_confirmedIds);
    try {
      final NotificationPage page = await service.page(
        kind: _kind,
        cursor: cursor,
      );
      if (!_isCurrentRequest(generation)) return;
      _forget(confirmed);
      final Set<String> ids = _items
          .map((NotificationItem item) => item.id)
          .toSet();
      _items.addAll(
        page.items
            .map(_applyOptimisticState)
            .whereType<NotificationItem>()
            .where((NotificationItem item) => ids.add(item.id)),
      );
      _serverUnreadCount = _clampCount(page.unreadCount);
      _recomputeUnreadCount();
      _nextCursor = page.nextCursor;
      _hasMore =
          page.nextCursor != null &&
          page.nextCursor != cursor &&
          page.items.isNotEmpty;
    } catch (error) {
      if (_isCurrentRequest(generation)) _pageErrorMessage = _errorText(error);
    } finally {
      if (_isCurrentRequest(generation)) {
        _paging = false;
        _safeNotify();
      }
    }
  }

  String _errorText(Object? error) {
    if (error is ApiException) return error.message;
    return 'Không thể tải thông báo.';
  }

  int _clampCount(int value) => value.clamp(0, 1 << 30).toInt();

  bool _isCurrentRequest(int generation) {
    return !_disposed && generation == _requestGeneration;
  }

  bool _isCurrentAccount(int generation) {
    return !_disposed && generation == _accountGeneration;
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    ++_accountGeneration;
    ++_requestGeneration;
    super.dispose();
  }
}
