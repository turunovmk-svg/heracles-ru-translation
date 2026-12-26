import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Android XML resources contain no untranslated Chinese UI copy', () {
    final root = Directory('android/app/src/main/res');
    expect(root.existsSync(), isTrue);
    final cjk = RegExp(r'[\u3400-\u9fff]');
    final findings = <String>[];
    final files = root
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.xml'));
    final textAttributes = RegExp(
      r'(?:android:)?(?:label|contentDescription|hint|text|title|summary|description)\s*=\s*"([^"]*)"',
    );
    final textNodes = RegExp(
      r'<(?:string|item)\b[^>]*>([\s\S]*?)</(?:string|item)>',
    );
    for (final file in files) {
      final xml = file.readAsStringSync()
          .replaceAll(RegExp(r'<!--[\s\S]*?-->'), '');
      for (final pattern in <RegExp>[textAttributes, textNodes]) {
        for (final match in pattern.allMatches(xml)) {
          final value = match.group(1)!;
          if (cjk.hasMatch(value)) {
            findings.add('${file.path}: ${value.trim()}');
          }
        }
      }
    }
    expect(findings, isEmpty,
        reason: 'Untranslated Android XML UI copy:\n${findings.join('\n')}');
  });

  test('native Kotlin UI sinks do not contain raw Chinese literals', () {
    final root = Directory('android/app/src/main/kotlin');
    expect(root.existsSync(), isTrue);
    final cjk = RegExp(r'[\u3400-\u9fff]');
    final sinks = <RegExp>[
      RegExp(r'\bToast\.makeText\s*\([^,]+,\s*"([^"]*)"'),
      RegExp(
        r'\b(?:setContentTitle|setContentText|setTicker|setText|setTitle|setMessage|setSummary|setSubtitle|setLabel|setDescription|setPositiveButton|setNegativeButton|setNeutralButton|setHint|setPrompt)\s*\(\s*"([^"]*)"'),
      ),
      RegExp(r'\bIntent\.createChooser\s*\([^,]+,\s*"([^"]*)"'),
      RegExp(r'\b(?:text|title|message|contentTitle|contentText|description|label|hint|summary)\s*=\s*"([^"]*)"'),
    ];
    final findings = <String>[];
    final files = root.listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.kt'));
    for (final file in files) {
      final source = file.readAsStringSync()
          .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
          .split('\n')
          .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
          .join('\n');
      for (final sink in sinks) {
        for (final match in sink.allMatches(source)) {
          final value = match.group(1)!;
          if (cjk.hasMatch(value)) {
            final line = source.substring(0, match.start).split('\n').length;
            findings.add('${file.path}:$line: $value');
          }
        }
      }
    }
    expect(findings, isEmpty,
        reason: 'Untranslated native UI literals:\n${findings.join('\n')}');
  });
  test('native bridge diagnostics do not mix Russian with English UI terms', () {
    final source = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/MainActivity.kt',
    ).readAsStringSync();
    expect(source, contains('Неизвестный тип мастера настройки: \$kind'));
    expect(source, isNot(contains('Неизвестный тип onboarding')));
  });

}
