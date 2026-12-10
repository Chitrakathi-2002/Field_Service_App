class ApiException implements Exception {
  final String message;
  final String code;
  final int? statusCode;

  const ApiException({
    required this.message,
    this.code = 'UNKNOWN_ERROR',
    this.statusCode,
  });

  @override
  String toString() => 'ApiException($statusCode, $code): $message';
}
