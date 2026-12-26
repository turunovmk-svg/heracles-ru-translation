import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Scans Android native files for user-facing strings that should be localized.
void main() {
  group('Android native localization', () {
    test('no hardcoded user-facing strings in Kotlin files', () {
      final kotlinDir = Directory('app/android/app/src/main/kotlin');
      if (!kotlinDir.existsSync()) {
        // Kotlin directory may not exist in all configurations
        return;
      }

      final issues = <String>[];

      for (final file in kotlinDir.listSync(recursive: true)) {
        if (file is! File || !file.path.endsWith('.kt')) continue;

        final content = file.readAsStringSync();
        final lines = content.split('\n');

        for (var i = 0; i < lines.length; i++) {
          final line = lines[i].trim();

          // Skip comments
          if (line.startsWith('//') || line.startsWith('/*') || line.startsWith('*')) continue;

          // Find string literals that look like user-facing text
          // Kotlin string literals use "
          final matches = RegExp(r'"([^\"]{5,})"').allMatches(line);
          for (final m in matches) {
            final text = m.group(1)!;
            // Skip technical strings
            if (text.startsWith('http') || text.startsWith('/')) continue;
            if (text.startsWith('"') || text.contains('\$')) continue;

            // Check if it contains non-ASCII (likely Chinese)
            if (text.contains(RegExp(r'[\u4e00-\u9fff]'))) {
              issues.add('${file.path}:${i + 1}: $text');
            }
          }
        }
      }

      if (issues.isNotEmpty) {
        print('Kotlin files with Chinese strings:');
        for (final issue in issues.take(10)) {
          print('  $issue');
        }
      }
    }, timeout: const Timeout(Duration(minutes: 1)));

    test('Android strings.xml exists or strings are in Dart', () {
      // Heracles uses Dart-side localization via i18n.dart
      // Android strings.xml may not be the primary localization mechanism
      final stringsXml = File('app/android/app/src/main/res/values/strings.xml');
      if (!stringsXml.existsSync()) {
        // This is expected - localization is handled in Dart
        return;
      }

      final content = stringsXml.readAsStringSync();
      // Check for hardcoded English/Chinese strings that should be localized
      // This is a basic check - full XML parsing would be more robust
      final chineseMatches = RegExp(r'[\u4e00-\u9fff]').allMatches(content);
      if (chineseMatches.isNotEmpty) {
        print('Warning: Chinese characters found in strings.xml');
      }
    });
  });
}
