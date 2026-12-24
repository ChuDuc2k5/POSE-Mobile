// ignore_for_file: depend_on_referenced_packages

import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/app/app.dart';
import 'package:pose_mobile/app/dependencies.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/core/storage/secure_store.dart';
import 'package:pose_mobile/features/auth/controllers/session_controller.dart';
import 'package:pose_mobile/features/auth/models/role.dart';
import 'package:pose_mobile/features/auth/models/session.dart';
import 'package:pose_mobile/features/auth/models/user.dart';
import 'package:pose_mobile/features/auth/services/auth_api_service.dart';
import 'package:pose_mobile/features/auth/services/email_inbox_launcher.dart';
import 'package:pose_mobile/features/auth/services/facebook_auth_service.dart';
import 'package:pose_mobile/features/auth/services/google_auth_service.dart';
import 'package:pose_mobile/features/auth/services/session_storage.dart';
import 'package:pose_mobile/features/push/services/push_messaging.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import 'test_doubles.dart' as existing;

import 'package:pose_mobile/features/messages/services/messages_realtime.dart';

typedef HarnessRequestHandler = Future<ResponseBody> Function(
  RequestOptions options,
);

class MemorySecureStore implements SecureStore {
  final Map<String, String> values = <String, String>{};
  bool throwOnClear = false;
  bool throwOnWrite = false;

  @override
  Future<String?> read(String key) async {
    return values[key];
  }

  @override
  Future<void> write(String key, String value) async {
    if (throwOnWrite) {
      throw StateError('write failed');
    }
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    if (throwOnClear) {
      throw StateError('clear failed');
    }
    values.remove(key);
  }
}

class RecordingHttpClientAdapter implements HttpClientAdapter {
  RecordingHttpClientAdapter(HarnessRequestHandler initialHandler)
    : handler = initialHandler {
    delegate = existing.FakeHttpAdapter(
      (RequestOptions options) => handler(options),
    );
  }

  HarnessRequestHandler handler;
  late final existing.FakeHttpAdapter delegate;

  List<RequestOptions> get requests => delegate.requests;
  final List<RequestOptions> catalogueRequests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.path.startsWith('/catalog/') ||
        options.path.startsWith('/mobile/catalog/') ||
        options.path.startsWith('/properties/')) {
      catalogueRequests.add(options);
    }
    return delegate.fetch(options, requestStream, cancelFuture);
  }

  @override
  void close({bool force = false}) {}
}

class RecordingGoogleProvider implements GoogleIdentityProvider {
  String? idToken = 'google-id-token';
  Object? authenticateError;
  Completer<String?>? authenticateCompleter;
  int initializeCalls = 0;
  int authenticateCalls = 0;
  int signOutCalls = 0;

  @override
  Future<void> initialize(String serverClientId) async {
    initializeCalls++;
  }

  @override
  Future<String?> authenticate() async {
    authenticateCalls++;
    final Completer<String?>? pending = authenticateCompleter;
    if (pending != null) {
      return pending.future;
    }
    final Object? error = authenticateError;
    if (error != null) {
      throw error;
    }
    return idToken;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
  }
}

class RecordingWebAuthenticator implements WebAuthenticator {
  String callback = 'terava://auth-callback?code=facebook-code';
  Object? error;
  Completer<String>? authenticateCompleter;
  int calls = 0;
  String? url;
  String? callbackUrlScheme;

  @override
  Future<String> authenticate({
    required String url,
    required String callbackUrlScheme,
  }) async {
    calls++;
    this.url = url;
    this.callbackUrlScheme = callbackUrlScheme;
    final Completer<String>? pending = authenticateCompleter;
    if (pending != null) {
      return pending.future;
    }
    final Object? failure = error;
    if (failure != null) {
      throw failure;
    }
    return callback;
  }
}

class RecordingInboxLauncher implements EmailInboxLauncher {
  Object? error;
  int calls = 0;

  @override
  Future<void> open() async {
    calls++;
    final Object? failure = error;
    if (failure != null) {
      throw failure;
    }
  }
}

class RecordingUrlLauncherPlatform extends UrlLauncherPlatform {
  final List<String> launchedUrls = <String>[];
  bool launchResult = true;

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> canLaunch(String url) async => launchResult;

  @override
  Future<bool> launch(
    String url, {
    required bool useSafariVC,
    required bool useWebView,
    required bool enableJavaScript,
    required bool enableDomStorage,
    required bool universalLinksOnly,
    required Map<String, String> headers,
    String? webOnlyWindowName,
  }) async {
    launchedUrls.add(url);
    return launchResult;
  }
}

class AppHarness {
  AppHarness({
    HarnessRequestHandler? handler,
    DateTime? now,
    Session? initialSession,
    RecordingGoogleProvider? googleProvider,
    RecordingWebAuthenticator? webAuthenticator,
    RecordingInboxLauncher? inboxLauncher,
    PushMessaging? pushMessaging,
    MessagesRealtime? messagesRealtime,
  }) : clockValue = (now ?? DateTime.utc(2026, 12, 22)).toUtc(),
       googleProvider = googleProvider ?? RecordingGoogleProvider(),
       webAuthenticator = webAuthenticator ?? RecordingWebAuthenticator(),
       inboxLauncher = inboxLauncher ?? RecordingInboxLauncher() {
    if (initialSession != null) {
      store.values[SessionStorage.key] = jsonEncode(initialSession.toJson());
    }
    adapter = RecordingHttpClientAdapter(handler ?? _defaultHandler);
    final Dio dio = Dio()..httpClientAdapter = adapter;
    final AppConfig config = const AppConfig();
    client = ApiClient(dio, config);
    auth = AuthApiService(client);
    storage = SessionStorage(store);
    sessions = SessionController(
      storage,
      api: auth,
      googleSignOut: this.googleProvider.signOut,
    );
    dependencies = AppDependencies(
      pushMessaging: pushMessaging,
      messagesRealtime: messagesRealtime ?? OfflineMessagesRealtime(),
      config: config,
      api: client,
      auth: auth,
      sessions: sessions,
      google: GoogleAuthService(this.googleProvider, auth, config),
      facebook: FacebookAuthService(auth, this.webAuthenticator),
      emailInbox: this.inboxLauncher,
      store: store,
    );
    urlLauncher = RecordingUrlLauncherPlatform();
    previousUrlLauncher = UrlLauncherPlatform.instance;
    UrlLauncherPlatform.instance = urlLauncher;
  }

  final DateTime clockValue;
  final MemorySecureStore store = MemorySecureStore();
  final RecordingGoogleProvider googleProvider;
  final RecordingWebAuthenticator webAuthenticator;
  final RecordingInboxLauncher inboxLauncher;
  late final RecordingHttpClientAdapter adapter;
  late final ApiClient client;
  late final AuthApiService auth;
  late final SessionStorage storage;
  late final SessionController sessions;
  late final AppDependencies dependencies;
  late final RecordingUrlLauncherPlatform urlLauncher;
  late final UrlLauncherPlatform previousUrlLauncher;

  DateTime clock() => clockValue;

  List<RequestOptions> get catalogueRequests => adapter.catalogueRequests;

  Future<void> pump(WidgetTester tester) async {
    unawaited(sessions.restore());
    await tester.pumpWidget(
      TeravaApp(key: UniqueKey(), dependencies: dependencies),
    );
    await tester.pumpAndSettle();
  }

  void dispose() {
    UrlLauncherPlatform.instance = previousUrlLauncher;
    sessions.dispose();
  }
}

Future<ResponseBody> _defaultHandler(RequestOptions options) async {
  if (options.path == '/notifications') {
    return jsonResponse(<String, dynamic>{
      'items': <dynamic>[],
      'nextCursor': null,
      'unreadCount': 0,
    });
  }
  if (options.path == '/conversations/unread-count') {
    return jsonResponse(<String, dynamic>{'total': 0});
  }
  if (options.path == '/mobile/catalog/home') {
    return jsonResponse(<String, dynamic>{
      'total': 0,
      'types': <dynamic>[],
      'projects': <dynamic>[],
      'latest': <dynamic>[],
      'rent': <dynamic>[],
    });
  }
  if (options.path == '/mobile/catalog/suggest') {
    return jsonResponse(<String, dynamic>{
      'projects': <dynamic>[],
      'areas': <dynamic>[],
      'properties': <dynamic>[],
    });
  }
  if (options.path == '/mobile/catalog/search') {
    return jsonResponse(<String, dynamic>{
      'items': <dynamic>[],
      'total': 0,
      'page': 1,
      'pageSize': 12,
    });
  }
  if (options.path == '/customer/favorites/status') {
    return jsonResponse(<String, dynamic>{'ids': <String>[]});
  }
  return jsonResponse(<String, String>{'message': 'ok'});
}

ResponseBody jsonResponse(Object body, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>['application/json'],
    },
  );
}

ResponseBody textResponse(String body, {int statusCode = 200}) {
  return ResponseBody.fromString(body, statusCode);
}

Map<String, dynamic> sessionJson({
  String role = 'User',
  String accessToken = 'access-token',
  String refreshToken = 'refresh-token',
  String email = 'user@example.com',
  String name = 'Minh Anh',
  num expiresIn = 3600,
}) {
  return <String, dynamic>{
    'accessToken': accessToken,
    'refreshToken': refreshToken,
    'expiresIn': expiresIn,
    'role': role,
    'user': <String, String>{'id': 'user-1', 'email': email, 'name': name},
  };
}

Session storedSession({
  DateTime? expiresAt,
  UserRole role = UserRole.user,
  String accessToken = 'access-token',
  String refreshToken = 'refresh-token',
}) {
  return Session(
    accessToken: accessToken,
    refreshToken: refreshToken,
    expiresAt: expiresAt ?? DateTime.utc(2027),
    role: role,
    user: const AuthUser(
      id: 'user-1',
      email: 'user@example.com',
      name: 'Minh Anh',
    ),
  );
}
