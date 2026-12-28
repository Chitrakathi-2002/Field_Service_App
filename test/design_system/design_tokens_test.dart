// Guards the design system: colours, corner radii and text styles are defined once in
// lib/core/theme and only referenced elsewhere. Runs as part of `flutter test`, so CI fails
// the build when a screen hard-codes a value instead of using a token.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

class _Rule {
  final String name;
  final RegExp pattern;
  final String fix;
  final Set<String> allowedFiles;

  const _Rule(this.name, this.pattern, this.fix, {this.allowedFiles = const {}});
}

final _rules = [
  _Rule('raw colour literal', RegExp(r'Color\(0x'), 'add it to AppPalette'),
  _Rule('Material Colors.*', RegExp(r'(^|[^A-Za-z_])Colors\.'), 'use an AppColors token'),
  _Rule(
    'numeric corner radius',
    RegExp(r'BorderRadius\.circular\(\s*\d'),
    'use AppRadius (sm, md, lg, xl, pill)',
  ),
  _Rule(
    'inline TextStyle',
    RegExp(r'(^|[^A-Za-z_])TextStyle\('),
    'copyWith an AppTextStyles style',
  ),
  _Rule(
    'inline Gradient',
    RegExp(r'(^|[^A-Za-z_])(Linear|Radial|Sweep)?Gradient\('),
    'define gradients in AppPalette',
  ),
  _Rule(
    'direct SnackBar',
    RegExp(r'ScaffoldMessenger\.of\('),
    'use showFsSnackBar / showFsError',
    allowedFiles: {'lib/core/widgets/fs_feedback.dart'},
  ),
];

Iterable<File> _dartFilesOutsideTheme() => Directory('lib')
    .listSync(recursive: true)
    .whereType<File>()
    .where((f) => f.path.endsWith('.dart'))
    .where((f) => !_norm(f.path).startsWith('lib/core/theme/'));

String _norm(String path) => path.replaceAll(r'\', '/');

void main() {
  for (final rule in _rules) {
    test('no ${rule.name} outside lib/core/theme', () {
      final hits = <String>[];
      for (final file in _dartFilesOutsideTheme()) {
        final path = _norm(file.path);
        if (rule.allowedFiles.contains(path)) continue;
        final lines = file.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          final line = lines[i];
          if (line.trimLeft().startsWith('//')) continue;
          if (rule.pattern.hasMatch(line)) hits.add('$path:${i + 1}: ${line.trim()}');
        }
      }
      expect(hits, isEmpty, reason: '${rule.name} found; ${rule.fix}:\n${hits.join('\n')}');
    });
  }

  test('colour values are written only in the palettes', () {
    final hits = [
      for (final file in Directory('lib/core/theme').listSync().whereType<File>())
        if (RegExp(r'Color\(0x|Color\.from').hasMatch(file.readAsStringSync())) _norm(file.path),
    ];
    expect(hits, isEmpty, reason: 'put the value in lib/core/theme/palettes/');
  });

  test('the guard actually scans the app', () {
    expect(_dartFilesOutsideTheme().length, greaterThan(30));
  });

  test('each rule catches the thing it is meant to catch', () {
    const bad = [
      'color: Color(0xFF123456),',
      'color: Colors.white,',
      'borderRadius: BorderRadius.circular(12),',
      "style: const TextStyle(fontSize: 12),",
      'gradient: LinearGradient(colors: [AppColors.primary, AppColors.teal]),',
      'ScaffoldMessenger.of(context).showSnackBar(x);',
    ];
    const fine = [
      'color: AppColors.white,',
      'borderRadius: AppRadius.mdAll,',
      'style: AppTextStyles.body.copyWith(fontSize: 12),',
      'gradient: AppColors.primaryGradient,',
      'borderRadius: BorderRadius.circular(size * 0.3),',
    ];
    for (var i = 0; i < _rules.length; i++) {
      expect(_rules[i].pattern.hasMatch(bad[i]), isTrue, reason: _rules[i].name);
    }
    for (final line in fine) {
      expect(_rules.any((r) => r.pattern.hasMatch(line)), isFalse, reason: line);
    }
  });
}
