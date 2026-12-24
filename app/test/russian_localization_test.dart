import 'package:flutter_test/flutter_test.dart';
import 'package:heracles/i18n/l10n.dart';

void main() {
  group('Russian-only localization', () {
    setUp(() {
      resetTranslationCache();
      setAppLocale('ru');
    });

    test('legacy Chinese and English settings cannot override Russian locale', () {
      setAppLocale('zh');
      expect(appLocale.value.languageCode, 'ru');

      setAppLocale('en');
      expect(appLocale.value.languageCode, 'ru');
    });

    test('known common Chinese source string resolves to Russian', () {
      expect(tr('取消'), 'Отмена');
      expect(tr('保存'), 'Сохранить');
    });

    test('Russian dictionary is loaded and non-empty', () {
      expect(russianEntryCount, greaterThan(100));
    });
  });
}
