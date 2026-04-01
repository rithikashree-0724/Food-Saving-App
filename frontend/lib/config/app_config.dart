import 'package:flutter/foundation.dart';

class AppConfig {
  static const String _compiledServerOrigin = String.fromEnvironment('SERVER_ORIGIN');

  // Priority:
  // 1) --dart-define=SERVER_ORIGIN=...
  // 2) Web default: localhost backend
  // 3) Mobile default: LAN backend
  static String get serverOrigin {
    final fromDefine = _compiledServerOrigin.trim();
    if (fromDefine.isNotEmpty) {
      return _normalizeOrigin(fromDefine);
    }
    if (kIsWeb) {
      return 'http://localhost:3000';
    }
    return 'http://10.11.71.183:3000';
  }

  static String get apiBaseUrl => '$serverOrigin/api';
  static String get socketUrl => serverOrigin;

  static String _normalizeOrigin(String origin) {
    if (origin.endsWith('/')) {
      return origin.substring(0, origin.length - 1);
    }
    return origin;
  }
}
