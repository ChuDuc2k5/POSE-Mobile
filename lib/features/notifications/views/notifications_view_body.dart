part of 'notifications_view.dart';

extension _NotificationsViewBody on _NotificationsViewState {
  Widget _body(BuildContext context) {
    final NotificationsController controller = context
        .watch<NotificationsController>();
    if (controller.isLoading && controller.items.isEmpty) {
      return notificationSkeleton();
    }
    if (controller.status == NotificationsStatus.error &&
        controller.items.isEmpty) {
      return RefreshIndicator(
        color: AppColors.accent,
        onRefresh: () => _pullToRefresh(context),
        child: notificationErrorState(
          message: controller.errorMessage,
          onRetry: () => unawaited(controller.refresh()),
        ),
      );
    }
    if (controller.items.isEmpty) {
      return RefreshIndicator(
        color: AppColors.accent,
        onRefresh: () => _pullToRefresh(context),
        child: notificationEmptyState(context, controller.kind),
      );
    }
    final List<_NotificationEntry> entries = _entries(controller);
    final int footerCount =
        controller.isPaging || controller.pageErrorMessage != null ? 1 : 0;
    return NotificationListener<ScrollNotification>(
      onNotification: (ScrollNotification notification) {
        if (notification is ScrollStartNotification) _closeMenu();
        if (notification.metrics.extentAfter < 280 &&
            controller.pageErrorMessage == null) {
          unawaited(controller.loadNextPage());
        }
        return false;
      },
      child: RefreshIndicator(
        color: AppColors.accent,
        onRefresh: () => _pullToRefresh(context),
        child: ListView.builder(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 110),
          itemCount: entries.length + footerCount,
          itemBuilder: (BuildContext context, int index) {
            if (index >= entries.length) {
              if (controller.isPaging) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                );
              }
              return _retryPaging(context, controller);
            }
            final _NotificationEntry entry = entries[index];
            if (entry.label != null) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                child: Text(
                  entry.label!,
                  style: AppTextStyles.mono(fontSize: 10),
                ),
              );
            }
            final int itemIndex = entry.itemIndex!;
            final NotificationItem item = controller.items[itemIndex];
            return Column(
              children: <Widget>[
                Entrance(
                  index: itemIndex % 6,
                  child: NotificationRow(
                    key: ValueKey<String>('notification-${item.id}'),
                    item: item,
                    now: controller.now,
                    open: _openId == item.id,
                    onTap: () => _openItem(context, item),
                    onOpenChanged: (bool open) {
                      _setOpenId(open ? item.id : null);
                    },
                    onRead: () {
                      _closeMenu();
                      unawaited(_readItem(context, item));
                    },
                    onDelete: () {
                      _closeMenu();
                      unawaited(_deleteItem(context, item));
                    },
                  ),
                ),
                const Divider(height: 1, color: AppColors.line),
              ],
            );
          },
        ),
      ),
    );
  }

  List<_NotificationEntry> _entries(NotificationsController controller) {
    final List<_NotificationEntry> entries = <_NotificationEntry>[];
    bool? today;
    for (int index = 0; index < controller.items.length; index++) {
      final bool itemToday = notificationIsToday(
        controller.items[index].createdAt,
        controller.now,
      );
      if (today != itemToday) {
        today = itemToday;
        entries.add(
          _NotificationEntry.heading(itemToday ? 'HÔM NAY' : 'TRƯỚC ĐÓ'),
        );
      }
      entries.add(_NotificationEntry.item(index));
    }
    return entries;
  }

  Widget _retryPaging(
    BuildContext context,
    NotificationsController controller,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      child: TextButton.icon(
        onPressed: () => unawaited(controller.loadNextPage(retry: true)),
        icon: const Icon(LucideIcons.rotateCcw, size: 17),
        label: const Text('Thử lại'),
        style: TextButton.styleFrom(foregroundColor: AppColors.accent),
      ),
    );
  }

  Future<void> _pullToRefresh(BuildContext context) async {
    await _controller.refresh();
    final String? message = _controller.errorMessage;
    if (message == null || _controller.items.isEmpty || !context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _closeMenu() {
    if (_openId != null) _setOpenId(null);
  }

  Future<void> _readAll(BuildContext context) async {
    HapticFeedback.lightImpact();
    try {
      await _controller.markAllRead();
    } catch (error) {
      if (context.mounted) showNotificationFailure(context, error);
    }
  }

  Future<void> _readItem(BuildContext context, NotificationItem item) async {
    try {
      await _controller.markRead(item);
    } catch (error) {
      if (context.mounted) showNotificationFailure(context, error);
    }
  }

  Future<void> _deleteItem(BuildContext context, NotificationItem item) async {
    try {
      await _controller.deleteNotification(item);
    } catch (error) {
      if (context.mounted) showNotificationFailure(context, error);
    }
  }

  void _openItem(BuildContext context, NotificationItem item) {
    _closeMenu();
    final NotificationTarget? target = NotificationTarget.fromData(item.data);
    unawaited(
      _controller.markRead(item).catchError((Object error) {
        if (context.mounted) showNotificationFailure(context, error);
      }),
    );
    final String screen = target?.screen.toLowerCase() ?? '';
    if (target != null &&
        ((screen == 'property' && notificationTargetHasDetailRoute(target)) ||
            screen == 'conversation' ||
            screen == 'message')) {
      openNotificationTarget(GoRouter.of(context), target);
      return;
    }
    unawaited(showNotificationDetails(context, item));
  }
}
