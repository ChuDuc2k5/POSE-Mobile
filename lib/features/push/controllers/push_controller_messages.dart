part of 'push_controller.dart';

class PushMessages {
  PushMessages(this.owner);

  final PushController owner;

  void foreground(PushMessage message) {
    if (!owner.session.isSignedIn || owner.session.role != UserRole.user) {
      return;
    }
    owner._bannerTimer?.cancel();
    owner._banner = message;
    if (!owner._screenReaderActive) {
      owner._bannerTimer = owner._timerFactory(
        const Duration(seconds: 5),
        owner.dismissBanner,
      );
    }
    owner._notify();
    unawaited(owner.notifications.refresh());
  }

  void dismissBanner() {
    owner._bannerTimer?.cancel();
    owner._bannerTimer = null;
    if (owner._banner != null) {
      owner._banner = null;
      owner._notify();
    }
  }

  void openBanner() {
    final PushMessage? message = owner._banner;
    dismissBanner();
    if (message == null) return;
    final NotificationTarget? target = NotificationTarget.fromData(
      message.data,
    );
    if (target != null) {
      unawaited(openTarget(target));
    }
  }

  void opened(PushMessage message) {
    final NotificationTarget? target = NotificationTarget.fromData(
      message.data,
    );
    if (target == null) return;
    final String? messageId = message.notificationId;
    if (messageId != null && !owner._openedMessages.add(messageId)) return;
    owner._pendingTarget = target;
    unawaited(openPendingIfReady());
  }

  Future<void> openPendingIfReady() async {
    final NotificationTarget? target = owner._pendingTarget;
    if (target == null || owner._openTarget == null) return;
    if (!owner.session.isSignedIn || owner.session.role != UserRole.user) {
      return;
    }
    owner._pendingTarget = null;
    unawaited(openTarget(target));
  }

  Future<void> openTarget(NotificationTarget target) async {
    final Future<void> Function(NotificationTarget)? opener = owner._openTarget;
    if (opener == null ||
        !owner.session.isSignedIn ||
        owner.session.role != UserRole.user) {
      owner._pendingTarget = target;
      return;
    }
    if (target.screen == 'conversation') {
      await owner.messaging.clearNativeConversation(target.id);
    }
    unawaited(opener(target));
    unawaited(owner.notifications.refresh());
  }
}
