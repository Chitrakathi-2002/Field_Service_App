import 'package:flutter/foundation.dart';

/// Public application configuration injected by `tool/run_flutter.ps1` (with safe local defaults).
class AppConfig {
  const AppConfig._();

  static const String _envApiBaseUrl = String.fromEnvironment('API_BASE_URL');
  static String get apiBaseUrl => _envApiBaseUrl.isNotEmpty
      ? _envApiBaseUrl
      : (kIsWeb ? 'http://127.0.0.1:8000/api/v1' : 'http://10.0.2.2:8000/api/v1');

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabasePublishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  static const String appEnv = String.fromEnvironment('APP_ENV', defaultValue: 'development');

  static const String appName = 'FIELD SERVICE';
}
