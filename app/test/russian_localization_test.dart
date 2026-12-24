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
      expect(russianEntryCount, greaterThan(800));
      expect(tr('多智能体团队协作'), 'Командная работа нескольких агентов');
      expect(tr('正在激活沙箱 2.0（Alpine + 内嵌 Termux）…'), 'Активируем песочницу 2.0 (Alpine + встроенный Termux)…');
      expect(tr('无线 ADB'), 'Беспроводной ADB');
      expect(
        tr('全局档案：{root}', args: {'root': '/tmp/profile'}),
        'Глобальный профиль: /tmp/profile',
      );
      expect(
        tr('激活失败：{error}', args: {'error': 'нет сети'}),
        'Не удалось активировать: нет сети',
      );
      expect(
        tr('· 手机离线时消息排队：Bot 收到的消息不会丢，回到 App 后按序处理。\\n· Bot 不能绕过审批：危险操作仍需手机确认。'),
        '· Когда телефон офлайн, сообщения Bot ставятся в очередь и не теряются; после возвращения в приложение они обрабатываются по порядку.\\n· Bot не может обходить подтверждение: опасные действия по-прежнему требуют подтверждения на телефоне.',
      );
    });
  });
}
