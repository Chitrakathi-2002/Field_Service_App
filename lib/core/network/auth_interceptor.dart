import 'package:dio/dio.dart';

import '../constants/api_endpoints.dart';
import '../storage/secure_storage.dart';

/// Adds the bearer token and transparently rotates it on 401.
///
/// The backend rotates refresh tokens and treats a replayed one as theft, so concurrent 401s
/// must share a single refresh call; [_refreshing] makes the refresh single-flight.
class AuthInterceptor extends QueuedInterceptor {
  final SecureStorageService storage;
  final Dio _refreshDio;
  final void Function()? onSessionExpired;
  Future<String?>? _refreshing;

  AuthInterceptor({required this.storage, required String baseUrl, this.onSessionExpired})
    : _refreshDio = Dio(BaseOptions(baseUrl: baseUrl));

  static bool _isPublicAuthPath(String path) =>
      path.contains(ApiEndpoints.login) ||
      path.contains(ApiEndpoints.refresh) ||
      path.contains(ApiEndpoints.register) ||
      path.contains(ApiEndpoints.forgotPassword) ||
      path.contains(ApiEndpoints.resetPassword);

  /// An administrator deactivated the account while this person was signed in.
  static bool _isAccountClosed(Response<dynamic>? response) {
    final body = response?.data;
    final error = body is Map ? body['error'] : null;
    final code = error is Map ? error['code'] : null;
    return response?.statusCode == 403 &&
        (code == 'ACCOUNT_INACTIVE' || code == 'ACCOUNT_NOT_ACTIVE');
  }

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    if (!_isPublicAuthPath(options.path)) {
      final token = await storage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final request = err.requestOptions;
    if (!_isPublicAuthPath(request.path) && _isAccountClosed(err.response)) {
      await _expire();
      return handler.next(err);
    }
    final eligible =
        err.response?.statusCode == 401 &&
        !_isPublicAuthPath(request.path) &&
        request.extra['retried'] != true;
    if (!eligible) return handler.next(err);

    // If another request already refreshed while this one was in flight, reuse that token.
    final sentToken = (request.headers['Authorization'] as String?)?.replaceFirst('Bearer ', '');
    final storedToken = await storage.getAccessToken();
    final String? newAccess;
    if (storedToken != null && storedToken.isNotEmpty && storedToken != sentToken) {
      newAccess = storedToken;
    } else {
      newAccess = await (_refreshing ??= _refresh().whenComplete(() => _refreshing = null));
    }
    if (newAccess == null) return handler.next(err);

    try {
      request.extra['retried'] = true;
      request.headers['Authorization'] = 'Bearer $newAccess';
      final response = await _refreshDio.fetch<dynamic>(request);
      return handler.resolve(response);
    } on DioException catch (retryErr) {
      return handler.next(retryErr);
    }
  }

  /// Returns the new access token, or null if the session is over.
  Future<String?> _refresh() async {
    final refreshToken = await storage.getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      await _expire();
      return null;
    }
    try {
      final res = await _refreshDio.post<Map<String, dynamic>>(
        ApiEndpoints.refresh,
        data: {'refresh_token': refreshToken},
      );
      final data = res.data?['data'] as Map<String, dynamic>?;
      final access = data?['access_token'] as String?;
      final refresh = data?['refresh_token'] as String?;
      if (access == null || refresh == null) {
        await _expire();
        return null;
      }
      await storage.saveTokens(accessToken: access, refreshToken: refresh);
      return access;
    } on DioException catch (e) {
      // Only a definitive rejection ends the session; a network blip keeps the tokens.
      final code = e.response?.statusCode;
      if (code == 401 || code == 403) await _expire();
      return null;
    }
  }

  Future<void> _expire() async {
    await storage.clearTokens();
    onSessionExpired?.call();
  }
}
