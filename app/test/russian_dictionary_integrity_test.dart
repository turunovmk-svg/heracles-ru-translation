import 'package:flutter_test/flutter_test.dart';
import 'package:heracles/i18n/l10n.dart';

void main() {
  group('Russian dictionary integrity', () {
    tearDown(() {
      resetTranslationCache();
    });

    test('ru dictionary is populated', () {
      setAppLocale('ru');
      expect(russianEntryCount, greaterThan(0));
    });

    test('all tr() call keys exist in ru dictionary', () {
      // This test verifies that keys used in tr() calls have Russian translations
      // Keys that are missing will return the original Chinese string
      setAppLocale('ru');

      // Critical UI strings that must be translated
      expect(tr('取消'), isNot('取消'));
      expect(tr('确定'), isNot('确定'));
      expect(tr('保存'), isNot('保存'));
      expect(tr('删除'), isNot('删除'));
      expect(tr('编辑'), isNot('编辑'));
      expect(tr('关闭'), isNot('关闭'));
      expect(tr('完成'), isNot('完成'));
      expect(tr('返回'), isNot('返回'));
      expect(tr('重试'), isNot('重试'));
      expect(tr('搜索'), isNot('搜索'));
    });

    test('ru dictionary values are Russian, not Chinese', () {
      setAppLocale('ru');

      // Sample of critical translations - values should be Cyrillic, not Hanzi
      final criticalKeys = [
        '取消', '确定', '保存', '删除', '编辑', '关闭', '完成',
        '搜索', '全部', '更多', '展开', '收起',
        '加载中', '失败', '成功', '未知',
        '设置', '模型', '技能', '工作区',
      ];

      for (final key in criticalKeys) {
        final value = tr(key);
        // Value should contain Cyrillic characters
        expect(value, containsRegExp(r'[А-Яа-яЁё]'),
            reason: 'Key "$key" should have Russian translation, got: $value');
        // Value should NOT be the same as the Chinese key (unless it's a proper noun)
        if (key.length > 1) {
          expect(value, isNot(key),
              reason: 'Key "$key" appears untranslated: $value');
        }
      }
    });

    test('placeholder substitution works in ru', () {
      setAppLocale('ru');

      // Test that {name} and {err} placeholders work
      final result = tr('操作失败 {err}', args: {'err': 'timeout'});
      expect(result, contains('timeout'));
      expect(result, containsRegExp(r'[А-Яа-яЁё]'));

      final result2 = tr('已填入「${'chosen.title'}」', args: {'chosen.title': 'Test'});
      expect(result2, contains('Test'));
    });

    test('tr() returns Chinese key when no Russian translation exists', () {
      setAppLocale('ru');

      // A key that definitely doesn't exist should return the original
      final result = tr('这是一个完全不存在的键值');
      expect(result, '这是一个完全不存在的键值');
    });

    test('isRussian getter works correctly', () {
      setAppLocale('ru');
      expect(isRussian, isTrue);
      expect(isEnglish, isFalse);
      expect(isChinese, isFalse);

      setAppLocale('en');
      expect(isRussian, isFalse);
      expect(isEnglish, isTrue);

      setAppLocale('zh');
      expect(isRussian, isFalse);
      expect(isChinese, isTrue);
    });

    test('setAppLocale accepts display names', () {
      setAppLocale('Русский');
      expect(isRussian, isTrue);
      expect(appLocale.value.languageCode, 'ru');

      setAppLocale('русский');
      expect(isRussian, isTrue);

      setAppLocale('English');
      expect(isEnglish, isTrue);
    });

    test('ru_common.dart has entries', () {
      setAppLocale('ru');
      // ruCommon getter is not public, but we can test via tr()
      expect(tr('保存'), isNot('保存'));
      expect(tr('取消'), isNot('取消'));
    });

    test('ru_screens.dart has entries', () {
      setAppLocale('ru');
      expect(tr('主页'), isNot('主页'));
      expect(tr('设置'), isNot('设置'));
    });

    test('ru_widgets.dart has entries', () {
      setAppLocale('ru');
      expect(tr('按钮'), isNot('按钮'));
      expect(tr('开关'), isNot('开关'));
    });

    test('ru_meeting.dart has entries', () {
      setAppLocale('ru');
      expect(tr('会议'), isNot('会议'));
      expect(tr('组织'), isNot('组织'));
    });
  });
}
