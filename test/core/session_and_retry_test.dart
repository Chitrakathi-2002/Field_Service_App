import 'dart:convert';
import 'dart:io';

import 'package:field_service_app/core/errors/api_exception.dart';
import 'package:field_service_app/core/network/api_client.dart';
import 'package:field_service_app/core/network/retry.dart';
import 'package:field_service_app/core/storage/secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class _Tokens implements SecureStorageService {
  String? access = 'a', refresh = 'r';

  @override
  Future<String?> getAccessToken() async => access;

  @override
  Future<String?> getRefreshToken() async => refresh;

  @override
  Future<void> clearTokens() async => access = refresh = null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  /// Calls an API that refuses with 403 and [code]; true when the session was ended.
  Future<bool> refusedWith(String code) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) {
      request.response
        ..statusCode = 403
        ..headers.contentType = ContentType.json
        ..write(
          jsonEncode({
            'error': {'code': code, 'message': 'No'},
          }),
        )
        ..close();
    });
    final tokens = _Tokens();
    var expired = false;
    final api = ApiClient(
      storage: tokens,
      baseUrl: 'http://127.0.0.1:${server.port}',
      onSessionExpired: () => expired = true,
    );
    await expectLater(
      api.get('/customers'),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', code)),
    );
    await server.close(force: true);
    expect(tokens.access, expired ? isNull : 'a');
    return expired;
  }

  test('a deactivated account is signed out; a refused page is not', () async {
    expect(await refusedWith('ACCOUNT_INACTIVE'), isTrue);
    expect(await refusedWith('ACCOUNT_NOT_ACTIVE'), isTrue);
    expect(await refusedWith('FORBIDDEN'), isFalse);
  });

  test('only network and server trouble is asked again, twice', () {
    const refused = ApiException(message: 'No', statusCode: 403);
    const offline = ApiException(message: 'Offline', code: 'NETWORK_ERROR');
    const busy = ApiException(message: 'Busy', statusCode: 503);
    expect(retryRequest(0, refused), isNull);
    expect(retryRequest(0, StateError('bug')), isNull);
    for (final error in [offline, busy]) {
      expect(retryRequest(0, error), isNotNull);
      expect(retryRequest(1, error), isNotNull);
      expect(retryRequest(2, error), isNull);
    }
  });
}
