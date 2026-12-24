import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../core/config/app_config.dart';
import '../core/network/api_client.dart';
import '../core/storage/secure_store.dart';
import '../features/auth/controllers/session_controller.dart';
import '../features/auth/services/auth_api_service.dart';
import '../features/auth/services/email_inbox_launcher.dart';
import '../features/auth/services/facebook_auth_service.dart';
import '../features/auth/services/google_auth_service.dart';
import '../features/auth/services/session_storage.dart';
import '../features/appointment/services/appointment_service.dart';
import '../features/property/controllers/favorites_controller.dart';
import '../features/property/services/property_service.dart';
import '../features/assistant/controllers/chat_controller.dart';
import '../features/assistant/controllers/history_controller.dart';
import '../features/assistant/services/assistant_service.dart';
import '../features/account/controllers/profile_controller.dart';
import '../features/account/services/account_service.dart';
import '../features/notifications/controllers/notifications_controller.dart';
import '../features/notifications/services/notifications_service.dart';
import '../features/push/controllers/push_controller.dart';
import '../features/push/services/push_device_service.dart';
import '../features/push/services/push_messaging.dart';
import '../features/push/services/push_settings_launcher.dart';

class AppDependencies {
  factory AppDependencies({
    required AppConfig config,
    required ApiClient api,
    required AuthApiService auth,
    required SessionController sessions,
    required GoogleAuthService google,
    required FacebookAuthService facebook,
    required EmailInboxLauncher emailInbox,
    SecureStore? store,
    AppointmentService? appointments,
    PropertyService? properties,
    FavoritesController? favorites,
    AssistantService? assistant,
    ChatController? chat,
    HistoryController? history,
    AccountService? account,
    ProfileController? profile,
    NotificationsController? notifications,
    PushMessaging? pushMessaging,
    PushDeviceService? pushDevices,
    PushController? push,
    PushSettingsLauncher? pushSettingsLauncher,
  }) {
    final SecureStore resolvedStore =
        store ?? FlutterSecureStore(const FlutterSecureStorage());
    final PropertyService resolvedProperties =
        properties ?? PropertyService(api, config);
    final AssistantService resolvedAssistant =
        assistant ?? AssistantService(api);
    final AccountService resolvedAccount = account ?? AccountService(api);
    final PushMessaging resolvedPushMessaging =
        pushMessaging ?? FirebasePushMessaging(config);
    final PushDeviceService resolvedPushDevices =
        pushDevices ?? PushDeviceService(api);
    final ProfileController resolvedProfile =
        profile ?? ProfileController(resolvedAccount, sessions);
    final NotificationsController resolvedNotifications =
        notifications ?? NotificationsController(NotificationsService(api));
    final PushController resolvedPush =
        push ??
        PushController(
          session: sessions,
          profile: resolvedProfile,
          store: resolvedStore,
          messaging: resolvedPushMessaging,
          devices: resolvedPushDevices,
          notifications: resolvedNotifications,
          platform: defaultTargetPlatform == TargetPlatform.iOS
              ? 'ios'
              : 'android',
        );
    sessions.beforeSignOut = resolvedPush.beforeSignOut;
    final FavoritesController resolvedFavorites =
        favorites ?? FavoritesController(resolvedProperties);
    final HistoryController resolvedHistory =
        history ??
        HistoryController(
          resolvedAssistant,
          resolvedStore,
          userId: () => sessions.session?.user.id ?? '',
        );
    late final ChatController resolvedChat;
    resolvedChat =
        chat ??
        ChatController(
          resolvedAssistant,
          onFavoriteSaved: (List<String> ids) {
            resolvedFavorites.load(ids, force: true);
          },
          onHistoryChanged: resolvedHistory.load,
          onSessionGone: resolvedHistory.remove,
        );
    return AppDependencies._(
      config: config,
      api: api,
      auth: auth,
      sessions: sessions,
      google: google,
      facebook: facebook,
      emailInbox: emailInbox,
      store: resolvedStore,
      appointments: appointments ?? AppointmentService(api),
      properties: resolvedProperties,
      favorites: resolvedFavorites,
      assistant: resolvedAssistant,
      chat: resolvedChat,
      history: resolvedHistory,
      account: resolvedAccount,
      profile: resolvedProfile,
      notifications: resolvedNotifications,
      pushMessaging: resolvedPushMessaging,
      pushDevices: resolvedPushDevices,
      push: resolvedPush,
      pushSettingsLauncher:
          pushSettingsLauncher ?? const AndroidPushSettingsLauncher(),
    );
  }

  AppDependencies._({
    required this.config,
    required this.api,
    required this.auth,
    required this.sessions,
    required this.google,
    required this.facebook,
    required this.emailInbox,
    required this.store,
    required this.appointments,
    required this.properties,
    required this.favorites,
    required this.assistant,
    required this.chat,
    required this.history,
    required this.account,
    required this.profile,
    required this.notifications,
    required this.pushMessaging,
    required this.pushDevices,
    required this.push,
    required this.pushSettingsLauncher,
  });

  final AppConfig config;
  final ApiClient api;
  final AuthApiService auth;
  final SessionController sessions;
  final GoogleAuthService google;
  final FacebookAuthService facebook;
  final EmailInboxLauncher emailInbox;
  final SecureStore store;
  final AppointmentService appointments;
  final PropertyService properties;
  final FavoritesController favorites;
  final AssistantService assistant;
  final ChatController chat;
  final HistoryController history;
  final AccountService account;
  final ProfileController profile;
  final NotificationsController notifications;
  final PushMessaging pushMessaging;
  final PushDeviceService pushDevices;
  final PushController push;
  final PushSettingsLauncher pushSettingsLauncher;

  factory AppDependencies.create() {
    const AppConfig config = AppConfig();
    final SecureStore store = FlutterSecureStore(const FlutterSecureStorage());
    final SessionStorage sessionStorage = SessionStorage(store);
    final ApiClient authClient = ApiClient(Dio(), config);
    final AuthApiService auth = AuthApiService(authClient);
    final GoogleAuthService google = GoogleAuthService(
      GoogleSignInProvider(GoogleSignIn.instance),
      auth,
      config,
    );
    final SessionController sessions = SessionController(
      sessionStorage,
      api: auth,
      googleSignOut: google.signOut,
    );
    final ApiClient api = ApiClient(Dio(), config, tokenProvider: sessions);
    final PropertyService properties = PropertyService(api, config);
    return AppDependencies(
      config: config,
      api: api,
      auth: auth,
      sessions: sessions,
      google: google,
      facebook: FacebookAuthService(auth, const FlutterWebAuthenticator()),
      emailInbox: const PlatformEmailInboxLauncher(),
      store: store,
      properties: properties,
      favorites: FavoritesController(properties),
    );
  }
}
