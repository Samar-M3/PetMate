class AppConfig {
  static const String appName = 'PetMate';
  static const String appVersion = '1.0.0';

  /// Hosted Render backend URL
  static const String defaultBaseUrl = 'https://petmate-58qo.onrender.com/api';

  static const int backendPort = 5000;

  // Override anytime for local testing with:
  //   flutter run --dart-define=API_BASE_URL=http://localhost:5000/api
  //   flutter run --dart-define=BACKEND_HOST=localhost
  static String get baseUrl {
    const fromBaseUrl = String.fromEnvironment('API_BASE_URL');
    if (fromBaseUrl.isNotEmpty) {
      return fromBaseUrl.endsWith('/')
          ? fromBaseUrl.substring(0, fromBaseUrl.length - 1)
          : fromBaseUrl;
    }

    const fromHost = String.fromEnvironment('BACKEND_HOST');
    if (fromHost.isNotEmpty) {
      return 'http://$fromHost:$backendPort/api';
    }

    return defaultBaseUrl;
  }

  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);
}
