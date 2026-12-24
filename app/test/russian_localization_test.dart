import 'package:flutter_test/flutter_test.dart';
import 'package:heracles/i18n/l10n.dart';

void main() {
  group('Russian-only localization', () {
    setUp(() {
      resetTranslationCache();
      setAppLocale('ru');
    });

    test('Russian locale is selected explicitly for this fork', () {
      setAppLocale('ru');
      expect(appLocale.value.languageCode, 'ru');
      expect(isRussian, isTrue);
    });

    test('known common Chinese source string resolves to Russian', () {
      expect(tr('取消'), 'Отмена');
      expect(tr('保存'), 'Сохранить');
    });

    test('voice, local-model and bot screens do not fall back to Chinese for audited labels', () {
      final audited = <String>[
        '语音输入需准备',
        '语音输入可用（无需下载）',
        '中文 streaming zipformer · 约 24 MB',
        '机型',
        '运行内存',
        '可用存储',
        '通道',
        '微信主动关怀',
        '扫码绑定',
        '手动配置',
        '二维码已过期，请刷新',
        '已绑定并保存飞书配置',
        '额外记忆提炼',
        '安全模式（停用全部自定义功能）',
        '第 6 步 · 语音识别',
        '识别服务商',
        '务实工程师（推荐）',
      ];
      for (final source in audited) {
        expect(tr(source), isNot(source), reason: 'Untranslated source key: $source');
        expect(RegExp(r'[\u3400-\u9fff]').hasMatch(tr(source)), isFalse,
            reason: 'Chinese fallback remains for: $source');
      }
      expect(tr('待处理 {count} 条', args: {'count': 3}), 'В очереди: 3');
      expect(tr('按推荐切换到「{name}」', args: {'name': 'Локально'}),
          'Переключить на рекомендуемый вариант «Локально»');
      expect(tr('后台任务'), 'Фоновые задачи');
      expect(tr('已创建并切到{name}', args: {'name': 'feature'}), 'Создана ветка и выполнено переключение: feature');
      expect(tr('连接失败：{label}', args: {'label': 'timeout'}), 'Ошибка подключения: timeout');
    });

    test('Russian dictionary is loaded and non-empty', () {
      expect(russianEntryCount, greaterThan(1100));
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
        tr('· 手机离线时消息排队：Bot 收到的消息不会丢，回到 App 后按序处理。\n· Bot 不能绕过审批：危险操作仍需手机确认。'),
        '· Когда телефон офлайн, сообщения Bot ставятся в очередь и не теряются; после возвращения в приложение они обрабатываются по порядку.\n· Bot не может обходить подтверждение: опасные действия по-прежнему требуют подтверждения на телефоне.',
      );
    });
  });
}
