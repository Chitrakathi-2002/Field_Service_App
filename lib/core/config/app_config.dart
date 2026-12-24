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

  /// The colour theme (v1, v2...). Empty means the standard one; see AppThemeVersion.
  static const String appTheme = String.fromEnvironment('APP_THEME');

  static const String appName = 'FIELD SERVICE';

  /// Map tiles. Production uses the self-hosted OSM tile server (MAP_TILE_URL); the public
  /// openstreetmap.org server is acceptable only for light development use.
  static const String _envMapTileUrl = String.fromEnvironment('MAP_TILE_URL');
  static String get mapTileUrl => _envMapTileUrl.isNotEmpty
      ? _envMapTileUrl
      : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  /// Identifies the app to the tile server, as the OSM tile usage policy requires.
  static const String mapUserAgentPackage = 'com.fieldservice.field_service_app';
}
