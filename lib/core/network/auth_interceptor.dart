import 'package:dio/dio.dart';

import '../constants/api_endpoints.dart';
import '../storage/secure_storage.dart';

class AuthInterceptor extends Interceptor {
  final SecureStorageService storage;
  final Dio _refreshDio;
  final void Function()? onSessionExpired;

  AuthInterceptor({
    required this.storage,
    required String baseUrl,
    this.onSessionExpired,
  }) : _refreshDio = Dio(BaseOptions(baseUrl: baseUrl));

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await storage.getAccessToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    final isAuthEndpoint = err.requestOptions.path.contains(ApiEndpoints.login) ||
        err.requestOptions.path.contains(ApiEndpoints.refresh);

    if (statusCode == 401 && !isAuthEndpoint && err.requestOptions.extra['retried'] != true) {
      final refreshToken = await storage.getRefreshToken();
      if (refreshToken != null && refreshToken.isNotEmpty) {
        try {
          final refreshRes = await _refreshDio.post(
            ApiEndpoints.refresh,
            data: {'refresh_token': refreshToken},
          );
          final data = refreshRes.data['data'] as Map<String, dynamic>;
          final newAccess = data['access_token'] as String;
          final newRefresh = data['refresh_token'] as String;
          await storage.saveTokens(accessToken: newAccess, refreshToken: newRefresh);

          final retryOptions = err.requestOptions;
          retryOptions.extra['retried'] = true;
          retryOptions.headers['Authorization'] = 'Bearer $newAccess';
          final response = await _refreshDio.fetch(retryOptions);
          return handler.resolve(response);
        } catch (_) {
          await storage.clearTokens();
          onSessionExpired?.call();
        }
      } else {
        await storage.clearTokens();
        onSessionExpired?.call();
      }
    }
    handler.next(err);
  }
}
