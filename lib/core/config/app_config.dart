class AppConfig {
  const AppConfig({
    this.apiBaseUrlOverride,
    this.webBaseUrlOverride,
    this.realtimeUrlOverride,
    this.googleServerClientIdOverride,
    this.firebaseApiKeyOverride,
    this.firebaseAppIdOverride,
    this.firebaseSenderIdOverride,
    this.firebaseProjectIdOverride,
  });

  final String? apiBaseUrlOverride;
  final String? webBaseUrlOverride;
  final String? realtimeUrlOverride;
  final String? googleServerClientIdOverride;
  final String? firebaseApiKeyOverride;
  final String? firebaseAppIdOverride;
  final String? firebaseSenderIdOverride;
  final String? firebaseProjectIdOverride;

  String get apiBaseUrl {
    return apiBaseUrlOverride ??
        const String.fromEnvironment(
          'API_BASE_URL',
          defaultValue: 'https://terava.vercel.app/api',
        );
  }

  String get webBaseUrl {
    return webBaseUrlOverride ??
        const String.fromEnvironment(
          'WEB_BASE_URL',
          defaultValue: 'https://terava.vercel.app',
        );
  }

  /// Where instant messages connect. The website's address only forwards plain
  /// requests, so the hosted app talks to the server's own address.
  String get realtimeUrl {
    final String configured =
        realtimeUrlOverride ??
        const String.fromEnvironment('REALTIME_URL', defaultValue: '');
    if (configured.isNotEmpty) return configured;
    final Uri api = Uri.parse(apiBaseUrl);
    if (api.host == 'terava.vercel.app') {
      return 'https://pose-api-bqen.onrender.com';
    }
    return api.origin;
  }

  String get googleServerClientId {
    return googleServerClientIdOverride ??
        const String.fromEnvironment(
          'GOOGLE_SERVER_CLIENT_ID',
          defaultValue: '535380800390-t2cc22ajk8ldkhutr4nd2bjanqklgsoh.apps.googleusercontent.com',
        );
  }

  String get firebaseApiKey =>
      firebaseApiKeyOverride ??
      const String.fromEnvironment('FIREBASE_API_KEY', defaultValue: '');

  String get firebaseAppId =>
      firebaseAppIdOverride ??
      const String.fromEnvironment('FIREBASE_APP_ID', defaultValue: '');

  String get firebaseSenderId =>
      firebaseSenderIdOverride ??
      const String.fromEnvironment('FIREBASE_SENDER_ID', defaultValue: '');

  String get firebaseProjectId =>
      firebaseProjectIdOverride ??
      const String.fromEnvironment('FIREBASE_PROJECT_ID', defaultValue: '');

  bool get hasFirebaseConfiguration =>
      firebaseApiKey.isNotEmpty &&
      firebaseAppId.isNotEmpty &&
      firebaseSenderId.isNotEmpty &&
      firebaseProjectId.isNotEmpty;
}
