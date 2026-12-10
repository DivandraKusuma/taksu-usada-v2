import 'package:flutter/foundation.dart';

/// Alamat API backend Laravel.
///
/// Atur saat menjalankan:
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000/api
///
/// Bawaan: emulator Android memakai 10.0.2.2, web/desktop memakai localhost.
class AppConfig {
  static const String _fromEnv = String.fromEnvironment('API_BASE_URL');

  static String get apiBaseUrl {
    if (_fromEnv.isNotEmpty) return _fromEnv;
    if (kIsWeb) return 'http://localhost:8000/api';
    if (defaultTargetPlatform == TargetPlatform.android) return 'http://10.0.2.2:8000/api';
    return 'http://localhost:8000/api';
  }

  static const Duration timeout = Duration(seconds: 40);
}
