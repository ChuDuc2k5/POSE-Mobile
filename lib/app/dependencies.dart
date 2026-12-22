import 'package:dio/dio.dart';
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

class AppDependencies {
  AppDependencies({
    required this.config,
    required this.api,
    required this.auth,
    required this.sessions,
    required this.google,
    required this.facebook,
    required this.emailInbox,
    SecureStore? store,
    AppointmentService? appointments,
    PropertyService? properties,
    FavoritesController? favorites,
  }) : store = store ?? FlutterSecureStore(const FlutterSecureStorage()),
       appointments = appointments ?? AppointmentService(api),
       properties = properties ?? PropertyService(api, config),
       favorites =
           favorites ??
           FavoritesController(properties ?? PropertyService(api, config));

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
