import 'package:flutter/foundation.dart';

/// Configuración centralizada de la URL base del backend.
///
/// Se puede sobrescribir al compilar o ejecutar con:
/// `--dart-define=API_URL=http://192.168.1.10:8080`
class ApiConfig {
  const ApiConfig._();

  static const String _envApiUrl = String.fromEnvironment('API_URL');

  static String get baseUrl {
    final configured = _envApiUrl.trim();
    if (configured.isNotEmpty) {
      return configured.endsWith('/')
          ? configured.substring(0, configured.length - 1)
          : configured;
    }

    if (kIsWeb) {
      return 'http://localhost:8080';
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8080';
    }
    return 'http://localhost:8080';
  }
}
