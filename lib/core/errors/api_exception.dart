class ApiException implements Exception {
  final String message;
  final String code;
  final int? statusCode;

  /// Structured extras some errors carry (e.g. the matches of a CUSTOMER_DUPLICATE conflict).
  final Map<String, dynamic>? details;

  const ApiException({
    required this.message,
    this.code = 'UNKNOWN_ERROR',
    this.statusCode,
    this.details,
  });

  @override
  String toString() => 'ApiException($statusCode, $code): $message';
}
