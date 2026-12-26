import 'package:flutter_test/flutter_test.dart';

import 'package:heracles/i18n/ru_common.dart';
import 'package:heracles/i18n/ru_meeting.dart';
import 'package:heracles/i18n/ru_screens.dart';
import 'package:heracles/i18n/ru_widgets.dart';

void main() {
  test('every Russian dictionary value is non-empty and contains no Han text', () {
    final dictionaries = <String, Map<String, String>>{
      'ru_common.dart': ruCommon,
      'ru_screens.dart': ruScreens,
      'ru_widgets.dart': ruWidgets,
      'ru_meeting.dart': ruMeeting,
    };
    final han = RegExp(r'[\u3400-\u9fff]');
    final invalid = <String>[];

    for (final dictionary in dictionaries.entries) {
      for (final entry in dictionary.value.entries) {
        if (entry.value.trim().isEmpty ||
            han.hasMatch(entry.value) ||
            entry.value.contains('Недоступный текст') ||
            entry.value.contains('Перевод отсутствует')) {
          invalid.add('${dictionary.key}: ${entry.key} -> ${entry.value}');
        }
      }
    }

    expect(
      invalid,
      isEmpty,
      reason: 'Russian dictionaries contain empty, untranslated, or fallback values:\n'
          + invalid.take(80).join('\n'),
    );
  });
}
