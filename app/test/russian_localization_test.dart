import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:heracles/i18n/l10n.dart';
import 'package:heracles/i18n/ru_common.dart';
import 'package:heracles/i18n/ru_screens.dart';
import 'package:heracles/i18n/ru_widgets.dart';
import 'package:heracles/i18n/ru_meeting.dart';
import 'package:heracles/data/open_source_licenses.dart';

void main() {
  group('Russian-only localization', () {
    test('all Russian dictionaries are conflict-free and preserve placeholders', () {
      final dictionaries = <Map<String, String>>[
        ruCommon,
        ruScreens,
        ruWidgets,
        ruMeeting,
      ];
      final ownerByKey = <String, String>{};
      final valueByKey = <String, String>{};
      final conflicts = <String>[];
      final cjk = RegExp(r'[\u3400-\u9fff]');
      final placeholders = RegExp(r'\{([^}]+)\}');
      final placeholderMismatches = <String>[];
      final untranslatedValues = <String>[];

      for (var i = 0; i < dictionaries.length; i++) {
        final dictionary = dictionaries[i];
        final name = ['ruCommon', 'ruScreens', 'ruWidgets', 'ruMeeting'][i];
        for (final entry in dictionary.entries) {
          final previous = valueByKey[entry.key];
          if (previous != null && previous != entry.value) {
            conflicts.add(
              '${entry.key}: $previous != ${entry.value} '
              '(first in ${ownerByKey[entry.key]}, also in $name)',
            );
          } else {
            valueByKey.putIfAbsent(entry.key, () => entry.value);
            ownerByKey.putIfAbsent(entry.key, () => name);
          }

          final sourceTokens = placeholders
              .allMatches(entry.key)
              .map((match) => match.group(1)!)
              .toList()
            ..sort();
          final translatedTokens = placeholders
              .allMatches(entry.value)
              .map((match) => match.group(1)!)
              .toList()
            ..sort();
          if (sourceTokens.join('|') != translatedTokens.join('|')) {
            placeholderMismatches.add(
              '$name[${entry.key}]: $sourceTokens != $translatedTokens',
            );
          }
          if (cjk.hasMatch(entry.value)) {
            untranslatedValues.add('$name[${entry.key}]: ${entry.value}');
          }
        }
      }

      expect(conflicts, isEmpty,
          reason: 'Conflicting duplicate Russian keys:\n${conflicts.join('\n')}');
      expect(placeholderMismatches, isEmpty,
          reason: 'Placeholder mismatch:\n${placeholderMismatches.join('\n')}');
      expect(untranslatedValues, isEmpty,
          reason: 'Chinese characters remain in Russian values:\n'
              '${untranslatedValues.join('\n')}');
    });
    setUp(() {
      resetTranslationCache();
      setAppLocale('ru');
    });

    test('authored open-source license explanation is Russian and base64 remains valid', () {
      final stellar = kOssEntries.firstWhere((entry) => entry.name == 'Stellar-API');
      final text = stellar.licenseText;
      expect(text, contains('Указание в README о лицензии'));
      expect(text, contains('исходный код Shizuku сохраняет лицензию Apache License 2.0.'));
      expect(RegExp(r'[\u3400-\u9fff]').hasMatch(text), isFalse);
    });

    test('Russian locale is selected explicitly for this fork', () {
      setAppLocale('ru');
      expect(appLocale.value.languageCode, 'ru');
      expect(isRussian, isTrue);
    });

    test('already-Russian workspace labels are not passed through source-key translation', () {
      setAppLocale('ru');
      expect(trIfNeeded('Рабочих областей пока нет'), 'Рабочих областей пока нет');
      expect(trIfNeeded('Рабочая область'), 'Рабочая область');

      final source = File('lib/widgets/workspace_drawer.dart').readAsStringSync();
      expect(source, contains("trIfNeeded('Рабочих областей пока нет')"));
      expect(source, contains("trIfNeeded('Рабочая область')"));
      expect(source, isNot(contains("tr('Рабочих областей пока нет')")));
      expect(source, isNot(contains("tr('Рабочая область')")));
    });

    test('language names are displayed in Russian UI', () {
      setAppLocale('ru');
      expect(tr('English'), 'Английский');
      expect(kLanguageNames['ru'], 'Русский');
    });

    test('language description does not promise a Chinese interface', () {
      final description = tr('中文 / English；未翻译的条目仍显示中文');
      expect(description, contains('Поддерживается русский интерфейс'));
      expect(description, isNot(contains('отображаются на китайском')));
      expect(description, isNot(contains('中文')));
    });

    test('all sub-agent detail group headings resolve to Russian', () {
      const headings = <String, String>{
        '资源消耗': 'Использование ресурсов',
        '版本': 'Версия',
        '历史执行': 'История выполнения',
        '前置任务': 'Предшествующие задачи',
        '步骤': 'Шаги',
        '消息': 'Сообщения',
        '工具': 'Инструменты',
        '交付物': 'Артефакты',
      };
      for (final entry in headings.entries) {
        expect(tr(entry.key), entry.value, reason: entry.key);
        expect(tr(entry.key), isNot('Недоступный текст'), reason: entry.key);
      }
    });

    test('technical UI descriptions use Russian terminology', () {
      expect(tr('待后端 B1 接入'), 'Ожидает подключения серверной части B1');
      expect(tr('重置失败：后端尚未支持重置'),
          'Не удалось сбросить: серверная часть пока не поддерживает сброс');
      expect(tr('后端未返回原因'), 'Серверная часть не сообщила причину');
      expect(tr('火山引擎 App ID'), 'ID приложения Volcengine');
      expect(tr('Skill技能'), 'Навыки');
      expect(tr('API Key 无效或已过期'), 'Неверный или просроченный API-ключ');
      expect(tr('Base URL 和模型都要填'), 'Укажите базовый URL и модель');
      expect(tr('请填写 API Key'), 'Укажите API-ключ');
      expect(tr('先填 Base URL 和模型名'), 'Сначала укажите базовый URL и название модели');
      expect(tr('❌ 路径不对（404）—— 请检查 Base URL 与协议类型'),
          '❌ Неверный путь (404). Проверьте базовый URL и тип протокола');
      expect(
        tr('接口返回了网页而非数据，请检查 Base URL 或代理'),
        'Сервер вернул HTML вместо данных. Проверьте базовый URL или прокси.',
      );
      expect(tr('保活状态 · 电池优化 · 自启动'),
          'Фоновая работа · Оптимизация батареи · Автозапуск');
      expect(tr('accessToken（掩码显示）'), 'Токен доступа (скрыт)');
      expect(tr('❌ API Key 不对或无权限（{status}）', args: {'status': 401}),
          '❌ Неверный API-ключ или недостаточно прав (HTTP 401)');
      expect(
        tr('· 手机离线时消息排队：Bot 收到的消息不会丢，回到 App 后按序处理。\\n'),
        '· Пока телефон не в сети, сообщения бота ставятся в очередь и не теряются; после возвращения в приложение они обрабатываются по порядку.\\n',
      );
      expect(
        tr('技能只影响"模型看到什么说明"，不绕过工具审批门禁：技能里要求的命令/写文件仍走同一套 Allow / NeedsApproval / Deny 判定。'),
        contains('разрешения, подтверждения или отклоняются по правилам безопасности'),
      );
      expect(
        tr('流式识别（内置）：14M 中文 streaming zipformer 已随 App 打包，约 24 MB，无需下载；点麦克风说话时会边说边出字，全程本机离线。'),
        contains('китайская потоковая модель Zipformer 14M'),
      );
    });

    test('known common Chinese source string resolves to Russian', () {
      expect(tr('取消'), 'Отмена');
      expect(tr('保存'), 'Сохранить');
      expect(
        tr('下载超时（网络较慢或节点拥堵）'),
        'Истекло время ожидания загрузки (медленная сеть или перегруженный сервер)',
      );
    });
    test('dynamic error details never leak untranslated text into Russian UI', () {
      final english = trUserMessage('安装失败：Connection refused');
      expect(english,
          'Не удалось установить: Неизвестная ошибка; попробуйте снова');
      expect(english, isNot(contains('Connection refused')));
      expect(RegExp(r'[\u3400-\u9fff]').hasMatch(english), isFalse);

      final mixed = trUserMessage('安装失败：Ошибка: connection refused');
      expect(mixed,
          'Не удалось установить: Неизвестная ошибка; попробуйте снова');
      expect(mixed, isNot(contains('connection refused')));
      expect(RegExp(r'[\u3400-\u9fff]').hasMatch(mixed), isFalse);
      final writeFailure = trUserMessage('写入技能目录失败（Permission denied）');
      expect(writeFailure,
          'Не удалось записать в каталог навыков: Неизвестная ошибка; попробуйте снова');
      expect(writeFailure, isNot(contains('Permission denied')));

      final backupFailure = trUserMessage('解析备份失败：Invalid archive');
      expect(backupFailure,
          'Не удалось разобрать резервную копию: Неизвестная ошибка; попробуйте снова');
      expect(backupFailure, isNot(contains('Invalid archive')));
    });


    test('starred-session labels resolve to Russian', () {
      // Shared keys must stay consistent because l10n.dart merges common first.
      for (final key in ['收藏对话', '没有收藏的对话', '取消收藏']) {
        expect(ruCommon[key], ruScreens[key],
            reason: 'Conflicting Russian dictionaries for key: $key');
      }
      expect(tr('收藏对话'), 'Избранные чаты');
      expect(tr('没有收藏的对话'), 'Избранных чатов нет');
      expect(tr('取消收藏'), 'Убрать из избранного');
      for (final source in ['收藏对话', '没有收藏的对话', '取消收藏']) {
        expect(tr(source), isNot(source), reason: 'Untranslated source key: $source');
        expect(RegExp(r'[\u3400-\u9fff]').hasMatch(tr(source)), isFalse,
            reason: 'Chinese fallback remains for: $source');
      }
    });

    test('JEV diagnostics and placeholders resolve to Russian', () {
      expect(
        tr('参数形状不符合平台要求'),
        'Формат параметров не соответствует требованиям сервиса',
      );
      expect(
        tr('模型权限：账号可能没有 {model} 的调用权限（「获取可用模型」的目录里查不到它时尤其可能）。',
            args: {'model': 'decision-model'}),
        'Недостаточно прав для модели decision-model. Это особенно вероятно, если модель отсутствует в списке «Получить доступные модели».',
      );
      expect(
        tr('连接失败（HTTP {status}）', args: {'status': 422}),
        'Ошибка подключения (HTTP 422)',
      );
      expect(
        tr('连接成功：决策服务返回「{decision}」，置信度 {pct}% · 耗时 {sec} 秒',
            args: {'decision': 'Да', 'pct': '91', 'sec': '0.4'}),
        'Подключение успешно: сервис вернул «Да», уверенность 91%, время ответа 0.4 с',
      );
      expect(
        tr('422 三类常见原因：① 参数形状（state + questions 报文形状） ② 上游限制（题数 >16 / 请求体 >1MiB / 上游过载、限流） ③ 模型权限（账号没有 {model} 的权限）',
            args: {'model': 'decision-model'}),
        contains('decision-model'),
      );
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
        '把任务交给它',
        '说一句话就行：整理文件、读文档、分析表格、写代码、查资料。\n它会在你的工作区里干活，边做边把步骤写进对话。',
        '也能直接操作手机',
        '让它「打开计算器按 7 加 8」「给某人发消息」这类事，它会真的去点屏幕。\n操作时桌面上会有一个小岛显示进度，随时能打断。',
        '两件事最好早点开',
        '· 通知：任务需要你审批时，即使你在别的 App 里也能收到提醒；\n· 电池「无限制」：长任务和这条提醒才不会被系统杀掉。\n都在「设置 › 设备权限」里，随时可以改。',
        '未发现监听端口',
        '发现端口：{ports}',
        '编译环境 · 未安装',
        '已安装 · 实际占用 {size}{version}',
        '约 415 MB · 需要联网下载{missing}',
        'Heracles 基于 GPL-3.0 开源，包含以下 {count} 个开源项目。',
        'Heracles 本体',
        '直接依赖',
        '二层依赖',
        '平台与原生',
        'SenseVoiceSmall · 已就绪',
        'SenseVoiceSmall · 准备中',
        'SenseVoiceSmall · 已下载',
        'SenseVoiceSmall · 下载中',
        'SenseVoiceSmall · 未下载',
        '读取图片、视频与文件（发送附件、处理素材）',
        '拍照后直接作为附件发送',
        '语音输入，把说的话转成文字',
        '任务完成与审批请求提醒',
        '设为「无限制」，后台任务和审批提醒才不会被系统杀掉',
        '后续自动化任务可能需要读写日历',
        '检测中',
        '未知',

        '本机通过 Stellar 提供 shell 能力',
        '（Root 模式，能力最强）',
        '（ADB/Shell 模式）',
        '授权请到 Stellar 的「授权应用」里查看。',
        '本机通过 Shizuku 提供 shell 能力。',
        '若 Shizuku 界面显示 0 个已授权应用，那是它自身的列表问题，不影响功能。',
        '未安装 Stellar / Shizuku。请先安装其一并启动服务，再回到这里点授权按钮。',
        'Stellar 服务在运行但尚未授权本 App —— 点上方按钮会弹出它的授权框。',
        '检测到管理器但服务未运行（或未授权）。',
        '请先在 Stellar / Shizuku 里启动服务，再回到这里点授权按钮。',
      ];
      for (final source in audited) {
        expect(tr(source), isNot(source), reason: 'Untranslated source key: $source');
        expect(RegExp(r'[\u3400-\u9fff]').hasMatch(tr(source)), isFalse,
            reason: 'Chinese fallback remains for: $source');
      }
      expect(tr('待处理 {count} 条', args: {'count': 3}), 'В очереди: 3');
      expect(tr('按推荐切换到「{name}」', args: {'name': 'Локально'}),
          'Переключить на рекомендуемый вариант «Локально»');
      expect(tr('调研员'), 'Исследователь');
      expect(tr('实现员'), 'Разработчик');
      expect(tr('审查员'), 'Рецензент');
      expect(tr('后台任务'), 'Фоновые задачи');
      expect(tr('已创建并切到{name}', args: {'name': 'feature'}), 'Создана ветка и выполнено переключение: feature');
      expect(tr('连接失败：{label}', args: {'label': 'timeout'}), 'Ошибка подключения: timeout');
    });

    test('model catalog upstream quota hint resolves to Russian', () {
      const source = '这个模型的上游额度（留空 = 用契约默认：窗口 128K / 输出 16384）';
      expect(
        tr(source),
        'Лимит этой модели у провайдера (оставьте пустым, чтобы использовать значения по умолчанию: контекст 128K / вывод 16384)',
      );
      expect(RegExp(r'[\u3400-\u9fff]').hasMatch(tr(source)), isFalse);
    });

    test('task progress counters resolve to Russian and preserve counts', () {
      expect(
        tr('进行中 {active} · 待处理 {pending} · 已完成 {done}',
            args: {'active': 1, 'pending': 2, 'done': 3}),
        'Выполняется: 1 · В очереди: 2 · Завершено: 3',
      );
      expect(tr('已取消 {count}', args: {'count': 4}), 'Отменено: 4');
    });

    test('run-tier notice explicitly says the new mode applies next run', () {
      const source = '本轮已开始，新档位从下次运行生效';
      expect(hasRussianTranslation(source), isTrue);
      expect(tr(source), 'Текущий запуск уже начался; новый режим вступит в силу при следующем запуске.');
      expect(RegExp(r'[\u3400-\u9fff]').hasMatch(tr(source)), isFalse);
    });

    test('tool call card labels resolve to Russian, including placeholders', () {
      expect(tr('复制'), 'Копировать');
      expect(tr('未激活'), 'Не активировано');
      expect(tr('读写'), 'Чтение и запись');
      expect(tr('用户'), 'Пользователь');
      expect(tr('没有生效：{error}', args: {'error': 'нет сети'}), 'Не удалось применить: нет сети');
      expect(tr('未授权'), 'Не авторизовано');
      expect(tr('不可用'), 'Недоступно');
      expect(tr('详情'), 'Подробности');
      expect(tr('否'), 'Нет');
      expect(tr('操作失败'), 'Операция не выполнена');
      expect(tr('已忽略'), 'Проигнорировано');
      expect(tr('模型未下载'), 'Модель не загружена');
      expect(tr('编辑提供商'), 'Изменить поставщика');
      expect(tr('填充 · 黑白'), 'Заливка · чёрно-белый');
      expect(tr('完整列表'), 'Полный список');
      expect(tr('标准'), 'Стандартный');
      expect(tr('准备失败：{error}', args: {'error': 'нет сети'}), 'Не удалось подготовить: нет сети');
      expect(tr('{count} 项未开启', args: {'count': 2}), 'Не включено: 2');
      expect(tr('{count} 个', args: {'count': 3}), '3 шт.');
      expect(tr('全局 {global} · 本工作区 {workspace}', args: {'global': 1, 'workspace': 2}), 'Глобально: 1 · эта рабочая область: 2');
      expect(tr('编译环境已装好'), 'Среда сборки установлена');
      expect(tr('失败：{error}', args: {'error': 'нет сети'}), 'Ошибка: нет сети');
      expect(tr('结果'), 'Результат');
      expect(
        tr('（已截断，共 {count} 字符）', args: {'count': 120}),
        '（обрезано, всего символов: 120）',
      );
      expect(
        tr('执行中… 结果将在完成后出现'),
        'Выполняется… результат появится после завершения',
      );
      expect(tr('退出码 {code}', args: {'code': 127}), 'Код завершения: 127');
      expect(tr('退出码 未知'), 'Код завершения: неизвестен');
      expect(tr('文件改动'), 'Изменения файлов');
      expect(tr('点击查看改动'), 'Нажмите, чтобы посмотреть изменения');
      expect(tr('模型原始输出'), 'Исходный вывод модели');
    });

    test('voice model download progress resolves to Russian', () {
      expect(tr('正在下载'), 'Загрузка…');
    });

    test('app update status labels resolve to Russian', () {
      expect(tr('共 {n} 条', args: {'n': 4}), 'Всего: 4');
      expect(tr('网络连接中断，请检查网络'), 'Соединение с сетью прервано. Проверьте подключение.');
      expect(tr('服务器返回异常'), 'Сервер вернул ошибку');
      expect(tr('服务器响应异常'), 'Некорректный ответ сервера');
      expect(tr('已取消下载'), 'Загрузка отменена');
      expect(tr('下载失败，请检查网络或改用浏览器下载'),
          'Не удалось скачать. Проверьте сеть или скачайте через браузер.');
      expect(tr('下载失败，请改用浏览器下载'),
          'Не удалось скачать. Попробуйте загрузить через браузер.');
      expect(tr('调起安装器失败'), 'Не удалось запустить установщик');
      expect(tr('包含功能更新与稳定性改进。'),
          'Включает новые функции и улучшения стабильности.');
      expect(tr('现在更新'), 'Обновить сейчас');
      expect(tr('发现新版本'), 'Доступна новая версия');
      expect(tr('用浏览器下载'), 'Скачать через браузер');
      expect(tr('稍后'), 'Позже');
    });

    test('missing Russian dictionary entries never fall back to Chinese', () {
      const missingKey = '未登记的测试词条';
      expect(hasRussianTranslation(missingKey), isFalse);
      expect(tr(missingKey), 'Недоступный текст');
      expect(tr(missingKey), isNot(contains('Перевод отсутствует')));
      expect(RegExp(r'[\u3400-\u9fff]').hasMatch(tr(missingKey)), isFalse);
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
        '· Пока телефон не в сети, сообщения бота ставятся в очередь и не теряются; после возвращения в приложение они обрабатываются по порядку.\n· Боты не могут обходить подтверждение: опасные действия по-прежнему требуют подтверждения на телефоне.',
      );
    });
  });
}
