class AppConfig {
  const AppConfig({
    this.apiBaseUrlOverride,
    this.webBaseUrlOverride,
    this.googleServerClientIdOverride,
  });

  final String? apiBaseUrlOverride;
  final String? webBaseUrlOverride;
  final String? googleServerClientIdOverride;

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
}
