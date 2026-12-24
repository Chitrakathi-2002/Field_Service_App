import '../errors/api_exception.dart';

/// How often a screen's data is asked for again by itself before the error is shown.
///
/// Riverpod's own default tries for about 40 seconds, during which people only see "loading".
/// A refusal (no access, not found) never gets better by asking again; a network blip may.
Duration? retryRequest(int retryCount, Object error) {
  if (error is! ApiException) return null;
  final status = error.statusCode;
  if (status != null && status < 500) return null;
  return switch (retryCount) {
    0 => const Duration(milliseconds: 500),
    1 => const Duration(seconds: 1),
    _ => null,
  };
}
