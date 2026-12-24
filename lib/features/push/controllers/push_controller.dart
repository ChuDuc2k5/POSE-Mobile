import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/storage/secure_store.dart';
import '../../account/controllers/profile_controller.dart';
import '../../auth/controllers/session_controller.dart';
import '../../auth/models/role.dart';
import '../../auth/models/session.dart';
import '../../notifications/controllers/notifications_controller.dart';
import '../../notifications/models/notification_target.dart';
import '../../notifications/views/notification_navigation.dart';
import '../models/push_message.dart';
import '../services/push_device_service.dart';
import '../services/push_messaging.dart';

part 'push_controller_messages.dart';
part 'push_controller_registration.dart';

typedef PushTimerFactory = Timer Function(
  Duration duration,
  void Function() callback,
);

class PushController extends ChangeNotifier with WidgetsBindingObserver {
  PushController({
    required this.session,
    required this.profile,
    required this.store,
    required this.messaging,
    required this.devices,
    required this.notifications,
    this.platform = 'android',
    PushTimerFactory? timerFactory,
  }) : _timerFactory = timerFactory ?? Timer.new {
    _registration = PushRegistration(this);
    _messages = PushMessages(this);
  }

  static const String permissionSheetKey = 'push_permission_sheet_shown';
  static const String pendingTokenDeletionKey = 'push_token_deletion_pending';

  final SessionController session;
  final ProfileController profile;
  final SecureStore store;
  final PushMessaging messaging;
  final PushDeviceService devices;
  final NotificationsController notifications;
  final String platform;
  final PushTimerFactory _timerFactory;
  late final PushRegistration _registration;
  late final PushMessages _messages;

  StreamSubscription<String>? _tokenSubscription;
  StreamSubscription<PushMessage>? _messageSubscription;
  StreamSubscription<PushMessage>? _openedSubscription;
  Timer? _bannerTimer;
  bool _started = false;
  bool _disposed = false;
  bool _permissionSheetEligible = false;
  bool _sheetClaimed = false;
  bool _registrationFailed = false;
  bool _registrationInFlight = false;
  bool _explicitSignOut = false;
  bool _screenReaderActive = false;
  SessionStatus? _lastSessionStatus;
  bool _registrationAgain = false;
  String? _registeredKey;
  String? _localToken;
  PushPermissionState _permission = PushPermissionState.unavailable;
  PushMessage? _banner;
  NotificationTarget? _pendingTarget;
  final Set<String> _openedMessages = <String>{};
  Future<void> Function(NotificationTarget target)? _openTarget;

  bool get available => messaging.available;
  PushPermissionState get permission => _permission;
  PushMessage? get banner => _banner;
  bool get permissionSheetEligible => _permissionSheetEligible;
  NotificationTarget? get pendingTarget => _pendingTarget;

  void setScreenReaderActive(bool active) {
    if (_screenReaderActive == active) return;
    _screenReaderActive = active;
    if (active) {
      _bannerTimer?.cancel();
      _bannerTimer = null;
    } else if (_banner != null && _bannerTimer == null) {
      _bannerTimer = _timerFactory(const Duration(seconds: 5), dismissBanner);
    }
  }

  void start() {
    if (_started || _disposed) return;
    _started = true;
    _lastSessionStatus = session.status;
    WidgetsBinding.instance.addObserver(this);
    session.addListener(_sessionChanged);
    profile.addListener(_profileChanged);
    unawaited(_initialize());
  }

  void _profileChanged() => _registration.profileChanged();

  Future<void> _reconcile({bool forceRetry = false}) =>
      _registration.reconcile(forceRetry: forceRetry);

  void _tokenChanged(String token) => _registration.tokenChanged(token);

  void _foregroundMessage(PushMessage message) => _messages.foreground(message);

  void _openedMessage(PushMessage message) => _messages.opened(message);

  Future<void> _openPendingIfReady() => _messages.openPendingIfReady();

  void dismissBanner() => _messages.dismissBanner();

  void openBanner() => _messages.openBanner();

  Future<void> _initialize() async {
    try {
      await messaging.initialize();
    } catch (_) {
      return;
    }
    if (_disposed || !messaging.available) {
      _notify();
      return;
    }
    _tokenSubscription = messaging.onTokenRefresh.listen(_tokenChanged);
    _messageSubscription = messaging.onMessage.listen(_foregroundMessage);
    _openedSubscription = messaging.onMessageOpenedApp.listen(_openedMessage);
    try {
      _permission = await messaging.permissionState();
      final PushMessage? initial = await messaging.getInitialMessage();
      if (initial != null) _openedMessage(initial);
    } catch (_) {}
    if (_disposed) return;
    _notify();
    unawaited(_retryTokenDeletion());
    unawaited(_reconcile());
  }

  void setTargetOpener(
    Future<void> Function(NotificationTarget target) opener,
  ) {
    _openTarget = opener;
    unawaited(_openPendingIfReady());
  }

  Future<bool> claimPermissionSheet() async {
    if (!_permissionSheetEligible || _sheetClaimed || _disposed) return false;
    _sheetClaimed = true;
    try {
      if (await store.read(permissionSheetKey) == '1') return false;
      await store.write(permissionSheetKey, '1');
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> requestPermission() async {
    if (!messaging.available) return;
    try {
      _permission = await messaging.requestPermission();
    } catch (_) {
      return;
    }
    _permissionSheetEligible = false;
    _notify();
    if (_permission == PushPermissionState.granted) {
      await _reconcile();
    }
  }

  Future<void> beforeSignOut() async {
    final Session? current = session.session;
    if (current == null) return;
    _explicitSignOut = true;
    dismissBanner();
    String? token = _localToken;
    if (token == null && messaging.available) {
      // An earlier run may have registered this phone before this one did.
      try {
        token = await messaging.getToken();
      } catch (_) {}
    }
    _pendingTarget = null;
    _localToken = null;
    _registeredKey = null;
    _registrationFailed = false;
    if (!messaging.available) return;
    await Future.wait<void>(<Future<void>>[
      if (token != null) devices.remove(token: token).catchError((Object _) {}),
      // Also clears this account's cards from the phone.
      _deleteToken(),
    ]);
  }

  /// Without a connection the token survives, and this phone would keep getting
  /// the notifications of the account that left. The next start tries again.
  Future<void> _deleteToken() async {
    try {
      await store.write(pendingTokenDeletionKey, '1');
    } catch (_) {}
    try {
      await messaging.deleteToken();
      await store.delete(pendingTokenDeletionKey);
    } catch (_) {}
  }

  Future<void> _retryTokenDeletion() async {
    if (session.status != SessionStatus.signedOut) return;
    try {
      if (await store.read(pendingTokenDeletionKey) != '1') return;
    } catch (_) {
      return;
    }
    if (session.status == SessionStatus.signedOut) await _deleteToken();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_disposed) {
      unawaited(_retryOnResume());
    }
  }

  Future<void> _retryOnResume() async {
    if (!messaging.available) return;
    try {
      _permission = await messaging.permissionState();
    } catch (_) {}
    await _retryTokenDeletion();
    await _reconcile(forceRetry: true);
  }

  void _sessionChanged() {
    if (_disposed) return;
    final SessionStatus previous = _lastSessionStatus ?? session.status;
    final SessionStatus current = session.status;
    _lastSessionStatus = current;
    if (previous == SessionStatus.signedIn &&
        current == SessionStatus.signedOut) {
      dismissBanner();
      if (_explicitSignOut) {
        _pendingTarget = null;
      } else if (messaging.available) {
        unawaited(_deleteToken());
      }
      _localToken = null;
      _registeredKey = null;
      _permissionSheetEligible = false;
      _notify();
      return;
    }
    if (current == SessionStatus.signedOut && previous != current) {
      unawaited(_retryTokenDeletion());
    }
    if (!session.isSignedIn) return;
    _explicitSignOut = false;
    unawaited(_reconcile());
    unawaited(_openPendingIfReady());
  }

  String _accountTokenKey(Session current, String token) =>
      '${current.user.id}:$token';

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    session.removeListener(_sessionChanged);
    profile.removeListener(_profileChanged);
    WidgetsBinding.instance.removeObserver(this);
    _bannerTimer?.cancel();
    unawaited(_tokenSubscription?.cancel());
    unawaited(_messageSubscription?.cancel());
    unawaited(_openedSubscription?.cancel());
    super.dispose();
  }
}

Future<void> openNotificationTargetWithRouter(
  GoRouter router,
  NotificationTarget target,
) async {
  openNotificationTarget(router, target);
}
