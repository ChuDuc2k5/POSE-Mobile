part of 'push_controller.dart';

class PushRegistration {
  PushRegistration(this.owner);

  final PushController owner;

  void profileChanged() {
    // Without a profile this would load it again after every failed load.
    if (!owner._disposed &&
        owner.session.isSignedIn &&
        owner.profile.profile != null) {
      unawaited(reconcile());
    }
  }

  Future<void> reconcile({bool forceRetry = false}) async {
    try {
      await _reconcile(forceRetry: forceRetry);
    } catch (_) {
      // Google Play services may be missing or offline: the next resume retries.
    }
  }

  Future<void> _reconcile({required bool forceRetry}) async {
    final Session? current = owner.session.session;
    if (current == null ||
        !owner.session.isSignedIn ||
        current.role != UserRole.user ||
        !owner.messaging.available) {
      return;
    }
    if (owner.profile.profile == null) await owner.profile.load();
    if (owner._disposed ||
        owner.session.session?.user.id != current.user.id ||
        owner.profile.profile == null) {
      return;
    }
    if (owner._permission == PushPermissionState.unavailable) {
      owner._permission = await owner.messaging.permissionState();
    }
    if (owner._permission != PushPermissionState.granted) {
      owner._permissionSheetEligible =
          owner.profile.profile!.notificationsEnabled;
      owner._notify();
      return;
    }
    owner._permissionSheetEligible = false;
    if (!owner.profile.profile!.notificationsEnabled) {
      if (owner._localToken != null) {
        await removeCurrent(current);
      }
      return;
    }
    if (owner._registrationFailed && !forceRetry) return;
    await owner.messaging.setAutoInitEnabled(true);
    final String? token = await owner.messaging.getToken();
    if (token == null || token.length < 20 || token.length > 4096) return;
    await register(current, token);
  }

  Future<void> register(Session current, String token) async {
    final String key = owner._accountTokenKey(current, token);
    owner._localToken = token;
    if (owner._registeredKey == key) return;
    if (owner._registrationInFlight) {
      owner._registrationAgain = true;
      return;
    }
    owner._registrationInFlight = true;
    try {
      await owner.devices.register(token: token, platform: owner.platform);
      if (!owner._disposed &&
          owner.session.session?.user.id == current.user.id &&
          owner.profile.profile?.notificationsEnabled == true) {
        owner._registeredKey = key;
        owner._registrationFailed = false;
        // The token now belongs to this account.
        unawaited(
          owner.store
              .delete(PushController.pendingTokenDeletionKey)
              .catchError((Object _) {}),
        );
        owner._notify();
      } else if (!owner._disposed &&
          owner.session.session?.user.id == current.user.id &&
          owner.profile.profile?.notificationsEnabled == false) {
        try {
          await owner.devices.remove(token: token);
        } catch (_) {}
      }
    } catch (_) {
      owner._registrationFailed = true;
    } finally {
      owner._registrationInFlight = false;
      if (owner._registrationAgain && !owner._disposed) {
        owner._registrationAgain = false;
        unawaited(reconcile(forceRetry: true));
      }
    }
  }

  Future<void> removeCurrent(Session current) async {
    final String? token = owner._localToken;
    if (token == null) return;
    try {
      await owner.devices.remove(token: token);
    } catch (_) {
      return;
    }
    if (owner.session.session?.user.id == current.user.id) {
      owner._localToken = null;
      owner._registeredKey = null;
      owner._registrationFailed = false;
      owner._notify();
    }
  }

  void tokenChanged(String token) {
    if (token.length < 20 || token.length > 4096) return;
    owner._registrationFailed = false;
    unawaited(reconcileWithToken(token));
  }

  Future<void> reconcileWithToken(String token) async {
    final Session? current = owner.session.session;
    if (current == null ||
        !owner.session.isSignedIn ||
        current.role != UserRole.user) {
      return;
    }
    if (owner.profile.profile == null) await owner.profile.load();
    if (owner._permission != PushPermissionState.granted ||
        owner.profile.profile?.notificationsEnabled != true ||
        owner.session.session?.user.id != current.user.id) {
      return;
    }
    await register(current, token);
  }
}
