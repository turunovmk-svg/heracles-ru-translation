import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Android string resources contain no untranslated Chinese', () {
    final file = File('android/app/src/main/res/values/strings.xml');
    expect(file.existsSync(), isTrue);
    final cjk = RegExp(r'[\u3400-\u9fff]');
    final xml = file.readAsStringSync();
    final untranslated = RegExp(r'<string\b[^>]*>([\s\S]*?)</string>')
        .allMatches(xml)
        .map((match) => match.group(1)!)
        .where(cjk.hasMatch)
        .toList();
    expect(untranslated, isEmpty,
        reason: 'Untranslated Android resources: ${untranslated.join(', ')}');
  });

  test('native Kotlin UI sinks do not contain raw Chinese literals', () {
    final root = Directory('android/app/src/main/kotlin');
    expect(root.existsSync(), isTrue);
    final cjk = RegExp(r'[\u3400-\u9fff]');
    final sinks = <RegExp>[
      RegExp(r'\bToast\.makeText\s*\([^,]+,\s*"([^"]*)"'),
      RegExp(r'\b(?:setContentTitle|setContentText|setText|setTitle|setMessage|setSummary|setSubtitle|setLabel|setDescription)\s*\(\s*"([^"]*)"'),
      RegExp(r'\b(?:text|title|message|contentTitle|contentText|description|label|hint)\s*=\s*"([^"]*)"'),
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
}
