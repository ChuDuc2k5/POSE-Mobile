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

class AppDependencies {
  AppDependencies({
    required this.config,
    required this.api,
    required this.auth,
    required this.sessions,
    required this.google,
    required this.facebook,
    required this.emailInbox,
  });

  final AppConfig config;
  final ApiClient api;
  final AuthApiService auth;
  final SessionController sessions;
  final GoogleAuthService google;
  final FacebookAuthService facebook;
  final EmailInboxLauncher emailInbox;

  factory AppDependencies.create() {
    const AppConfig config = AppConfig();
    final SessionStorage sessionStorage = SessionStorage(
      FlutterSecureStore(const FlutterSecureStorage()),
    );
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
    return AppDependencies(
      config: config,
      api: api,
      auth: auth,
      sessions: sessions,
      google: google,
      facebook: FacebookAuthService(auth, const FlutterWebAuthenticator()),
      emailInbox: const PlatformEmailInboxLauncher(),
    );
  }
}
