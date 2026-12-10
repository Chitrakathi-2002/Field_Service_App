import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/secure_storage.dart';
import 'auth_models.dart';

class AuthRepository {
  final ApiClient apiClient;
  final SecureStorageService storage;

  AuthRepository({
    required this.apiClient,
    required this.storage,
  });

  Future<UserProfile> login({
    required String email,
    required String password,
  }) async {
    final res = await apiClient.post(
      ApiEndpoints.login,
      data: {'email': email.trim(), 'password': password},
    );
    final session = AuthSession.fromJson(res['data'] as Map<String, dynamic>);
    await storage.saveTokens(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
    );
    return session.user;
  }

  Future<UserProfile?> restoreSession() async {
    final token = await storage.getAccessToken();
    if (token == null || token.isEmpty) return null;
    try {
      final res = await apiClient.get(ApiEndpoints.me);
      return UserProfile.fromJson(res['data'] as Map<String, dynamic>);
    } catch (_) {
      await storage.clearTokens();
      return null;
    }
  }

  Future<void> logout() async {
    await storage.clearTokens();
  }
}
