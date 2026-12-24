class AppConfig {
  const AppConfig({
    this.apiBaseUrlOverride,
    this.webBaseUrlOverride,
    this.googleServerClientIdOverride,
    this.firebaseApiKeyOverride,
    this.firebaseAppIdOverride,
    this.firebaseSenderIdOverride,
    this.firebaseProjectIdOverride,
  });

  final String? apiBaseUrlOverride;
  final String? webBaseUrlOverride;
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
