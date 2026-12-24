import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:field_service_app/core/errors/api_exception.dart';
import 'package:field_service_app/core/network/api_client.dart';
import 'package:field_service_app/core/storage/secure_storage.dart';

class _Storage extends Fake implements SecureStorageService {
  @override
  Future<String?> getAccessToken() async => 'token';
}

void main() {
  late HttpServer server;
  late ApiClient api;

  setUp(() async {
    HttpOverrides.global = null; // a real server on this machine
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    api = ApiClient(storage: _Storage(), baseUrl: 'http://127.0.0.1:${server.port}');
  });
  tearDown(() => server.close(force: true));

  void answer(void Function(HttpRequest) reply) => server.listen((request) {
    reply(request);
    request.response.close();
  });

  test('a file keeps its bytes, type and the name the server gave', () async {
    answer((r) {
      expect(r.uri.toString(), '/reports/invoices?format=pdf');
      r.response.headers
        ..set('content-type', 'application/pdf')
        ..set('content-disposition', 'attachment; filename="invoices_dec.pdf"');
      r.response.add([0, 255, 37, 80]);
    });
    final file = await api.getFile(
      '/reports/invoices',
      queryParameters: {'format': 'pdf'},
      fallbackName: 'x.pdf',
    );
    expect((file.name, file.mimeType), ('invoices_dec.pdf', 'application/pdf'));
    expect(file.bytes, Uint8List.fromList([0, 255, 37, 80]));
  });

  test("the server's reason is read from the answer to a file request", () async {
    answer((r) {
      r.response
        ..statusCode = 400
        ..headers.contentType = ContentType.json
        ..write(
          jsonEncode({
            'error': {'code': 'REPORT_TOO_LARGE', 'message': 'Too many rows'},
          }),
        );
    });
    await expectLater(
      api.getFile('/reports/invoices', fallbackName: 'x.pdf'),
      throwsA(
        isA<ApiException>()
            .having((e) => e.message, 'message', 'Too many rows')
            .having((e) => e.code, 'code', 'REPORT_TOO_LARGE'),
      ),
    );
  });
}
