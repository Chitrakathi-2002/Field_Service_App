import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../errors/api_exception.dart';
import '../storage/secure_storage.dart';
import 'auth_interceptor.dart';

class ApiClient {
  final Dio _dio;

  ApiClient({
    required SecureStorageService storage,
    String? baseUrl,
    void Function()? onSessionExpired,
  }) : _dio = Dio(
         BaseOptions(
           baseUrl: baseUrl ?? AppConfig.apiBaseUrl,
           connectTimeout: const Duration(seconds: 20),
           receiveTimeout: const Duration(seconds: 30),
           headers: const {'Content-Type': 'application/json'},
         ),
       ) {
    _dio.interceptors.add(
      AuthInterceptor(
        storage: storage,
        baseUrl: baseUrl ?? AppConfig.apiBaseUrl,
        onSessionExpired: onSessionExpired,
      ),
    );
  }

  Future<Map<String, dynamic>> get(String path, {Map<String, dynamic>? queryParameters}) async {
    return _guard(() => _dio.get<Map<String, dynamic>>(path, queryParameters: queryParameters));
  }

  Future<Map<String, dynamic>> post(String path, {Object? data}) async {
    return _guard(() => _dio.post<Map<String, dynamic>>(path, data: data));
  }

  Future<Map<String, dynamic>> patch(String path, {Object? data}) async {
    return _guard(() => _dio.patch<Map<String, dynamic>>(path, data: data));
  }

  Future<Map<String, dynamic>> delete(String path) async {
    return _guard(() => _dio.delete<Map<String, dynamic>>(path));
  }

  Future<Map<String, dynamic>> _guard(
    Future<Response<Map<String, dynamic>>> Function() call,
  ) async {
    try {
      final response = await call();
      return response.data ?? <String, dynamic>{};
    } on DioException catch (e) {
      final body = e.response?.data;
      if (body is Map<String, dynamic> && body['error'] is Map<String, dynamic>) {
        final err = body['error'] as Map<String, dynamic>;
        throw ApiException(
          message: err['message']?.toString() ?? 'Request failed',
          code: err['code']?.toString() ?? 'API_ERROR',
          statusCode: e.response?.statusCode,
        );
      }
      final friendly = switch (e.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout =>
          'Server took too long to respond. Please check your connection and try again.',
        DioExceptionType.connectionError =>
          'Unable to reach server. Please check your internet/Wi-Fi connection.',
        _ => e.message ?? 'Network error. Please check your connection.',
      };
      throw ApiException(
        message: friendly,
        code: 'NETWORK_ERROR',
        statusCode: e.response?.statusCode,
      );
    }
  }
}
