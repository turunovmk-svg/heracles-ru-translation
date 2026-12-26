import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:heracles/i18n/l10n.dart';
import 'package:heracles/models/jev.dart';
import 'package:heracles/screens/jev_settings_screen.dart';
import 'package:heracles/services/jev_service.dart';

void main() {
  setUp(() => setAppLocale('ru'));

  test('JEV diagnostic rows use Russian labels and sanitize dynamic messages', () {
    final diagnostics = JevDiagnostics(
      resolvedEndpoint: 'https://example.invalid/v1/decision',
      httpStatus: 422,
      serverCode: 'invalid_questions',
      serverMessage: '未知的服务器错误内容',
      traceId: 'tr-422',
      rawBody: '',
      elapsedMs: 420,
      modelCorrected: false,
      hint: null,
      transportError: null,
    );
    final report = JevTestReport(
      endpoint: 'https://example.invalid/v1/decision',
      diagnostics: diagnostics,
      failureMessage: '未知的服务器错误内容',
    );
    final lines = jevDiagnosticLines(report);
    expect(lines, contains('Код HTTP: 422'));
    expect(lines, contains('Время: 0.4 с'));
    expect(lines, contains('Код сервера: invalid_questions'));
    expect(lines[4], startsWith('Сообщение сервера: '));
    expect(lines, contains('traceId: tr-422'));
    expect(RegExp(r'[\u3400-\u9fff]').hasMatch(lines.join('\n')), isFalse);
  });

  test('JEV preflight diagnostics do not leak untranslated source copy', () {
    final report = JevTestReport(
      endpoint: '',
      failureMessage: '未知的服务器错误内容',
    );
    final lines = jevDiagnosticLines(report);
    expect(lines[1], startsWith('Код HTTP: — (запрос не отправлен: '));
    expect(lines, contains('traceId: (нет)'));
    expect(RegExp(r'[\u3400-\u9fff]').hasMatch(lines.join('\n')), isFalse);
  });

  test('About screen version label is Russian in both version states', () {
    final source = File('lib/screens/settings_screen.dart').readAsStringSync();
    expect(source, contains(r"_version.isEmpty ? tr('版本 —') : 'Версия $_version'"));
    expect(source, isNot(contains(r": '版本 $_version'")));
  });
}
