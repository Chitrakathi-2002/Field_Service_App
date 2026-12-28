// The files in env/ are compiled into the app, where anyone can read them. Flutter also ignores a
// misspelt key without a word. So only the known, public keys are allowed.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The names `AppConfig` reads.
Set<String> _keysOfAppConfig() => RegExp(
  r"fromEnvironment\(\s*'(\w+)'",
).allMatches(File('lib/core/config/app_config.dart').readAsStringSync()).map((m) => m[1]!).toSet();

void main() {
  final files = Directory('env').listSync().whereType<File>().toList();

  test('the files used by the run commands exist', () {
    final names = files.map((f) => f.uri.pathSegments.last);
    expect(names, containsAll(['chrome.json', 'local_usb.json', 'emulator.json']));
  });

  for (final file in files) {
    test('${file.uri.pathSegments.last} has only keys the app reads', () {
      final values = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      expect(_keysOfAppConfig(), containsAll(values.keys));
      expect(values['API_BASE_URL'], matches(r'^https?://[^/]+/api/v1$'));
    });
  }
}
