import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:heracles/i18n/l10n.dart';

/// Static regression guard: literal Chinese keys passed to tr() must have
/// Russian entries. This does not claim coverage of unwrapped UI literals.
void main() {
  test('literal tr() keys used by screens and widgets resolve to Russian', () {
    setAppLocale('ru');
    final roots = <Directory>[
      Directory('lib/screens'),
      Directory('lib/widgets'),
      Directory('lib/meeting'),
    ];
    final files = <File>[];
    for (final root in roots) {
      if (!root.existsSync()) continue;
      files.addAll(
        root
            .listSync(recursive: true)
            .whereType<File>()
            .where((file) => file.path.endsWith('.dart')),
      );
    }

    final literalRun = RegExp(r"\\btr\\s*\\(\\s*((?:'(?:\\\\.|[^'\\\\])*'\\s*)+)");
    final literalPart = RegExp(r"'((?:\\\\.|[^'\\\\])*)'");
    final cjk = RegExp(r'[\\u3400-\\u9fff]');
    final missing = <String>{};

    for (final file in files) {
      final source = file.readAsStringSync();
      for (final match in literalRun.allMatches(source)) {
        final run = match.group(1)!;
        final pieces = literalPart
            .allMatches(run)
            .map((part) => part.group(1)!.replaceAll(r'\\n', '\\n'))
            .toList();
        final key = pieces.join();
        // Interpolated keys need runtime-specific values and are covered by
        // focused placeholder tests instead of this literal-only scanner.
        if (key.contains(r'$') || !cjk.hasMatch(key)) continue;
        if (cjk.hasMatch(tr(key))) missing.add(key);
      }
    }

    expect(
      missing,
      isEmpty,
      reason: 'Missing Russian translations for literal tr() keys:\\n'
          + missing.take(60).join('\\n'),
    );
  });
}
