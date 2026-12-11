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

  Future<UserProfile> register({
    required String fullName,
    required String email,
    required String mobileNumber,
    required String password,
    required String confirmPassword,
    required UserRole role,
  }) async {
    final res = await apiClient.post(
      ApiEndpoints.register,
      data: {
        'full_name': fullName.trim(),
        'email': email.trim(),
        'mobile_number': mobileNumber.trim(),
        'password': password,
        'confirm_password': confirmPassword,
        'role': role.apiValue,
      },
    );
    return UserProfile.fromJson(res['data'] as Map<String, dynamic>);
  }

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
      final data = res['data'] as Map<String, dynamic>;
      final supJson = data['assigned_supervisor'] as Map<String, dynamic>?;
      final sup = supJson != null ? SupervisorBrief.fromJson(supJson) : null;
      return UserProfile.fromJson(
        data['user'] as Map<String, dynamic>,
        assignedSupervisor: sup,
      );
    } catch (_) {
      await storage.clearTokens();
      return null;
    }
  }

  Future<void> logout() async {
    try {
      final refreshToken = await storage.getRefreshToken();
      await apiClient.post(
        ApiEndpoints.logout,
        data: refreshToken != null ? {'refresh_token': refreshToken} : null,
      );
    } catch (_) {
      // Clear local tokens even if server revocation fails
    } finally {
      await storage.clearTokens();
    }
  }
}
