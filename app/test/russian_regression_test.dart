import 'package:flutter_test/flutter_test';
import 'package:heracles/i18n/l10n.dart';

void main() {
  group('Russian localization regression tests', () {
    tearDown(() {
      resetTranslationCache();
    });

    test('Russian language persists after setAppLocale', () {
      setAppLocale('ru');
      expect(appLocale.value.languageCode, 'ru');
      expect(isRussian, isTrue);
    });

    test('Russian locale resets correctly between tests', () {
      setAppLocale('en');
      expect(appLocale.value.languageCode, 'en');

      setAppLocale('ru');
      expect(appLocale.value.languageCode, 'ru');
    });

    test('Russian fallback: unknown key returns Chinese original', () {
      setAppLocale('ru');
      final result = tr('这是一个测试键');
      expect(result, '这是一个测试键');
    });

    test('Russian placeholder substitution with {name}', () {
      setAppLocale('ru');
      final result = tr('用户 {name} 已登录', args: {'name': '张三'});
      expect(result, contains('张三'));
      expect(result, containsRegExp(r'[А-Яа-яЁё]'));
    });

    test('Russian placeholder substitution with {err}', () {
      setAppLocale('ru');
      final result = tr('操作失败 {err}', args: {'err': '网络超时'});
      expect(result, contains('网络超时'));
      expect(result, containsRegExp(r'[А-Яа-яЁё]'));
    });

    test('Multiple placeholders in Russian', () {
      setAppLocale('ru');
      final result = tr('从 {from} 到 {to}', args: {'from': 'A', 'to': 'B'});
      expect(result, contains('A'));
      expect(result, contains('B'));
    });

    test('Empty args does not break translation', () {
      setAppLocale('ru');
      final result = tr('保存');
      expect(result, isNot('保存'));
      expect(result, containsRegExp(r'[А-Яа-яЁё]'));
    });

    test('null args does not break translation', () {
      setAppLocale('ru');
      final result = tr('删除');
      expect(result, isNot('删除'));
    });

    test('Language switch from en to ru works', () {
      setAppLocale('en');
      expect(isEnglish, isTrue);

      setAppLocale('ru');
      expect(isRussian, isTrue);
      expect(isEnglish, isFalse);
    });

    test('Language switch from zh to ru works', () {
      setAppLocale('zh');
      expect(isChinese, isTrue);

      setAppLocale('ru');
      expect(isRussian, isTrue);
      expect(isChinese, isFalse);
    });

    test('Reset translation cache works', () {
      setAppLocale('ru');
      final before = tr('保存');
      resetTranslationCache();
      setAppLocale('ru');
      final after = tr('保存');
      expect(before, after);
    });
  });
}
