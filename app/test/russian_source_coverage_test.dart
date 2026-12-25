import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:heracles/i18n/l10n.dart';

/// Static regression guard: literal Chinese keys passed to tr() must have
/// Russian entries across all Dart application source, including services and
/// app bootstrap code. This does not claim coverage of unwrapped UI literals.
String _withoutDartInterpolations(String value) {
  final result = StringBuffer();
  var index = 0;
  while (index < value.length) {
    if (value[index] != r'
  test('literal tr() keys across all app source resolve to Russian', () {
    setAppLocale('ru');
    // Scan the complete application source tree so new tr() calls in services,
    // startup code, and future modules cannot bypass the localization guard.
    final roots = <Directory>[Directory('lib')];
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

    final literalRun = RegExp(r"\btr\s*\(\s*((?:'(?:\\.|[^'\\])*'\s*)+)");
    final literalPart = RegExp(r"'((?:\\.|[^'\\])*)'");
    final cjk = RegExp(r'[\u3400-\u9fff]');
    final missing = <String>{};

    for (final file in files) {
      final source = file.readAsStringSync();
      for (final match in literalRun.allMatches(source)) {
        final run = match.group(1)!;
        final pieces = literalPart
            .allMatches(run)
            .map((part) => part.group(1)!.replaceAll(r'\n', '\n'))
            .toList();
        final key = pieces.join();
        // Interpolated keys need runtime-specific values and are covered by
        // focused placeholder tests instead of this literal-only scanner.
        if (key.contains(r'$') || !cjk.hasMatch(key)) continue;
        if (!hasRussianTranslation(key)) missing.add(key);
      }
    }

    expect(
      missing,
      isEmpty,
      reason: 'Missing Russian translations for literal tr() keys:\n'
          + missing.take(60).join('\n'),
    );
  });

  test('visible UI sinks do not contain raw Chinese literals', () {
    // Scan every Dart source file under lib: visible strings can be rendered
    // by feature modules, dialogs, services, and shared components outside the
    // screens/widgets directories. The sink patterns below remain intentionally
    // narrow to avoid treating arbitrary Chinese data/comments as visible UI.
    final roots = <Directory>[Directory('lib')];
    final cjk = RegExp(r'[\u3400-\u9fff]');
    final literal = r"'((?:\\.|[^'\\])*)'";
    // CJK inside a Dart interpolation expression is not literal UI copy:
    // expressions such as ${tr("临时团队")} already resolve through the
    // Russian dictionary. Remove interpolation expressions with a linear
    // brace scan so nested expressions cannot trigger regex backtracking.
    final sinks = <RegExp>[
      RegExp(r"\b(?:Text|SelectableText)\s*\(\s*(?:const\s*)?" + literal),
      RegExp(r"\bTextSpan\s*\([^)]*?\btext\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bTooltip\s*\([^)]*?\bmessage\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bInputDecoration\s*\([^)]*?\b(?:labelText|hintText|helperText|errorText)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bSemantics\s*\([^)]*?\blabel\s*:\s*(?:const\s*)?" + literal, dotAll: true),
    ];
    final bypassed = <String>[];

    for (final root in roots) {
      if (!root.existsSync()) continue;
      final files = root
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'));
      for (final file in files) {
        final source = file.readAsStringSync()
            .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
            .split('\n')
            .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
            .join('\n');
        for (final sink in sinks) {
          for (final match in sink.allMatches(source)) {
            final value = match.group(1)!;
            final literalText = _withoutDartInterpolations(value);
            if (cjk.hasMatch(literalText)) {
              final line = source.substring(0, match.start).split('\n').length;
              bypassed.add('${file.path}:$line: $literalText');
            }
          }
        }
      }
    }

    expect(
      bypassed,
      isEmpty,
      reason: 'Wrap raw Chinese UI literals in tr() or add a reviewed exception:\n'
          '${bypassed.take(60).join('\n')}',
    );
  });
}
) {
      result.write(value[index++]);
      continue;
    }
    if (index + 1 < value.length && value[index + 1] == '{') {
      index += 2;
      var depth = 1;
      while (index < value.length && depth > 0) {
        if (value[index] == '{') depth++;
        if (value[index] == '}') depth--;
        index++;
      }
      continue;
    }
    if (index + 1 < value.length &&
        RegExp(r'[A-Za-z_]').hasMatch(value[index + 1])) {
      index += 2;
      while (index < value.length &&
          RegExp(r'[A-Za-z0-9_]').hasMatch(value[index])) {
        index++;
      }
      continue;
    }
    result.write(value[index++]);
  }
  return result.toString();
}

void main() {
  test('literal tr() keys across all app source resolve to Russian', () {
    setAppLocale('ru');
    // Scan the complete application source tree so new tr() calls in services,
    // startup code, and future modules cannot bypass the localization guard.
    final roots = <Directory>[Directory('lib')];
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

    final literalRun = RegExp(r"\btr\s*\(\s*((?:'(?:\\.|[^'\\])*'\s*)+)");
    final literalPart = RegExp(r"'((?:\\.|[^'\\])*)'");
    final cjk = RegExp(r'[\u3400-\u9fff]');
    final missing = <String>{};

    for (final file in files) {
      final source = file.readAsStringSync();
      for (final match in literalRun.allMatches(source)) {
        final run = match.group(1)!;
        final pieces = literalPart
            .allMatches(run)
            .map((part) => part.group(1)!.replaceAll(r'\n', '\n'))
            .toList();
        final key = pieces.join();
        // Interpolated keys need runtime-specific values and are covered by
        // focused placeholder tests instead of this literal-only scanner.
        if (key.contains(r'$') || !cjk.hasMatch(key)) continue;
        if (!hasRussianTranslation(key)) missing.add(key);
      }
    }

    expect(
      missing,
      isEmpty,
      reason: 'Missing Russian translations for literal tr() keys:\n'
          + missing.take(60).join('\n'),
    );
  });

  test('visible UI sinks do not contain raw Chinese literals', () {
    // Scan every Dart source file under lib: visible strings can be rendered
    // by feature modules, dialogs, services, and shared components outside the
    // screens/widgets directories. The sink patterns below remain intentionally
    // narrow to avoid treating arbitrary Chinese data/comments as visible UI.
    final roots = <Directory>[Directory('lib')];
    final cjk = RegExp(r'[\u3400-\u9fff]');
    final literal = r"'((?:\\.|[^'\\])*)'";
    // CJK inside a Dart interpolation expression is not literal UI copy:
    // expressions such as ${tr("临时团队")} already resolve through the
    // Russian dictionary. Mask interpolation expressions before checking the
    // remaining literal text, while retaining surrounding visible text.
    final interpolation = RegExp(
      r'\$\{[^{}]*(?:\{[^{}]*\}[^{}]*)*\}|\$[A-Za-z_]\w*',
      dotAll: true,
    );
    final sinks = <RegExp>[
      RegExp(r"\b(?:Text|SelectableText)\s*\(\s*(?:const\s*)?" + literal),
      RegExp(r"\bTextSpan\s*\([^)]*?\btext\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bTooltip\s*\([^)]*?\bmessage\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bInputDecoration\s*\([^)]*?\b(?:labelText|hintText|helperText|errorText)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bSemantics\s*\([^)]*?\blabel\s*:\s*(?:const\s*)?" + literal, dotAll: true),
    ];
    final bypassed = <String>[];

    for (final root in roots) {
      if (!root.existsSync()) continue;
      final files = root
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'));
      for (final file in files) {
        final source = file.readAsStringSync()
            .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
            .split('\n')
            .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
            .join('\n');
        for (final sink in sinks) {
          for (final match in sink.allMatches(source)) {
            final value = match.group(1)!;
            final literalText = value.replaceAll(interpolation, '');
            if (cjk.hasMatch(literalText)) {
              final line = source.substring(0, match.start).split('\n').length;
              bypassed.add('${file.path}:$line: $literalText');
            }
          }
        }
      }
    }

    expect(
      bypassed,
      isEmpty,
      reason: 'Wrap raw Chinese UI literals in tr() or add a reviewed exception:\n'
          '${bypassed.take(60).join('\n')}',
    );
  });
}
