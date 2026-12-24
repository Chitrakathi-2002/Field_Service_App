import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../errors/api_exception.dart';
import '../files/api_file.dart';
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

  Future<Map<String, dynamic>> put(String path, {Object? data}) async {
    return _guard(() => _dio.put<Map<String, dynamic>>(path, data: data));
  }

  Future<Map<String, dynamic>> delete(String path) async {
    return _guard(() => _dio.delete<Map<String, dynamic>>(path));
  }

  /// A non-JSON body (e.g. a CSV export) as text.
  Future<String> getText(String path, {Map<String, dynamic>? queryParameters}) async {
    final res = await _guard(() async {
      final r = await _dio.get<String>(
        path,
        queryParameters: queryParameters,
        options: Options(responseType: ResponseType.plain),
      );
      return Response<Map<String, dynamic>>(
        requestOptions: r.requestOptions,
        statusCode: r.statusCode,
        data: {'text': r.data ?? ''},
      );
    });
    return res['text']?.toString() ?? '';
  }

  /// A file the server makes (a report, an invoice), with the name the server gave it.
  Future<ApiFile> getFile(
    String path, {
    Map<String, dynamic>? queryParameters,
    required String fallbackName,
  }) async {
    late final Response<List<int>> response;
    await _guard(() async {
      response = await _dio.get<List<int>>(
        path,
        queryParameters: queryParameters,
        options: Options(
          responseType: ResponseType.bytes,
          // A long report takes the server a while to draw.
          receiveTimeout: const Duration(seconds: 90),
        ),
      );
      return Response<Map<String, dynamic>>(requestOptions: response.requestOptions);
    });
    final disposition = response.headers.value('content-disposition') ?? '';
    return ApiFile(
      name: RegExp('filename="([^"]+)"').firstMatch(disposition)?.group(1) ?? fallbackName,
      mimeType: response.headers.value('content-type') ?? 'application/octet-stream',
      bytes: Uint8List.fromList(response.data ?? const []),
    );
  }

  Future<Map<String, dynamic>> _guard(
    Future<Response<Map<String, dynamic>>> Function() call,
  ) async {
    try {
      final response = await call();
      return response.data ?? <String, dynamic>{};
    } on DioException catch (e) {
      final raw = e.response?.data;
      final body = switch (raw) {
        String() => _tryJson(raw),
        // An error in answer to a file request.
        List<int>() => _tryJson(utf8.decode(raw, allowMalformed: true)),
        _ => raw,
      };
      if (body is Map<String, dynamic> && body['error'] is Map<String, dynamic>) {
        final err = body['error'] as Map<String, dynamic>;
        throw ApiException(
          message: err['message']?.toString() ?? 'Request failed',
          code: err['code']?.toString() ?? 'API_ERROR',
          statusCode: e.response?.statusCode,
          details: err['details'] is Map<String, dynamic>
              ? err['details'] as Map<String, dynamic>
              : null,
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

  static Object? _tryJson(String text) {
    try {
      return jsonDecode(text);
    } on FormatException {
      return null;
    }
  }
}
