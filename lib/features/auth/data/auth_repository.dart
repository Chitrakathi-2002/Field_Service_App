import '../../../core/constants/api_endpoints.dart';
import '../../../core/errors/api_exception.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/secure_storage.dart';
import 'auth_models.dart';

class AuthRepository {
  final ApiClient apiClient;
  final SecureStorageService storage;

  AuthRepository({required this.apiClient, required this.storage});

  Future<UserProfile> login({required String email, required String password}) async {
    final res = await apiClient.post(
      ApiEndpoints.login,
      data: {'email': email.trim(), 'password': password},
    );
    final session = AuthSession.fromJson(res['data'] as Map<String, dynamic>);
    await storage.saveTokens(accessToken: session.accessToken, refreshToken: session.refreshToken);
    return session.user;
  }

  /// Restores the signed-in user on app start.
  ///
  /// Tokens are cleared only when the server definitively rejects them. When offline, the
  /// tokens are kept and the user lands on sign-in until connectivity returns.
  Future<UserProfile?> restoreSession() async {
    final token = await storage.getAccessToken();
    if (token == null || token.isEmpty) return null;
    try {
      final res = await apiClient.get(ApiEndpoints.me);
      return UserProfile.fromJson(res['data'] as Map<String, dynamic>);
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) await storage.clearTokens();
      return null;
    }
  }

  /// Revokes this device's refresh token on the server, then clears local tokens.
  /// Local sign-out always completes, even if the server cannot be reached.
  Future<void> logout() async {
    final refresh = await storage.getRefreshToken();
    try {
      if (refresh != null && refresh.isNotEmpty) {
        await apiClient.post(ApiEndpoints.logout, data: {'refresh_token': refresh});
      }
    } on ApiException {
      // Already expired or offline: the token will lapse on its own.
    } finally {
      await storage.clearTokens();
    }
  }

  Future<String> register({
    required String name,
    required String email,
    required String mobile,
    required String password,
  }) async {
    final res = await apiClient.post(
      ApiEndpoints.register,
      data: {
        'name': name.trim(),
        'email': email.trim(),
        'mobile': mobile.trim(),
        'password': password,
      },
    );
    return (res['data'] as Map<String, dynamic>?)?['message']?.toString() ??
        'Your request has been received.';
  }

  Future<String> forgotPassword(String email) async {
    final res = await apiClient.post(ApiEndpoints.forgotPassword, data: {'email': email.trim()});
    return (res['data'] as Map<String, dynamic>?)?['message']?.toString() ??
        'If the account exists, a reset link is on its way.';
  }

  Future<void> resetPassword({required String token, required String newPassword}) async {
    await apiClient.post(
      ApiEndpoints.resetPassword,
      data: {'token': token.trim(), 'new_password': newPassword},
    );
  }
}
