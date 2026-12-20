class AppConfig {
  static const _envHttp = String.fromEnvironment('API_BASE_URL');
  static const _envWs = String.fromEnvironment('WS_URL');

  static String get baseUrl {
    if (_envHttp.isNotEmpty) return _envHttp;
    return 'http://127.0.0.1:8000';
  }

  static String get wsUrl {
    if (_envWs.isNotEmpty) return _envWs;
    final uri = Uri.parse(baseUrl);
    final scheme = uri.scheme == 'https' ? 'wss' : 'ws';
    return uri.replace(scheme: scheme, path: '/ws').toString();
  }
}
