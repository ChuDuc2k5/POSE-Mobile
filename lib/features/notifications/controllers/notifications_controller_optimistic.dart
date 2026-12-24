part of 'notifications_controller.dart';

extension NotificationsControllerOptimistic on NotificationsController {
  Future<void> markRead(NotificationItem item) async {
    final int index = _items.indexWhere(
      (NotificationItem value) => value.id == item.id,
    );
    if (index < 0 || !_items[index].unread) return;
    final int accountGeneration = _accountGeneration;
    _confirmedIds.remove(item.id);
    _readOverrides.add(item.id);
    _items[index] = _items[index].copyWith(readAt: _clock());
    _recomputeUnreadCount();
    _safeNotify();
    try {
      await service.markRead(item.id);
    } catch (_) {
      if (_isCurrentAccount(accountGeneration)) {
        _readOverrides.remove(item.id);
        final int currentIndex = _items.indexWhere(
          (NotificationItem value) => value.id == item.id,
        );
        if (currentIndex >= 0) _items[currentIndex] = item;
        _recomputeUnreadCount();
        _safeNotify();
      }
      rethrow;
    }
    if (_isCurrentAccount(accountGeneration)) _confirmedIds.add(item.id);
  }

  Future<void> markAllRead() async {
    final int accountGeneration = _accountGeneration;
    _markAllPending = true;
    _markAllPreviousCount = _unreadCount;
    _markAllSnapshot
      ..clear()
      ..addEntries(
        _items.map((NotificationItem item) => MapEntry(item.id, item)),
      );
    for (final NotificationItem item in _items) {
      if (item.unread) _readOverrides.add(item.id);
    }
    final DateTime readAt = _clock();
    for (int index = 0; index < _items.length; index++) {
      if (_items[index].unread) {
        _items[index] = _items[index].copyWith(readAt: readAt);
      }
    }
    _unreadCount = 0;
    _safeNotify();
    try {
      await service.markAllRead();
    } catch (_) {
      if (_isCurrentAccount(accountGeneration)) {
        _markAllPending = false;
        for (int index = 0; index < _items.length; index++) {
          final NotificationItem? original = _markAllSnapshot[_items[index].id];
          if (original != null) _items[index] = original;
        }
        _readOverrides.removeWhere(
          (String id) => _markAllSnapshot[id]?.unread ?? false,
        );
        _unreadCount = _markAllPreviousCount ?? 0;
        _markAllSnapshot.clear();
        _safeNotify();
      }
      rethrow;
    }
    if (_isCurrentAccount(accountGeneration)) {
      _markAllPending = false;
      _serverUnreadCount = 0;
      _unreadCount = 0;
      _markAllSnapshot.clear();
      _confirmedIds.addAll(_readOverrides);
      _safeNotify();
      if (_loading || _paging) {
        // That answer may still count what has just been read.
        _refreshFuture = null;
        unawaited(refresh());
      }
    }
  }

  Future<void> deleteNotification(NotificationItem item) async {
    final int index = _items.indexWhere(
      (NotificationItem value) => value.id == item.id,
    );
    if (index < 0) return;
    final int accountGeneration = _accountGeneration;
    final NotificationItem removed = _items[index];
    _confirmedIds.remove(item.id);
    _deleteOverrides.add(item.id);
    if (removed.unread) _deletedUnreadIds.add(item.id);
    _items.removeAt(index);
    _recomputeUnreadCount();
    _safeNotify();
    try {
      await service.deleteNotification(item.id);
    } catch (_) {
      if (_isCurrentAccount(accountGeneration)) {
        _deleteOverrides.remove(item.id);
        _deletedUnreadIds.remove(item.id);
        if (!_items.any((NotificationItem value) => value.id == item.id)) {
          _items.insert(index.clamp(0, _items.length).toInt(), removed);
        }
        _recomputeUnreadCount();
        _safeNotify();
      }
      rethrow;
    }
    if (_isCurrentAccount(accountGeneration)) _confirmedIds.add(item.id);
  }

  NotificationItem? _applyOptimisticState(NotificationItem item) {
    if (_markAllPending) _markAllSnapshot.putIfAbsent(item.id, () => item);
    if (_deleteOverrides.contains(item.id)) return null;
    if (_markAllPending || _readOverrides.contains(item.id)) {
      return item.unread ? item.copyWith(readAt: _clock()) : item;
    }
    return item;
  }

  void _forget(Set<String> confirmed) {
    _readOverrides.removeAll(confirmed);
    _deleteOverrides.removeAll(confirmed);
    _deletedUnreadIds.removeAll(confirmed);
    _confirmedIds.removeAll(confirmed);
  }

  void _recomputeUnreadCount() {
    if (_markAllPending) {
      _unreadCount = 0;
      return;
    }
    final int optimisticChanges = _readOverrides
        .union(_deletedUnreadIds)
        .length;
    _unreadCount = (_serverUnreadCount - optimisticChanges).clamp(0, 1 << 30);
  }

  void clear() {
    _messageBadgeOwned = false;
    _messageBadgeGeneration++;
    ++_accountGeneration;
    ++_requestGeneration;
    _refreshFuture = null;
    _pageFuture = null;
    _items.clear();
    _readOverrides.clear();
    _deleteOverrides.clear();
    _deletedUnreadIds.clear();
    _confirmedIds.clear();
    _markAllSnapshot.clear();
    _kind = null;
    _nextCursor = null;
    _hasMore = false;
    _loading = false;
    _paging = false;
    _markAllPending = false;
    _markAllPreviousCount = null;
    _firstLoad = true;
    _errorMessage = null;
    _pageErrorMessage = null;
    _serverUnreadCount = 0;
    _unreadCount = 0;
    _unreadMessages = 0;
    _status = NotificationsStatus.idle;
    _safeNotify();
  }
}
