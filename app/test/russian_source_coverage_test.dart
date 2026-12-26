import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:heracles/i18n/l10n.dart';
import 'package:heracles/screens/tutorial_screen.dart';
import 'package:heracles/models/settings.dart';

/// Static regression guard: literal Chinese keys passed to tr() must have
/// Russian entries across all Dart application source, including services and
/// app bootstrap code. This does not claim coverage of unwrapped UI literals.
String _withoutDartInterpolations(String value) {
  final result = StringBuffer();
  var index = 0;
  while (index < value.length) {
    if (value[index] != r'$') {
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
  test('onboarding step titles are translated by their shared title helper', () {
    setAppLocale('ru');
    final source = File('lib/screens/onboarding_wizard.dart').readAsStringSync();
    final titles = <String, String>{
      '第 1 步 · 激活沙箱': 'Шаг 1 · Активация песочницы',
      '第 2 步 · 选择外观': 'Шаг 2 · Выбор оформления',
      '第 3 步 · 连接模型': 'Шаг 3 · Подключение модели',
      '第 4 步 · 操控手机确认方式': 'Шаг 4 · Способ подтверждения управления телефоном',
      '第 5 步 · 开启权限': 'Шаг 5 · Включение разрешений',
      '第 6 步 · 语音识别': 'Шаг 6 · Распознавание речи',
    };
    for (final entry in titles.entries) {
      expect(tr(entry.key), entry.value, reason: entry.key);
    }
    expect(source, contains('Widget _pageTitle(Hue h, String text)'));
    expect(source, contains('          tr(text),'));
    for (final title in <String>[
      '第 1 步 · 激活沙箱',
      '第 2 步 · 选择外观',
      '第 4 步 · 操控手机确认方式',
      '第 5 步 · 开启权限',
      '第 6 步 · 语音识别',
    ]) {
      expect(
        source,
        contains("_pageTitle(h, '$title')"),
        reason: 'Title must use the shared translating helper: $title',
      );
    }
    expect(source, contains("tr('第 3 步 · 连接模型')"));
  });
  test('onboarding appearance labels are Russian and contain no Han characters', () {
    setAppLocale('ru');
    for (final value in AppAppearance.values) {
      expect(value.label, isNot(contains(RegExp(r'[\u3400-\u9fff]'))),
          reason: 'Untranslated appearance label: ${value.name}');
      expect(value.label, isNotEmpty);
    }
    for (final style in AppThemeStyle.values) {
      expect(style.label, isNot(contains(RegExp(r'[\u3400-\u9fff]'))),
          reason: 'Untranslated theme label: ${style.name}');
      expect(style.description, isNot(contains(RegExp(r'[\u3400-\u9fff]'))),
          reason: 'Untranslated theme description: ${style.name}');
      expect(style.label, isNotEmpty);
      expect(style.description, isNotEmpty);
    }

    final onboardingLabels = <String, String>{
      '深浅': 'Светлая/тёмная тема',
      '主题': 'Тема',
      '上一步': 'Назад',
      '下一步': 'Далее',
      '未配置 API Key': 'API-ключ не настроен',
      '添加第三方模型提供商': 'Добавить стороннего поставщика моделей',
    };
    for (final entry in onboardingLabels.entries) {
      final translated = tr(entry.key);
      expect(translated, isNot(contains(RegExp(r'[\u3400-\u9fff]'))),
          reason: 'Onboarding label leaked Han characters: ${entry.key}');
      expect(translated, isNot('Перевод отсутствует'),
          reason: 'Missing onboarding translation: ${entry.key}');
    }
  });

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
        // Every non-interpolated literal key must have a Russian dictionary entry.
        if (key.contains(String.fromCharCode(36))) continue;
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

  test('dynamic service messages are translated before reaching the UI', () {
    setAppLocale('ru');
    expect(trUserMessage('没有选择任何文件'), 'Файлы не выбраны');
    expect(
      trUserMessage('金额不能小于 0'),
      'Значение не может быть меньше 0',
    );
    expect(trUserMessage('已恢复偏好设置'), 'Настройки предпочтений восстановлены');
    expect(
      trUserMessage('已恢复 3 个模型配置与偏好设置'),
      'Восстановлены настройки моделей и предпочтения: 3',
    );
    expect(
      trUserMessage('已装上「PDF export」'),
      'Навык «PDF export» установлен',
    );
    expect(
      trUserMessage('解析备份失败：invalid JSON'),
      'Не удалось разобрать резервную копию: Сообщение недоступно на русском языке',
    );
    expect(
      trUserMessage('写入技能目录失败（permission denied）'),
      'Не удалось записать в каталог навыков: Сообщение недоступно на русском языке',
    );
    expect(
      trUserMessage('Operation failed'),
      'Сообщение недоступно на русском языке',
    );
    expect(
      trUserMessage('SocketException: Connection reset'),
      'Сообщение недоступно на русском языке',
    );
    expect(
      trUserMessage('Операция завершилась успешно'),
      'Операция завершилась успешно',
    );
    expect(
      trUserMessage('Ошибка: SocketException: Connection reset'),
      'Сообщение недоступно на русском языке',
    );
    expect(
      trUserMessage('Сбой при запуске: invalid configuration'),
      'Сообщение недоступно на русском языке',
    );
  });

  test('voice and skill screens localize dynamic service errors at UI sinks', () {
    final voiceSettings = File('lib/screens/voice_settings_screen.dart')
        .readAsStringSync();
    for (final sink in <String>[
      'trUserMessage(error)',
      'trUserMessage(state.error!)',
      'trUserMessage(_voice.prepareError!)',
      'trUserMessage(result.failures.first)',
      "trUserMessage(result.message ?? tr('未知原因'))",
    ]) {
      expect(voiceSettings, contains(sink), reason: sink);
    }
    final skillsScreen = File('lib/screens/skills_screen.dart')
        .readAsStringSync();
    final settingsScreen = File('lib/screens/settings_screen.dart')
        .readAsStringSync();
    for (final sink in <String>[
      'FriendlyError.format(r.error ?? tr(\'没能打开系统授权界面\')).message',
      '_shizukuMsg = trUserMessage(r.message);',
      'trUserMessage(budget?.message ?? \'Ожидает подключения серверной части B1\')',
      'trUserMessage(snap.message ?? tr(\'暂不可用\'))',
      'trUserMessage(e.message)',
      r"trUserMessage('$e')",
      'trUserMessage(err)',
      'FriendlyError.format(r.error ?? \'Не удалось очистить\').message',
      'trUserMessage(snap.message!)',
      'FriendlyError.format(r.error ?? tr(\'保存失败\')).message',
      'FriendlyError.format(res.error ?? tr(\'分享失败\')).message',
    ]) {
      expect(settingsScreen, contains(sink), reason: sink);
    }
    for (final sink in <String>[
      'FriendlyError.format(e.toString()).message',
      'FriendlyError.format(r.error ?? tr(\'未知原因\')).message',
      'FriendlyError.format(snap.error ?? tr(\'未知原因\')).message',
      'trUserMessage(e)',
    ]) {
      expect(skillsScreen, contains(sink), reason: sink);
    }
  });

  test('feature screens localize dynamic backend errors before display', () {
    final expectedSinks = <String, List<String>>{
      'lib/screens/agent_files_screen.dart': [
        r"tr('读取失败：{error}', args: {'error': trUserMessage(error!)})",
        r"tr('出错了：{error}', args: {'error': trUserMessage(_error!)})",
      ],
      'lib/background/agent_background_entry.dart': [
        r"error: 'Ошибка фонового выполнения: ${FriendlyError.format(e.toString()).message}'",
      ],
      'lib/services/automation_runner.dart': [
        r"FriendlyError.format(out.error ?? 'Выполнение не удалось (исполнитель не указал причину)').message",
        r"FriendlyError.format(e.toString()).message",
        r"Не удалось сохранить список задач автоматизации: ${FriendlyError.format(e.toString()).message}",
      ],
      'lib/screens/automation_screen.dart': [
        r"args: {'error': FriendlyError.format(e.toString()).message}",
        r"tr('失败：{error}', args: {'error': trUserMessage(err)})",
      ],
      'lib/screens/chat_screen.dart': [
        r"FriendlyError.format(res.error ?? tr('同步失败')).message",
        r"showIosToast(context, FriendlyError.format(notice).message);",
      ],
      'lib/screens/onboarding_wizard.dart': [
        r"_voiceMsg = r.ok ? tr('语音模型已就绪') : trUserMessage(r.message ?? '语音模型初始化失败')",
        r"trUserMessage('$e')",
      ],
      'lib/screens/sandbox_screen.dart': [
        r"args: {'error': trUserMessage(st.termuxError)}",
        r"tr('失败：{error}', args: {'error': trUserMessage(r.message)})",
        r"trUserMessage(f.reason)",
        r"trUserMessage(r.message)",
      ],
      'lib/screens/jev_settings_screen.dart': [
        r"trUserMessage(reason)",
        r"trUserMessage(r.failureMessage ?? tr('本地前置检查未通过'))",
        r"trUserMessage(transport)",
        r"_modelsError = trUserMessage(e.message)",
      ],
      'lib/screens/group_chat_screen.dart': [
        r"showHToast(context, trUserMessage(m));",
      ],
      'lib/screens/robot_access_screen.dart': [
        r"r.ok ? tr('已发送') : FriendlyError.format(trUserMessage(r.message)).message",
        r"r.ok ? tr('连接成功') : FriendlyError.format(trUserMessage(r.message)).message",
      ],
      'lib/screens/wireless_adb_screen.dart': [
        r"FriendlyError.format(r.error.isEmpty ? tr('打不开系统设置页') : r.error).message",
        r"FriendlyError.format(r.error.isEmpty ? tr('没能发出配对通知') : r.error).message",
      ],
      'lib/screens/search_settings_screen.dart': [
        r"_saveMessage = r.ok ? tr('已保存') : trUserMessage(r.message)",
        r"FriendlyError.format(trUserMessage(e.toString())).message",
        r"FriendlyError.format(e.toString()).message",
      ],
      'lib/screens/mcp_screen.dart': [
        r"FriendlyError.format(r.error ?? tr('保存失败')).message",
        r"FriendlyError.format(r.error ?? tr('删除失败')).message",
      ],
    };
    for (final entry in expectedSinks.entries) {
      final source = File(entry.key).readAsStringSync();
      for (final sink in entry.value) {
        expect(source, contains(sink), reason: '${entry.key}: $sink');
      }
    }
  });

  test('visible UI sinks do not contain raw Chinese literals', () {
    // Scan every Dart source file under lib: visible strings can be rendered
    // by feature modules, dialogs, services, and shared components outside the
    // screens/widgets directories. The sink patterns below remain intentionally
    // narrow to avoid treating arbitrary Chinese data/comments as visible UI.
    final roots = <Directory>[Directory('lib')];
    final cjk = RegExp(r'[\u3400-\u9fff]');
    final literal = r"'((?:\\.|[^'\\])*)'";
    // CJK inside a Dart interpolation expression is not literal UI copy.
    // Expressions such as tr("临时团队") already resolve through the Russian
    // dictionary. Remove interpolations with a linear brace scan so nested
    // expressions cannot trigger regex backtracking.
    final sinks = <RegExp>[
      RegExp(r"\b(?:Text|SelectableText)\s*\(\s*(?:const\s*)?" + literal),
      RegExp(r"\bTextSpan\s*\([^)]*?\btext\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bTooltip\s*\([^)]*?\bmessage\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bInputDecoration\s*\([^)]*?\b(?:labelText|hintText|helperText|errorText)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      // Custom design-system fields do not pass through InputDecoration or Text.
      // Scan their string-valued labels/hints directly so future UI copy cannot
      // bypass the localization wrapper just because it uses a shared widget.
      RegExp(r"\bHTextField\s*\([^)]*?\b(?:label|hint)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bHDropdown\s*\([^)]*?\b(?:label|hint)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bHTextField\s*\([^)]*?\berrorText\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bHDropdown\s*\([^)]*?\b(?:sheetTitle)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:HRadioOptionCard|HCheckOptionCard)\s*\([^)]*?\b(?:title|subtitle)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bHSlider\s*\([^)]*?\b(?:label|valueText)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bHSegmentedBar\s*\([^)]*?\blabels\s*:\s*\[[^\]]*?" + literal, dotAll: true),
      RegExp(r"\b(?:HDateField|HTimeField)\s*\([^)]*?\b(?:label|hint)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:_SectionLabel|SectionLabel|_groupLabel|groupLabel)\s*\(\s*(?:const\s*)?" + literal),
      RegExp(r"\b(?:CupertinoActionSheetAction|PopupMenuItem|DropdownMenuItem|MenuItemButton|MenuItem|NavigationRailDestination|FilterChip|ChoiceChip|ActionChip|InputChip)\s*\([^)]*?\b(?:label|text)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:showCupertinoModalPopup|showCupertinoDialog)\s*\([^)]*?\b(?:title|message)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:HOption|HOptionItem|HSegmentedOption|HMenuItem|HActionItem)\s*\([^)]*?\b(?:label|title|subtitle|hint)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:SnackBar|MaterialBanner|ScaffoldMessenger)\s*\([^)]*?\b(?:content|message)\s*:\s*(?:const\s*)?Text\s*\(\s*(?:const\s*)?" + literal, dotAll: true),
      // Shared settings widgets accept plain String values and render their own Text
      // internally, so the Text() sink above cannot see untranslated call-site literals.
      RegExp(r"\bSettingsSectionLabel\s*\(\s*(?:const\s*)?" + literal),
      RegExp(r"\bSettingsPill\s*\(\s*(?:const\s*)?" + literal),
      RegExp(r"\b(?:SettingsCard|SettingsRow)\s*\([^)]*?\b(?:title|subtitle)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bSettingsThemeCard\s*\([^)]*?\b(?:label|description)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      // Shared option/approval cards also own their text rendering.
      RegExp(r"\b(?:HRadioOptionCard|HCheckOptionCard|HOptionCard|BwOptionCard)\s*\([^)]*?\b(?:title|subtitle)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bBwActionCard\s*\([^)]*?\b(?:label|subtitle)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bSemantics\s*\([^)]*?\blabel\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:HButton|Button|TextButton|ElevatedButton|OutlinedButton|BottomNavigationBarItem|NavigationDestination|Tab)\s*\([^)]*?\blabel\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:AppBar|HAppBar|AlertDialog|CupertinoAlertDialog|SimpleDialog)\s*\([^)]*?\btitle\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      // Material list rows and selection controls render labels outside Text constructors.
      RegExp(r"\b(?:ListTile|ExpansionTile|CheckboxListTile|SwitchListTile|RadioListTile)\s*\([^)]*?\b(?:title|subtitle)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:PopupMenuItem|DropdownMenuItem|MenuItemButton|NavigationRailDestination)\s*\([^)]*?\b(?:child|label)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:ChoiceChip|FilterChip|InputChip|ActionChip|Chip|HChip)\s*\([^)]*?\b(?:label|tooltip|avatarLabel)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:HSectionHeader|HSectionTitle|HEmptyState|HStatusBadge)\s*\([^)]*?\b(?:title|subtitle|label|message)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:showIosToast|showHToast)\s*\([^,]+,\s*" + literal),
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
              bypassed.add(file.path + ':' + line.toString() + ': ' + literalText);
            }
          }
        }
      }
    }

    expect(
      bypassed,
      isEmpty,
      reason: 'Wrap raw Chinese UI literals in tr() or add a reviewed exception:\n'
          + bypassed.take(60).join('\n'),
    );
  });

  test('Russian translation arguments do not contain raw Chinese literals', () {
    final root = Directory('lib');
    final cjk = RegExp(r'[\\u3400-\\u9fff]');
    final argsMap = RegExp(r'\\bargs\\s*:\\s*\\{([^}]*)\\}', dotAll: true);
    final stringValues = RegExp(r":\\s*'((?:\\\\.|[^'\\\\])*)'");
    final violations = <String>[];

    for (final file in root
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))) {
      final source = file.readAsStringSync()
          .replaceAll(RegExp(r'/\\*[\\s\\S]*?\\*/'), '')
          .split('\\n')
          .map((line) => line.replaceFirst(RegExp(r'//.*
    final kotlinRoot = Directory('android/app/src/main/kotlin');
    final cjk = RegExp(r'[\\u3400-\\u9fff]');
    final literalUiSinks = <RegExp>[
      RegExp(r'\\.(?:setContentTitle|setContentText|setTicker|setTitle|setMessage)\\s*\\(\\s*"([^"]*)"'),
      RegExp(r'Toast\\.makeText\\s*\\([^,]+,\\s*"([^"]*)"'),
      RegExp(r'Snackbar\\.make\\s*\\([^,]+,\\s*"([^"]*)"'),
    ];
    final violations = <String>[];
    if (kotlinRoot.existsSync()) {
      for (final file in kotlinRoot.listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.kt'))) {
        final source = file.readAsStringSync().replaceAll(RegExp(r'/\\*[\\s\\S]*?\\*/'), '').split('\\n').map((line) => line.replaceFirst(RegExp(r'//.*
    setAppLocale('ru');
    expect(
      tr('上下文窗口，如 1M / 128K / 131072（默认 {placeholder}）',
          args: {'placeholder': 'Авто'}),
      'Контекстное окно, например 1M / 128K / 131072 (по умолчанию Авто)',
    );
    expect(
      tr('最大输出，如 32K / 32768（默认 {placeholder}）',
          args: {'placeholder': '16384'}),
      'Максимальный вывод, например 32K / 32768 (по умолчанию 16384)',
    );
    final providerTest = File('lib/widgets/provider_test_button.dart')
        .readAsStringSync();
    for (final sink in <String>[
      "tr('先填 Base URL 和模型名')",
      "tr('✅ 连接成功，模型回：{echo}', args: {",
      "tr('❌ API Key 不对或无权限（{status}）', args: {'status': res.statusCode})",
      "tr('❌ 路径不对（404）—— 请检查 Base URL 与协议类型')",
      "tr('❌ HTTP {status}：{snippet}', args: {'status': res.statusCode, 'snippet': FriendlyError.format(snippet).message})",
      "tr('TLS 握手被中断（若开着 VPN/代理，建议切节点或给该域名直连后重试）')",
      "tr('❌ 连不上：{hint}', args: {'hint': hint})",
    ]) {
      expect(providerTest, contains(sink), reason: sink);
    }
    final modelCatalog = File('lib/widgets/model_catalog_row.dart')
        .readAsStringSync();
    expect(modelCatalog, contains("tr('上下文窗口，如 1M / 128K / 131072（默认 {placeholder}）'"));
    expect(modelCatalog, contains("tr('最大输出，如 32K / 32768（默认 {placeholder}）'"));
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    expect(settings, contains("name: 'Qwen'"));
    expect(settings, contains("name: 'Zhipu AI'"));
    expect(settings, isNot(contains('通义千问')));
    expect(settings, isNot(contains('智谱')));
  });

  test('critical agent and background user-facing copy stays Russian', () {
    final localAgent = File('lib/services/local_agent.dart')
        .readAsStringSync()
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    final background = File('lib/background/agent_background_entry.dart')
        .readAsStringSync()
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    final forbidden = <String>[
      '请默认使用简体中文回复用户',
      '我先看看工作区里有什么',
      '工具调用预算已用',
      '模型 \$from 失败，已自动切换到',
      '后台保护未能启动',
      '这个任务上次在',
      '没有可用的模型配置（请先设置 API Key 与模型）',
    ];
    for (final phrase in forbidden) {
      expect(localAgent.contains(phrase), isFalse, reason: phrase);
      expect(background.contains(phrase), isFalse, reason: phrase);
    }
    expect(localAgent, contains('По умолчанию отвечай пользователю на русском языке'));
    expect(localAgent, contains('Сначала посмотрю, что находится в рабочей области'));
    expect(localAgent, contains('Использовано вызовов инструментов'));
    expect(background, contains('【Продолжение задачи】'));
    expect(background, contains('Нет доступной конфигурации модели'));
  });


  test('settings and decision model labels are Russian', () {
    final settings = File('lib/models/settings.dart').readAsStringSync();
    final jev = File('lib/models/jev.dart').readAsStringSync();
    final userFacingLabels = <String>[
      'Ручное подтверждение', 'Автоматически в рабочей области', 'Полный доступ',
      'Китайский', 'Английский', 'Светлая', 'Тёмная', 'Чёрно-белая',
      'Мягкая дымка', 'Северное сияние', 'Краткий', 'Стандартный',
      'Подробный', 'Отправить в очередь', 'Прервать и отправить',
      'Низкий', 'Высокий', 'Максимальный', 'Спрашивать каждый раз',
      'Всегда без подтверждения',
    ];
    for (final label in userFacingLabels) {
      expect(settings.contains(label), isTrue, reason: label);
    }
    expect(jev, contains("'Облако'"));
    expect(jev, contains("'Локальная 0,8B'"));
    expect(jev, contains("'Локальная 2B'"));
    expect(jev, contains('Обоснование из рассуждения модели решений'));
    expect(settings.contains("manual('手动审批'"), isFalse);
    expect(jev.contains("JevSource.cloud => '云端'"), isFalse);
  });

  test('user-visible local-agent summaries use Russian copy', () {
    final source = File('lib/services/local_agent.dart').readAsStringSync();
    for (final phrase in <String>[
      '任务被用户取消',
      '已用 \$tokensSpent / \$tokenLimit token',
      '连续 \$noProgressStreak 轮没有进展',
      '审批超时未决定，按拒绝处理',
      'Android 后台运行时限已到，任务已暂停。',
    ]) {
      expect(source.contains(phrase), isFalse, reason: phrase);
    }
    expect(source, contains('Задача отменена пользователем'));
    expect(source, contains('Использовано токенов: \$tokensSpent'));
    expect(source, contains('Истёк срок подтверждения; действие отклонено'));
  });


  test('attachment and automation service messages are Russian', () {
    final attachment = File('lib/services/attachment_text.dart').readAsStringSync();
    final automation = File('lib/services/automation_runner.dart').readAsStringSync();
    for (final phrase in <String>[
      '没有发送：本轮附件总量已达上限',
      '是空文件，没有发送',
      '无法直接读取内容',
      '没有可提取的文字',
      '写入任务清单失败',
      '任务不存在（可能已被删除）',
      '同一任务正在执行，本次跳过',
      '执行时异常：',
    ]) {
      expect(attachment.contains(phrase), isFalse, reason: phrase);
      expect(automation.contains(phrase), isFalse, reason: phrase);
    }
    expect(attachment, contains('достигнут лимит вложений'));
    expect(attachment, contains('Не удалось прочитать вложение'));
    expect(automation, contains('Задача отключена и не будет выполнена'));
    expect(automation, contains('Исключение во время выполнения'));
  });

  test('settings, goal, sub-agent and bot service copy stays Russian', () {
    final settings = File('lib/services/device_settings_capability.dart').readAsStringSync();
    final goals = File('lib/services/goal_service.dart').readAsStringSync();
    final subAgents = File('lib/services/sub_agent_controller.dart').readAsStringSync();
    final bots = File('lib/services/bot_service.dart').readAsStringSync();
    for (final phrase in <String>[
      '当前运行环境没有挂载实时设置控制器',
      '已将外观切换为',
      '轮次预算用尽，等你决定',
      '面向用户的解释、步骤、判据、证据和阻塞原因必须用俄语',
      '子代理服务未就绪',
      '请启用子代理并切换回原模型后恢复',
      '早上好，Heracles 在线待命中',
      '请先在 Heracles 设置中配置可用的模型与 API Key',
      '该操作需要你确认后才能继续',
    ]) {
      expect(settings.contains(phrase), isFalse, reason: phrase);
      expect(goals.contains(phrase), isFalse, reason: phrase);
      expect(subAgents.contains(phrase), isFalse, reason: phrase);
      expect(bots.contains(phrase), isFalse, reason: phrase);
    }
    expect(settings, contains('В текущем окружении не подключён контроллер настроек'));
    expect(goals, contains('Все объяснения для пользователя'));
    expect(subAgents, contains('Сервис дочерних агентов не готов'));
    expect(bots, contains('Доброе утро! Heracles на связи.'));
  });

  test('long session paging notices are localized in Russian', () {
    setAppLocale('ru');
    expect(
      tr(
        '（会话记录超过通道 1MB 上限：仅为省内存加载了最近 {count} 条；更早的消息仍在磁盘上，可继续加载。）',
        args: {'count': 200},
      ),
      'Показаны последние 200 записей истории, чтобы снизить расход памяти. Более ранние сообщения сохранены на диске и доступны для загрузки.',
    );
    expect(
      tr('（通道不支持尾部读取且记录超过 1MB：当前显示的是前 1MB 的末尾，**最新消息可能未显示**；请升级 App。）'),
      contains('последние сообщения могли не отобразиться'),
    );
    expect(
      tr('通道不支持尾部读取（旧宿主），且会话超过通道 1MB 上限：当前只拿到前 1MB，**最新消息可能未显示**。请升级 App 后重新打开会话。'),
      contains('последние сообщения могли не отобразиться'),
    );
    expect(
      tr(
        '通道不支持尾部读取（旧宿主）：仅为省内存加载了最近 {count} 条；更早的消息仍在磁盘上。',
        args: {'count': 200},
      ),
      contains('Загружены последние 200 записей'),
    );
    expect(
      tr(
        '（通道不支持尾部读取（旧宿主）：仅为省内存加载了最近 {count} 条；更早的消息仍在磁盘上。）',
        args: {'count': 200},
      ),
      contains('последние 200 записей'),
    );
  });

  test('skill installer outcomes and voice download notes stay Russian', () {
    setAppLocale('ru');
    expect(
      trUserMessage('拿不到技能目录（宿主未返回全局技能路径）'),
      'Не удалось получить каталог навыков: хост не вернул глобальный путь.',
    );
    expect(trUserMessage('一个文件都没读出来'), 'Не удалось прочитать ни одного файла.');
    expect(trUserMessage('没有可安装的技能文件'), 'Нет файлов навыка для установки.');
    expect(trUserMessage('认不出这是技能包'), 'Не удалось распознать пакет навыка.');

    final voice = File('lib/services/voice_service.dart').readAsStringSync()
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    expect(voice, contains(r"note: '${tr('正在下载')} ${f.name}',"));
    expect(voice, isNot(contains(r"note: '正在下载 ${f.name}',")));
  });

  test('terminal and file-preview user-facing messages are Russian', () {
    setAppLocale('ru');
    final terminal = File('lib/widgets/terminal_sheet.dart').readAsStringSync();
    final htmlPreview = File('lib/widgets/html_preview_view.dart').readAsStringSync();
    final filePreview = File('lib/widgets/file_preview_body.dart').readAsStringSync();

    for (final phrase in <String>[
      '内置终端命令：',
      '清屏',
      '恢复默认配色',
      '已切换配色：',
      '无效色号：',
      "name: '默认'",
      "name: '琥珀'",
      "name: '极简白'",
    ]) {
      expect(terminal.contains(phrase), isFalse, reason: phrase);
    }
    expect(terminal, contains('Встроенные команды терминала:'));
    expect(terminal, contains('Палитра изменена:'));
    expect(htmlPreview, contains("stripped.isEmpty ? tr('（空 HTML 页面）')"));
    expect(
      tr('已显示前 {shown} 页（共 {total} 页）', args: {'shown': 2, 'total': 8}),
      'Показаны первые 2 стр. из 8',
    );
    expect(tr('已保存：{name}', args: {'name': 'report.pdf'}), 'Сохранено: report.pdf');
    expect(trUserMessage('文件路径为空'), 'Путь к файлу не указан');
    expect(
      trUserMessage('复杂版式文件暂不支持原排版导出 PDF，可直接分享原文件'),
      'Экспорт PDF с сохранением сложной вёрстки пока не поддерживается. Можно поделиться исходным файлом.',
    );
    expect(trUserMessage('当前文件类型不支持按文本导出 PDF，可直接分享原文件'),
        'Этот тип файла нельзя экспортировать в PDF как текст. Можно поделиться исходным файлом.');
    expect(trUserMessage('分享失败'), 'Не удалось поделиться файлом');
    expect(trUserMessage('当前文件不支持导出 PDF'), 'Экспорт PDF для этого файла не поддерживается');
    expect(trUserMessage('生成 PDF 失败'), 'Не удалось создать PDF');
    expect(trUserMessage('保存 PDF 失败'), 'Не удалось сохранить PDF');
    expect(filePreview, contains("tr('已显示前 {shown} 页（共 {total} 页）'"));
    expect(filePreview, contains("tr('已保存：{name}'"));
  });


  test('device extension and browser capability responses are Russian', () {
    final extensions =
        File('lib/services/device_extra_capabilities.dart').readAsStringSync();
    final browser =
        File('lib/services/device_browser_capability.dart').readAsStringSync();
    for (final phrase in <String>[
      '读取剪贴板失败',
      '写入剪贴板失败',
      '当前没有已安装的技能',
      '当前没有已连接的 MCP 服务器',
      '内置浏览器尚未打开',
      '当前没有捕获到 JS 控制台错误日志',
    ]) {
      expect(extensions.contains(phrase) || browser.contains(phrase), isFalse,
          reason: phrase);
    }
    for (final phrase in <String>[
      'Не удалось прочитать буфер обмена',
      'Буфер обмена обновлён',
      'Установленные навыки отсутствуют',
      'Нет подключённых MCP-серверов',
    ]) {
      expect(extensions, contains(phrase), reason: phrase);
    }
    expect(browser, contains('Встроенный браузер не открыт'));
    expect(browser, contains('Ошибок консоли JavaScript пока нет'));
  });


  test('meeting participant failures use friendly Russian formatting', () {
    final source = File('lib/meeting/workspace.dart').readAsStringSync();
    expect(source, contains('FriendlyError.format(s["failed"][m.id].toString()).message'));
    expect(source, isNot(contains(': s["failed"][m.id] ??')));
  });

  test('meeting organization validation errors use friendly Russian formatting', () {
    final source = File('lib/meeting/organization.dart').readAsStringSync();
    expect(source, contains('FriendlyError.format(error.message.toString()).message'));
    expect(source, isNot(contains('tr(error.message)')));
  });

  test('decision and workspace file errors are formatted before display', () {
    final decision = File('lib/widgets/decision_panel.dart').readAsStringSync();
    expect(decision, contains('FriendlyError.format(jev.lastError!).message'));
    final workspace = File('lib/widgets/workspace_files_sheet.dart').readAsStringSync();
    expect(workspace, contains('FriendlyError.format(err).message'));
  });

  test('chat-plus, GitHub clone and cron errors use the shared Russian formatter', () {
    final githubConnect = File('lib/widgets/github_connect_sheet.dart').readAsStringSync();
    expect(githubConnect, contains('FriendlyError.format(r.reason).message'));
    expect(githubConnect, contains('FriendlyError.format((result as GitHubAuthFailure).reason).message'));
    expect(githubConnect, isNot(contains('_error = (result as GitHubAuthFailure).reason;')));
    expect(githubConnect, isNot(contains('_error = r.reason;')));
    final plus = File('lib/widgets/chat_plus_sheet.dart').readAsStringSync();
    expect(plus, contains('FriendlyError.format(e.toString()).message'));
    expect(plus, contains('FriendlyError.format(snap.error!).message'));
    expect(plus, isNot(contains(r"_filesError = '$e';")));
    expect(plus, isNot(contains(r"_skillsError = '$e';")));
    expect(plus, isNot(contains(r"_mcpsError = '$e';")));
    final git = File('lib/widgets/github_repo_sheet.dart').readAsStringSync();
    expect(git, contains('FriendlyError.format(r.reason).message'));
    final automation = File('lib/widgets/automation_task_sheet.dart').readAsStringSync();
    expect(automation, contains('FriendlyError.format(e.message.toString()).message'));
  });

  test('remaining dynamic preview and automation failures are localized', () {
    final preview = File('lib/widgets/file_preview_body.dart').readAsStringSync();
    expect(preview, contains('FriendlyError.format(data.error!).message'));
    final wiring = File('lib/services/automation_wiring.dart').readAsStringSync();
    expect(wiring, contains('FriendlyError.format(reason).message'));
    final search = File('lib/screens/search_settings_screen.dart').readAsStringSync();
    expect(search, contains('FriendlyError.format(e.toString()).message'));
    expect(search, isNot(contains(r"FriendlyError.format(trUserMessage('$e')).message")));
  });

  test('critical service outputs contain no executable Chinese strings', () {
    final paths = <String>[
      'lib/services/agent_background_client.dart',
      'lib/services/attachment_text.dart',
      'lib/services/automation_schedule_math.dart',
      'lib/services/automation_wiring.dart',
      'lib/services/background_protection.dart',
      'lib/services/config_backup_service.dart',
      'lib/services/custom_mode_store.dart',
      'lib/services/device_extra_capabilities.dart',
      'lib/services/foreground_ticker.dart',
      'lib/services/group_chat_store.dart',
      'lib/services/history_rows_loader.dart',
      'lib/services/image_input.dart',
      'lib/services/jev_service.dart',
      'lib/services/run_request_compose.dart',
      'lib/services/search_config_service.dart',
      'lib/services/skill_installer.dart',
      'lib/services/streaming_buffer_store.dart',
      'lib/services/usage_math.dart',
      'lib/services/voice_cloud_asr.dart',
      'lib/services/voice_input.dart',
      'lib/services/voice_tts.dart',
    ];
    for (final path in paths) {
      final source = File(path)
          .readAsStringSync()
          .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
      final executable = source
          .split('\n')
          .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
          .join('\n');
      expect(
        RegExp(r'[\u3400-\u9fff]').hasMatch(executable),
        isFalse,
        reason: '$path contains untranslated executable Chinese text',
      );
    }
  });

  test('critical widget error and status outputs stay Russian', () {
    final codeEditor = File('lib/widgets/code_editor_view.dart').readAsStringSync();
    expect(codeEditor, contains('FriendlyError.format(raw['));
    expect(codeEditor, contains('Канал записи недоступен'));
    expect(codeEditor, isNot(contains("?? '保存失败'")));

    final preview = File('lib/widgets/file_preview_body.dart').readAsStringSync();
    expect(preview, contains('FriendlyError.format(e.toString()).message'));
    expect(preview, contains('Экспорт этого файла в PDF не поддерживается'));

    final toolCard = File('lib/widgets/v04_tool_card.dart').readAsStringSync();
    expect(toolCard, contains("_row(h, 'Результат'"));
    expect(toolCard, contains('FriendlyError.format(first.isEmpty ? r : first).message'));

    final subAgent = File('lib/widgets/subagent_card.dart').readAsStringSync();
    expect(subAgent, contains('Сводка недоступна на русском языке'));
    expect(subAgent, contains('_safeSubAgentSummary(item.summary)'));
  });

  test('open-source license metadata labels are Russian', () {
    final data = File('lib/data/open_source_licenses.dart').readAsStringSync();
    final metadata = data
        .split('\n')
        .where((line) => line.trimLeft().startsWith('origin:') || line.trimLeft().startsWith('note:'))
        .join('\n');
    expect(RegExp(r'[\u3400-\u9fff]').hasMatch(metadata), isFalse);
    expect(metadata, contains('Клиентская часть'));
    expect(metadata, contains('Транзитивная зависимость'));
    final generator = File('tool/generate_oss_licenses.py').readAsStringSync();
    expect(generator, contains("tags.append('Клиентская часть')"));
    expect(generator, contains("origin[dep] = 'Транзитивная зависимость'"));
  });

  test('approval and workbench visible labels are Russian', () {
    final approval = File('lib/widgets/bw_approval.dart').readAsStringSync();
    expect(approval, contains('Удалять и перемещать любые файлы'));
    expect(approval, contains('Запрос закрыт и считается отклонённым'));
    expect(approval, isNot(contains('tr(line)')));
    expect(approval, isNot(contains('tr(descriptions[mode]!)')));
    expect(approval, isNot(contains('tr(kApprovalDismissedToast)')));
    expect(approval, isNot(contains('· 直接删除、移动任意文件')));
    final pane = File('lib/widgets/workbench_pane.dart').readAsStringSync();
    expect(pane, contains("'Файлы'"));
    expect(pane, contains("'Браузер'"));
    expect(pane, contains("'Терминал'"));
    expect(pane, contains("'Команда'"));
    final step = File('lib/widgets/stream_step.dart').readAsStringSync();
    expect(step, contains("step.title == 'Вывод текущего раунда'"));
    expect(step, contains("step.title == '本轮输出'"));
  });

  test('first-run tutorial is Russian and native route labels stay compatible', () {
    final tutorial = File('lib/screens/tutorial_screen.dart').readAsStringSync();
    expect(tutorial, contains('Поручите задачу ассистенту'));
    expect(tutorial, contains('Ассистент может управлять телефоном'));
    expect(tutorial, isNot(contains('把任务交给它')));
    expect(tutorial, isNot(contains('也能直接操作手机')));
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    expect(settings, contains("(_diag['route'] as String?) == 'Нет'"));
    expect(settings, contains("(_diag['route'] as String?) == '无'"));
  });

  test('default workspace label is Russian and legacy display names migrate', () {
    final registry = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/WorkspaceRegistry.kt',
    ).readAsStringSync();
    expect(registry, contains('APP_WORKSPACE_NAME = "Рабочая область по умолчанию"'));
    expect(registry, contains('storedName == LEGACY_APP_WORKSPACE_NAME'));
    expect(registry, contains('LEGACY_APP_WORKSPACE_NAME = "默认工作区"'));
    final model = File('lib/models/workspace.dart').readAsStringSync();
    expect(model, contains("name == 'Рабочая область по умолчанию'"));
    expect(model, contains("name == '默认工作区'"));
    final bot = File('lib/services/bot_service.dart').readAsStringSync();
    expect(bot, contains("name == 'Рабочая область по умолчанию'"));
    expect(bot, contains("name == '默认工作区'"));
  });

  test('native workspace, shell and skill bridge messages are Russian', () {
    final paths = <String>[
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceFs.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShell.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DevicePermissionChecker.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShellManager.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/SkillsBridge.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/MemoryStore.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/MeetingService.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentBuildService.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentSummaryHistory.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/McpConfigBridge.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/ShizukuManager.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceHealth.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/WirelessPairingService.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/IslandOverlay.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/FileSharePdfBridge.kt',
    ];
    for (final path in paths) {
      final source = File(path)
          .readAsStringSync()
          .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
      final executable = source
          .split('\n')
          .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
          .join('\n');
      expect(
        RegExp(r'[\u3400-\u9fff]').hasMatch(executable),
        isFalse,
        reason: '$path still contains Chinese executable text',
      );
    }
    final deviceChannel = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceChannel.kt',
    ).readAsStringSync();
    expect(deviceChannel, contains('Heracles ждёт подтверждения действия.'));
    expect(deviceChannel, contains(r'Внутренняя ошибка канала устройства (${e.javaClass.simpleName})'));
    final deviceChannelUiFailures = deviceChannel
        .split('\n')
        .where((line) => line.contains('failure(') || line.contains('reply('))
        .join('\n');
    expect(deviceChannelUiFailures, isNot(contains(r'${e.message}')));
    final deviceShellErrorSource = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShell.kt',
    ).readAsStringSync();
    expect(deviceShellErrorSource, contains(r'${e.javaClass.simpleName}'));
    expect(deviceShellErrorSource, isNot(contains(r'${e.message}')));
    expect(deviceChannel, isNot(contains('模型在等你确认一个操作')));
    final folderPicker = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/FolderPickerBridge.kt',
    ).readAsStringSync();
    expect(folderPicker, contains('Heracles может читать и записывать только в настоящую папку рабочей области.'));
    expect(folderPicker, isNot(contains('请选择「内部存储」里的一个子文件夹')));
    final camera = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/CameraBridge.kt',
    ).readAsStringSync();
    expect(camera, contains('Не удалось открыть камеру. Проверьте разрешение'));
    expect(camera, isNot(contains('无法打开相机')));
    final agentChat = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentChatService.kt',
    ).readAsStringSync();
    final agentChatCode = agentChat
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    for (final oldMessage in <String>[
      '任务执行中',
      '正在处理…',
      '全部暂停',
      '任务完成',
      '任务失败：',
      '网络中断，等待重试…',
      '有操作需要你确认',
      '任务需要屏幕操作，等你解锁后继续',
    ]) {
      expect(agentChatCode, isNot(contains(oldMessage)), reason: oldMessage);
    }
    expect(agentChatCode, contains('Выполнение задачи'));
    expect(agentChatCode, contains(r'"step" -> "Выполняется очередной шаг задачи"'));
    expect(agentChatCode, contains(r'"failed" -> "Задача завершилась с ошибкой"'));
    expect(agentChatCode, contains(r'"network_wait" -> "Соединение потеряно; ожидание повтора…"'));
    expect(agentChatCode, isNot(contains(r'"failed" -> "Ошибка задачи: $msg"')));
    expect(agentChatCode, isNot(contains(r'"network_wait" -> if (msg.isNotEmpty()) msg')));
    expect(agentChatCode, contains('Задача завершена'));
    final deviceShell = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShell.kt',
    ).readAsStringSync();
    expect(deviceShell, contains('Команда отменена до запуска'));
    expect(deviceShell, isNot(contains('命令在启动前已取消')));
  });

  test('device capabilities has no executable Chinese UI/tool-result strings', () {
    final source = File('lib/services/device_capabilities.dart')
        .readAsStringSync()
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
    final executable = source
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    expect(
      RegExp(r'[\u3400-\u9fff]').hasMatch(executable),
      isFalse,
      reason: 'Executable device capability strings must be Russian; '
          'Chinese is allowed only in comments/documentation.',
    );
  });

  test('device capability responses use Russian wording', () {
    final source =
        File('lib/services/device_capabilities.dart').readAsStringSync();
    for (final phrase in <String>[
      '无障碍观察没有返回界面 XML。',
      '动作已执行。',
      '请把这条报给开发者',
      '读取二进制失败（通道未返回 bytes）',
      '当前环境不支持二进制读取（通道缺失）',
      '命令为空。',
      'Run 已取消，设备命令未启动。',
      '沙箱拒绝了这次执行',
      '搜索服务返回空结果（没有可用条目）。',
      'URL 里没有主机名',
      '文件不存在：',
      '命令**根本没有执行**',
      '宿主没有返回全局技能目录',
      '⚠️ 输出已截断',
      '手机接管通道失败（无错误详情）。',
      '设备通道返回了失败，但没有给出原因',
      r"'文件太大（${_formatSize(size)}，上限 '",
      '已发送通知',
      '发送通知失败（原因未知）',
      '当前环境不支持本地通知（通道缺失）',
      '已记入',
    ]) {
      expect(source, isNot(contains(phrase)), reason: phrase);
    }
    for (final phrase in <String>[
      'Средство наблюдения доступности не вернуло XML интерфейса.',
      'Действие выполнено.',
      'Ответ канала exec.run имеет неверный формат: отсутствует код завершения. Сообщите об этом разработчику.',
      'Не удалось прочитать двоичные данные',
      'Текущая среда не поддерживает чтение двоичных данных',
      'Команда не должна быть пустой.',
      'Запуск отменён: команда на устройстве не выполнялась.',
      'Песочница отклонила выполнение',
      'Поисковая служба вернула пустой результат.',
      'В URL отсутствует имя хоста',
      'Файл не найден:',
      'Удалено:',
      'Команда **вообще не запускалась**.',
      'Хост не вернул общий каталог навыков',
      '⚠️ Вывод обрезан:',
      'Не удалось управлять телефоном: канал не вернул подробности ошибки.',
      'Канал устройства сообщил об ошибке',
      'Файл слишком большой (',
      'Уведомление отправлено',
      'Не удалось отправить уведомление: причина неизвестна.',
      'Текущая среда не поддерживает локальные уведомления: канал недоступен.',
      'Сохранено в памяти',
    ]) {
      expect(source, contains(phrase), reason: phrase);
    }
  });


  test('chat screen sanitizes exception messages before Russian interpolation', () {
    final source = File('lib/screens/chat_screen.dart').readAsStringSync();
    expect(source, isNot(contains("args: {'error': e}")));
    expect(
      source.split("args: {'error': FriendlyError.format(e.toString()).message}").length - 1,
      6,
      reason: 'All six error interpolations across five catch blocks must translate dynamic exception text.',
    );
    expect(source, contains('String? _localizedToolResult(String? result, bool? ok)'));
    expect(source, contains("decoded['ok'] == false"));
    expect(source, contains("result: _localizedToolResult(e.result ?? 'Ошибка выполнения инструмента', e.ok)"));
  });

  test('tutorial page titles and body copy are direct Russian copy', () {
    expect(kTutorialPages, isNotEmpty);
    final source = File('lib/screens/tutorial_screen.dart').readAsStringSync();
    expect(source, contains('page.title,'));
    expect(source, contains('page.body,'));
    expect(source, isNot(contains('tr(page.title)')));
    expect(source, isNot(contains('tr(page.body)')));
    for (final page in kTutorialPages) {
      expect(
        RegExp(r'[\u0400-\u04ff]').hasMatch(page.title),
        isTrue,
        reason: 'Tutorial title must contain Russian text: ${page.title}',
      );
      expect(
        RegExp(r'[\u0400-\u04ff]').hasMatch(page.body),
        isTrue,
        reason: 'Tutorial body must contain Russian text: ${page.body}',
      );
      expect(RegExp(r'[\u3400-\u9fff]').hasMatch(page.title), isFalse);
      expect(RegExp(r'[\u3400-\u9fff]').hasMatch(page.body), isFalse);
    }
  });


  test('JEV server diagnostic messages are sanitized before Russian UI display', () {
    setAppLocale('ru');
    final source = File('lib/screens/jev_settings_screen.dart').readAsStringSync();
    expect(source, contains("trUserMessage(d.serverMessage ?? '—')"));
    expect(source, isNot(contains(r"message：${d.serverMessage")));
    expect(
      trUserMessage('未知的服务器错误内容'),
      'Операция не выполнена',
    );
    expect(RegExp(r'[\u3400-\u9fff]').hasMatch(
      trUserMessage('未知的服务器错误内容'),
    ), isFalse);
  });


  test('screens sanitize raw exceptions before displaying dynamic errors', () {
    final expected = <String, List<String>>{
      'lib/screens/mcp_screen.dart': [
        'FriendlyError.format(trUserMessage(e.toString())).message',
      ],
      'lib/screens/onboarding_wizard.dart': [
        r"FriendlyError.format(trUserMessage('$e')).message",
      ],
      'lib/screens/robot_access_screen.dart': [
        r"FriendlyError.format(trUserMessage('$e')).message",
      ],
      'lib/screens/search_settings_screen.dart': [
        'FriendlyError.format(e.toString()).message',
      ],
      'lib/screens/settings_screen.dart': [
        r"FriendlyError.format(trUserMessage('$e')).message",
      ],
      'lib/screens/jev_settings_screen.dart': [
        r"failureMessage: FriendlyError.format(e.toString()).message",
      ],
    };
    for (final entry in expected.entries) {
      final source = File(entry.key).readAsStringSync();
      for (final expression in entry.value) {
        expect(source, contains(expression),
            reason: '${entry.key} must sanitize dynamic exception output');
      }
    }
    final mcp = File('lib/screens/mcp_screen.dart').readAsStringSync();
    final onboarding = File('lib/screens/onboarding_wizard.dart').readAsStringSync();
    final robot = File('lib/screens/robot_access_screen.dart').readAsStringSync();
    final search = File('lib/screens/search_settings_screen.dart').readAsStringSync();
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    final jev = File('lib/screens/jev_settings_screen.dart').readAsStringSync();
    final voice = File('lib/screens/voice_settings_screen.dart').readAsStringSync();
    expect(mcp, isNot(contains('_error = e.toString();')));
    expect(onboarding, isNot(contains(r"_sandboxError = '$e';")));
    expect(robot, isNot(contains(r"_qrStatus = '$e';")));
    expect(search, isNot(contains('_readError = e.toString();')));
    expect(settings, isNot(contains(r"_memoryFileError = '$e';")));
    expect(settings, isNot(contains(r"MemoryScopeSnapshot.error('$e')")));
    expect(jev, isNot(contains(r"failureMessage: '$e'")));
    expect(onboarding, contains('FriendlyError.format(trUserMessage(st.termuxError)).message'));
    expect(robot, contains('FriendlyError.format(trUserMessage(r.message)).message'));
    expect(voice, contains('FriendlyError.format(trUserMessage(state.error!)).message'));
    expect(voice, contains('FriendlyError.format(trUserMessage(_voice.prepareError!)).message'));
    expect(onboarding, contains(r"FriendlyError.format(trUserMessage('$e')).message"));
    expect(onboarding, contains("FriendlyError.format(trUserMessage(st.termuxError)).message"));
    expect(search, contains("FriendlyError.format(e.toString()).message"));
    expect(settings, contains("FriendlyError.format(trUserMessage(e.message)).message"));
    expect(settings, contains(r"FriendlyError.format(trUserMessage('$e')).message"));
    final capabilities = File('lib/services/device_capabilities.dart').readAsStringSync();
    final automationWiring = File('lib/services/automation_wiring.dart').readAsStringSync();
    expect(capabilities, contains("import '../i18n/l10n.dart';"));
    expect(capabilities, contains(r"${trUserMessage(_humanize(e))}"));
    expect(capabilities, contains(r"${trUserMessage(e.toString())}"));
    expect(capabilities, isNot(contains('Глобальная памятьпамять')));
    expect(automationWiring, contains('FriendlyError.format(reason).message'));
  });

  test('native meeting service errors never expose raw exception text', () {
    final source = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/MeetingService.kt',
    ).readAsStringSync();
    expect(
      source,
      contains('result.error("meeting_service", meetingServiceFailureMessage(), null)'),
    );
    expect(source, contains('Не удалось выполнить команду службы встречи'));
    expect(
      source,
      isNot(contains('result.error("meeting_service", e.message, null)')),
    );
  });


  test('native browser script errors do not expose exception details', () {
    final native = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/InAppBrowserFactory.kt',
    ).readAsStringSync();
    final browser = File('lib/widgets/in_app_browser_sheet.dart').readAsStringSync();
    expect(native, contains('result.success("__HERACLES_NATIVE_SCRIPT_ERROR__")'));
    expect(native, isNot(contains(r'result.success("ERR:${e.message}")')));
    expect(browser, contains("static const String _nativeScriptError = '__HERACLES_NATIVE_SCRIPT_ERROR__'"));
    expect(browser, contains('Не удалось выполнить действие в браузере'));
    expect(browser, contains('if (_isNativeScriptError(res)) return _scriptFailure();'));
    expect(browser, contains('if (_isNativeScriptError(result)) return _scriptFailure();'));
    expect(browser, contains('if (_isNativeScriptError(html)) return _scriptFailure();'));
  });


  test('native and platform error sinks do not expose raw exception messages', () {
    final mainActivity = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/MainActivity.kt',
    ).readAsStringSync();
    final camera = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/CameraBridge.kt',
    ).readAsStringSync();
    final picker = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/FilePickerBridge.kt',
    ).readAsStringSync();
    expect(mainActivity, contains('Не удалось открыть меню отправки'));
    expect(mainActivity, contains('Не удалось запустить системный установщик'));
    expect(mainActivity, contains('Не удалось открыть настройки разрешений'));
    expect(mainActivity, isNot(contains('e.message ?: "Не удалось поделиться"')));
    expect(mainActivity, isNot(contains(r'Не удалось запустить установщик: ${e.message}')));
    expect(camera, contains('error?.invoke("Не удалось обработать результат камеры")'));
    expect(picker, contains('error?.invoke("Не удалось обработать выбранные файлы")'));

    final update = File('lib/services/app_update_service.dart').readAsStringSync();
    final backup = File('lib/services/config_backup_service.dart').readAsStringSync();
    final capabilities = File('lib/services/device_capabilities.dart').readAsStringSync();
    final voice = File('lib/services/voice_service.dart').readAsStringSync();
    expect(update, contains('FriendlyError.format(nativeError).message'));
    expect(update, contains('FriendlyError.format(e.toString()).message'));
    expect(backup, contains('FriendlyError.format(e.toString()).message'));
    expect(capabilities, contains('FriendlyError.format(e.message ?? e.code).message'));
    expect(capabilities, isNot(contains(r'${e.message ?? e.code}')));
    expect(voice, contains('FriendlyError.format(e.message ?? e.type.name).message'));
    expect(voice, contains('FriendlyError.format(e.toString()).message'));
  });


  test('native voice and wireless ADB errors use safe Russian messages', () {
    final voice = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/VoiceRecorder.kt',
    ).readAsStringSync();
    final adb = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/WirelessAdbBridge.kt',
    ).readAsStringSync();
    expect(voice, contains('Не удалось открыть микрофон. Проверьте разрешение на запись звука.'));
    expect(voice, isNot(contains(r'Не удалось открыть микрофон (${e.javaClass.simpleName}:')));
    expect(adb, contains('Не удалось выполнить команду беспроводного ADB'));
    expect(adb, contains('Не удалось открыть системные настройки'));
    expect(adb, contains('ExecOut(-1, "Не удалось запустить adb", false)'));
    expect(adb, isNot(contains(r'Ошибка вызова беспроводного ADB: ${e.javaClass.simpleName}')));
  });


  test('native device health, Termux, and sandbox errors avoid raw exception text', () {
    final health = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceHealth.kt',
    ).readAsStringSync();
    final termux = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/EmbeddedTermuxRuntime.kt',
    ).readAsStringSync();
    final sandbox = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/SandboxBridge.kt',
    ).readAsStringSync();
    expect(health, contains('failure("Не удалось прочитать данные о состоянии устройства")'));
    expect(health, isNot(contains(r'e.javaClass.simpleName}: ${e.message}')));
    expect(termux, contains('Не удалось запустить Termux. Проверьте, установлен ли Termux и доступна ли среда.'));
    expect(termux, isNot(contains(r'Не удалось запустить Termux: ${e.message}')));
    expect(sandbox, contains('private fun safeSandboxError(cause: Throwable, fallback: String)'));
    expect(sandbox, contains('val code = (cause as? SandboxException)?.code'));
    expect(sandbox, isNot(contains('?.code?.takeIf { it.isNotBlank() }')));
    expect(sandbox, contains('failure(safeSandboxError(e, "Не удалось выполнить операцию песочницы"))'));
    expect(sandbox, isNot(contains('e.message ?: e.javaClass.simpleName')));
    expect(sandbox, isNot(contains(r'${e.javaClass.simpleName}: ${e.message}')));
  });


  test('native filesystem, shell, Shizuku, and renderer errors are sanitized', () {
    final fs = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceFs.kt',
    ).readAsStringSync();
    final shell = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShellManager.kt',
    ).readAsStringSync();
    final shizuku = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/ShizukuManager.kt',
    ).readAsStringSync();
    final renderer = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/HtmlToImageRenderer.kt',
    ).readAsStringSync();
    final sandbox = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/SandboxBridge.kt',
    ).readAsStringSync();
    expect(fs, contains('fail("Недопустимый параметр")'));
    expect(fs, isNot(contains('Ошибка файловой операции:')));
    expect(fs, isNot(contains('Синхронизация не удалась:')));
    expect(shell, contains('onResult(false, "Не удалось запросить разрешение Stellar")'));
    expect(shell, isNot(contains('Не удалось запросить разрешение Stellar:')));
    expect(shizuku, contains('onResult(false, "Не удалось запросить разрешение Shizuku")'));
    expect(shizuku, isNot(contains('Не удалось запросить разрешение Shizuku:')));
    expect(renderer, contains('Не удалось отрисовать или сохранить изображение'));
    expect(renderer, isNot(contains('Не удалось отрисовать или сохранить изображение:')));
    expect(sandbox, isNot(contains('failure(e.message ?: e.javaClass.simpleName)')));
    expect(sandbox, contains('safeSandboxError(e, "Не удалось выполнить операцию песочницы")'));
  });


  test('agent bridge platform and memory errors are formatted before return', () {
    final bridge = File('lib/services/agent_bridge.dart').readAsStringSync();
    expect(bridge, contains('FriendlyError.format(e.message ?? e.code).message'));
    expect(bridge, isNot(contains('throw AgentBridgeException(e.message ?? e.code)')));
    expect(bridge, isNot(contains('error: e.message);')));
    expect(bridge, isNot(contains('MemoryWriteResult.failure(e.message)')));
    expect(bridge, contains('FriendlyError.format(e.toString()).message'));
  });

  test('all native Kotlin UI sinks avoid raw Chinese literals', () {
    final root = Directory('android/app/src/main/kotlin');
    expect(root.existsSync(), isTrue);
    final files = root
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.kt'));
    final cjk = RegExp(r'[\u3400-\u9fff]');
    final literal = r'"((?:\\.|[^"\\])*)"';
    final sinks = <RegExp>[
      RegExp(r'\b(?:setTitle|setMessage|setText|setContentTitle|setContentText|setTicker|setSubText|setBigText|setAccessibilityPaneTitle|announceForAccessibility)\s*\(\s*' + literal, dotAll: true),
      RegExp(r'\bToast\s*\.\s*makeText\s*\([^,]+,\s*' + literal, dotAll: true),
      RegExp(r'\b(?:contentDescription|accessibilityPaneTitle)\s*=\s*' + literal),
      RegExp(r'\b(?:TextView|Button|TextInputLayout)\s*\([^)]*?\b(?:text|hint|contentDescription)\s*=\s*' + literal, dotAll: true),
    ];
    final violations = <String>[];
    for (final file in files) {
      final source = file.readAsStringSync()
          .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
          .split('\n')
          .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
          .join('\n');
      for (final sink in sinks) {
        for (final match in sink.allMatches(source)) {
          final value = match.group(1)!;
          if (!cjk.hasMatch(value)) continue;
          final line = source.substring(0, match.start).split('\n').length;
          violations.add(file.path + ':' + line.toString() + ': ' + value);
        }
      }
    }
    expect(
      violations,
      isEmpty,
      reason: 'Native Android UI contains untranslated Chinese literals:\n' +
          violations.take(60).join('\n'),
    );
  });
  test('Android notification UI strings are Russian and contain no missing-translation fallback', () {
    final nativeRoot = Directory('android/app/src/main/kotlin');
    expect(nativeRoot.existsSync(), isTrue,
        reason: 'Android native source directory must be present for this audit');
    final files = nativeRoot
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.kt'));
    final cjk = RegExp(r'[\u3400-\u9fff]');
    final uiCalls = RegExp(
      r'\.setContent(?:Title|Text)\s*\(\s*"((?:\\.|[^"\\])*)"',
    );
    final violations = <String>[];
    for (final file in files) {
      final source = file.readAsStringSync();
      if (source.contains('Перевод отсутствует')) {
        violations.add('${file.path}: contains missing-translation fallback');
      }
      for (final match in uiCalls.allMatches(source)) {
        final value = match.group(1)!;
        if (cjk.hasMatch(value)) {
          violations.add('${file.path}: untranslated notification text: $value');
        }
      }
    }
    expect(violations, isEmpty,
        reason: 'Native notification localization issues:\n${violations.join('\n')}');
    final bridge = File('lib/services/agent_bridge.dart').readAsStringSync();
    expect(bridge, contains("return 'Откройте Heracles, чтобы ответить на вопрос модели.';"));
    expect(bridge, contains("return 'Откройте Heracles, чтобы проверить запрос и подтвердить или отклонить действие.';"));
    expect(bridge, isNot(contains(r"return '$clipped")));

    final buildProgress = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/BuildTaskProgress.kt',
    ).readAsStringSync();
    expect(buildProgress, contains('val safeTitle = if (title.any')); 
    expect(buildProgress, contains('val safeText = if (text.any'));
    expect(buildProgress, contains('Выполняется этап сборки…'));
    expect(buildProgress, isNot(contains('AgentBuildService.progress(context, text)')));

    final backgroundChat = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentChatService.kt',
    ).readAsStringSync();
    expect(backgroundChat, contains('"step" -> "Выполняется очередной шаг задачи"'));
    expect(backgroundChat, isNot(contains(r'"step" -> "Выполняется шаг $step"')));

  });

  test('provider and integration credential field labels are Russian', () {
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    final onboarding = File('lib/screens/onboarding_wizard.dart').readAsStringSync();
    final voice = File('lib/screens/voice_settings_screen.dart').readAsStringSync();
    final robots = File('lib/screens/robot_access_screen.dart').readAsStringSync();
    final mcp = File('lib/screens/mcp_screen.dart').readAsStringSync();

    for (final source in <String>[settings, onboarding]) {
      expect(source, contains("label: 'Базовый URL'"));
      expect(source, contains("label: 'API-ключ'"));
      expect(source, isNot(contains("label: 'Base URL'")));
      expect(source, isNot(contains("label: 'API Key'")));
    }
    for (final source in <String>[onboarding, voice]) {
      expect(source, contains("label: 'Ключ API DashScope'"));
      expect(source, contains("hint: 'Ключ доступа / токен'"));
      expect(source, isNot(contains("hint: 'Access Key / Token'")));
      expect(source, contains("label: 'ID приложения'"));
      expect(source, contains("label: 'Токен доступа'"));
      expect(source, contains("label: 'ID ресурса'"));
      expect(source, isNot(contains("label: 'DashScope API Key'")));
      expect(source, isNot(contains("label: 'Access Token'")));
    }
    for (final label in <String>[
      "label: 'Секрет приложения'",
      "label: 'Секрет клиента'",
      "label: 'Токен бота'",
    ]) {
      expect(robots, contains(label), reason: label);
    }
    expect(robots, isNot(contains("label: 'App Secret'")));
    expect(robots, isNot(contains("label: 'ClientSecret'")));
    expect(robots, isNot(contains("label: 'Bot Token'")));
    expect(mcp, contains("label: 'Команда (stdio)'"));
    expect(mcp, contains("label: 'URL (HTTP)'"));
    expect(mcp, isNot(contains("label: 'command（stdio）'")));
    expect(mcp, isNot(contains("label: 'url（http）'")));
  });

}), ''))
          .join('\\n');
      for (final sink in sinks) {
        for (final match in sink.allMatches(source)) {
          final value = match.group(1)!;
          if (!cjk.hasMatch(value)) continue;
          final line = source.substring(0, match.start).split('\\n').length;
          violations.add('${file.path}:$line: $value');
        }
      }
    }
    expect(
      violations,
      isEmpty,
      reason: 'Native Android UI contains untranslated Chinese literals:\\n${violations.take(60).join('\\n')}',
    );
  });

  test('Android notification UI strings are Russian and contain no missing-translation fallback', () {
    final nativeRoot = Directory('android/app/src/main/kotlin');
    expect(nativeRoot.existsSync(), isTrue,
        reason: 'Android native source directory must be present for this audit');
    final files = nativeRoot
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.kt'));
    final cjk = RegExp(r'[\u3400-\u9fff]');
    final uiCalls = RegExp(
      r'\.setContent(?:Title|Text)\s*\(\s*"((?:\\.|[^"\\])*)"',
    );
    final violations = <String>[];
    for (final file in files) {
      final source = file.readAsStringSync();
      if (source.contains('Перевод отсутствует')) {
        violations.add('${file.path}: contains missing-translation fallback');
      }
      for (final match in uiCalls.allMatches(source)) {
        final value = match.group(1)!;
        if (cjk.hasMatch(value)) {
          violations.add('${file.path}: untranslated notification text: $value');
        }
      }
    }
    expect(violations, isEmpty,
        reason: 'Native notification localization issues:\n${violations.join('\n')}');
    final bridge = File('lib/services/agent_bridge.dart').readAsStringSync();
    expect(bridge, contains("return 'Откройте Heracles, чтобы ответить на вопрос модели.';"));
    expect(bridge, contains("return 'Откройте Heracles, чтобы проверить запрос и подтвердить или отклонить действие.';"));
    expect(bridge, isNot(contains(r"return '$clipped")));

    final buildProgress = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/BuildTaskProgress.kt',
    ).readAsStringSync();
    expect(buildProgress, contains('val safeTitle = if (title.any')); 
    expect(buildProgress, contains('val safeText = if (text.any'));
    expect(buildProgress, contains('Выполняется этап сборки…'));
    expect(buildProgress, isNot(contains('AgentBuildService.progress(context, text)')));

    final backgroundChat = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentChatService.kt',
    ).readAsStringSync();
    expect(backgroundChat, contains('"step" -> "Выполняется очередной шаг задачи"'));
    expect(backgroundChat, isNot(contains(r'"step" -> "Выполняется шаг $step"')));

  });

  test('provider and integration credential field labels are Russian', () {
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    final onboarding = File('lib/screens/onboarding_wizard.dart').readAsStringSync();
    final voice = File('lib/screens/voice_settings_screen.dart').readAsStringSync();
    final robots = File('lib/screens/robot_access_screen.dart').readAsStringSync();
    final mcp = File('lib/screens/mcp_screen.dart').readAsStringSync();

    for (final source in <String>[settings, onboarding]) {
      expect(source, contains("label: 'Базовый URL'"));
      expect(source, contains("label: 'API-ключ'"));
      expect(source, isNot(contains("label: 'Base URL'")));
      expect(source, isNot(contains("label: 'API Key'")));
    }
    for (final source in <String>[onboarding, voice]) {
      expect(source, contains("label: 'Ключ API DashScope'"));
      expect(source, contains("hint: 'Ключ доступа / токен'"));
      expect(source, isNot(contains("hint: 'Access Key / Token'")));
      expect(source, contains("label: 'ID приложения'"));
      expect(source, contains("label: 'Токен доступа'"));
      expect(source, contains("label: 'ID ресурса'"));
      expect(source, isNot(contains("label: 'DashScope API Key'")));
      expect(source, isNot(contains("label: 'Access Token'")));
    }
    for (final label in <String>[
      "label: 'Секрет приложения'",
      "label: 'Секрет клиента'",
      "label: 'Токен бота'",
    ]) {
      expect(robots, contains(label), reason: label);
    }
    expect(robots, isNot(contains("label: 'App Secret'")));
    expect(robots, isNot(contains("label: 'ClientSecret'")));
    expect(robots, isNot(contains("label: 'Bot Token'")));
    expect(mcp, contains("label: 'Команда (stdio)'"));
    expect(mcp, contains("label: 'URL (HTTP)'"));
    expect(mcp, isNot(contains("label: 'command（stdio）'")));
    expect(mcp, isNot(contains("label: 'url（http）'")));
  });

})) continue;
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

  test('dynamic service messages are translated before reaching the UI', () {
    setAppLocale('ru');
    expect(trUserMessage('没有选择任何文件'), 'Файлы не выбраны');
    expect(
      trUserMessage('金额不能小于 0'),
      'Значение не может быть меньше 0',
    );
    expect(trUserMessage('已恢复偏好设置'), 'Настройки предпочтений восстановлены');
    expect(
      trUserMessage('已恢复 3 个模型配置与偏好设置'),
      'Восстановлены настройки моделей и предпочтения: 3',
    );
    expect(
      trUserMessage('已装上「PDF export」'),
      'Навык «PDF export» установлен',
    );
    expect(
      trUserMessage('解析备份失败：invalid JSON'),
      'Не удалось разобрать резервную копию: Сообщение недоступно на русском языке',
    );
    expect(
      trUserMessage('写入技能目录失败（permission denied）'),
      'Не удалось записать в каталог навыков: Сообщение недоступно на русском языке',
    );
    expect(
      trUserMessage('Operation failed'),
      'Сообщение недоступно на русском языке',
    );
    expect(
      trUserMessage('SocketException: Connection reset'),
      'Сообщение недоступно на русском языке',
    );
    expect(
      trUserMessage('Операция завершилась успешно'),
      'Операция завершилась успешно',
    );
    expect(
      trUserMessage('Ошибка: SocketException: Connection reset'),
      'Сообщение недоступно на русском языке',
    );
    expect(
      trUserMessage('Сбой при запуске: invalid configuration'),
      'Сообщение недоступно на русском языке',
    );
  });

  test('voice and skill screens localize dynamic service errors at UI sinks', () {
    final voiceSettings = File('lib/screens/voice_settings_screen.dart')
        .readAsStringSync();
    for (final sink in <String>[
      'trUserMessage(error)',
      'trUserMessage(state.error!)',
      'trUserMessage(_voice.prepareError!)',
      'trUserMessage(result.failures.first)',
      "trUserMessage(result.message ?? tr('未知原因'))",
    ]) {
      expect(voiceSettings, contains(sink), reason: sink);
    }
    final skillsScreen = File('lib/screens/skills_screen.dart')
        .readAsStringSync();
    final settingsScreen = File('lib/screens/settings_screen.dart')
        .readAsStringSync();
    for (final sink in <String>[
      'FriendlyError.format(r.error ?? tr(\'没能打开系统授权界面\')).message',
      '_shizukuMsg = trUserMessage(r.message);',
      'trUserMessage(budget?.message ?? \'Ожидает подключения серверной части B1\')',
      'trUserMessage(snap.message ?? tr(\'暂不可用\'))',
      'trUserMessage(e.message)',
      r"trUserMessage('$e')",
      'trUserMessage(err)',
      'FriendlyError.format(r.error ?? \'Не удалось очистить\').message',
      'trUserMessage(snap.message!)',
      'FriendlyError.format(r.error ?? tr(\'保存失败\')).message',
      'FriendlyError.format(res.error ?? tr(\'分享失败\')).message',
    ]) {
      expect(settingsScreen, contains(sink), reason: sink);
    }
    for (final sink in <String>[
      'FriendlyError.format(e.toString()).message',
      'FriendlyError.format(r.error ?? tr(\'未知原因\')).message',
      'FriendlyError.format(snap.error ?? tr(\'未知原因\')).message',
      'trUserMessage(e)',
    ]) {
      expect(skillsScreen, contains(sink), reason: sink);
    }
  });

  test('feature screens localize dynamic backend errors before display', () {
    final expectedSinks = <String, List<String>>{
      'lib/screens/agent_files_screen.dart': [
        r"tr('读取失败：{error}', args: {'error': trUserMessage(error!)})",
        r"tr('出错了：{error}', args: {'error': trUserMessage(_error!)})",
      ],
      'lib/background/agent_background_entry.dart': [
        r"error: 'Ошибка фонового выполнения: ${FriendlyError.format(e.toString()).message}'",
      ],
      'lib/services/automation_runner.dart': [
        r"FriendlyError.format(out.error ?? 'Выполнение не удалось (исполнитель не указал причину)').message",
        r"FriendlyError.format(e.toString()).message",
        r"Не удалось сохранить список задач автоматизации: ${FriendlyError.format(e.toString()).message}",
      ],
      'lib/screens/automation_screen.dart': [
        r"args: {'error': FriendlyError.format(e.toString()).message}",
        r"tr('失败：{error}', args: {'error': trUserMessage(err)})",
      ],
      'lib/screens/chat_screen.dart': [
        r"FriendlyError.format(res.error ?? tr('同步失败')).message",
        r"showIosToast(context, FriendlyError.format(notice).message);",
      ],
      'lib/screens/onboarding_wizard.dart': [
        r"_voiceMsg = r.ok ? tr('语音模型已就绪') : trUserMessage(r.message ?? '语音模型初始化失败')",
        r"trUserMessage('$e')",
      ],
      'lib/screens/sandbox_screen.dart': [
        r"args: {'error': trUserMessage(st.termuxError)}",
        r"tr('失败：{error}', args: {'error': trUserMessage(r.message)})",
        r"trUserMessage(f.reason)",
        r"trUserMessage(r.message)",
      ],
      'lib/screens/jev_settings_screen.dart': [
        r"trUserMessage(reason)",
        r"trUserMessage(r.failureMessage ?? tr('本地前置检查未通过'))",
        r"trUserMessage(transport)",
        r"_modelsError = trUserMessage(e.message)",
      ],
      'lib/screens/group_chat_screen.dart': [
        r"showHToast(context, trUserMessage(m));",
      ],
      'lib/screens/robot_access_screen.dart': [
        r"r.ok ? tr('已发送') : FriendlyError.format(trUserMessage(r.message)).message",
        r"r.ok ? tr('连接成功') : FriendlyError.format(trUserMessage(r.message)).message",
      ],
      'lib/screens/wireless_adb_screen.dart': [
        r"FriendlyError.format(r.error.isEmpty ? tr('打不开系统设置页') : r.error).message",
        r"FriendlyError.format(r.error.isEmpty ? tr('没能发出配对通知') : r.error).message",
      ],
      'lib/screens/search_settings_screen.dart': [
        r"_saveMessage = r.ok ? tr('已保存') : trUserMessage(r.message)",
        r"FriendlyError.format(trUserMessage(e.toString())).message",
        r"FriendlyError.format(e.toString()).message",
      ],
      'lib/screens/mcp_screen.dart': [
        r"FriendlyError.format(r.error ?? tr('保存失败')).message",
        r"FriendlyError.format(r.error ?? tr('删除失败')).message",
      ],
    };
    for (final entry in expectedSinks.entries) {
      final source = File(entry.key).readAsStringSync();
      for (final sink in entry.value) {
        expect(source, contains(sink), reason: '${entry.key}: $sink');
      }
    }
  });

  test('visible UI sinks do not contain raw Chinese literals', () {
    // Scan every Dart source file under lib: visible strings can be rendered
    // by feature modules, dialogs, services, and shared components outside the
    // screens/widgets directories. The sink patterns below remain intentionally
    // narrow to avoid treating arbitrary Chinese data/comments as visible UI.
    final roots = <Directory>[Directory('lib')];
    final cjk = RegExp(r'[\u3400-\u9fff]');
    final literal = r"'((?:\\.|[^'\\])*)'";
    // CJK inside a Dart interpolation expression is not literal UI copy.
    // Expressions such as tr("临时团队") already resolve through the Russian
    // dictionary. Remove interpolations with a linear brace scan so nested
    // expressions cannot trigger regex backtracking.
    final sinks = <RegExp>[
      RegExp(r"\b(?:Text|SelectableText)\s*\(\s*(?:const\s*)?" + literal),
      RegExp(r"\bTextSpan\s*\([^)]*?\btext\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bTooltip\s*\([^)]*?\bmessage\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bInputDecoration\s*\([^)]*?\b(?:labelText|hintText|helperText|errorText)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      // Custom design-system fields do not pass through InputDecoration or Text.
      // Scan their string-valued labels/hints directly so future UI copy cannot
      // bypass the localization wrapper just because it uses a shared widget.
      RegExp(r"\bHTextField\s*\([^)]*?\b(?:label|hint)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bHDropdown\s*\([^)]*?\b(?:label|hint)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:_SectionLabel|SectionLabel|_groupLabel|groupLabel)\s*\(\s*(?:const\s*)?" + literal),
      RegExp(r"\b(?:CupertinoActionSheetAction|PopupMenuItem|DropdownMenuItem|MenuItemButton|MenuItem|NavigationRailDestination|FilterChip|ChoiceChip|ActionChip|InputChip)\s*\([^)]*?\b(?:label|text)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:showCupertinoModalPopup|showCupertinoDialog)\s*\([^)]*?\b(?:title|message)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:HOption|HOptionItem|HSegmentedOption|HMenuItem|HActionItem)\s*\([^)]*?\b(?:label|title|subtitle|hint)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:SnackBar|MaterialBanner|ScaffoldMessenger)\s*\([^)]*?\b(?:content|message)\s*:\s*(?:const\s*)?Text\s*\(\s*(?:const\s*)?" + literal, dotAll: true),
      // Shared settings widgets accept plain String values and render their own Text
      // internally, so the Text() sink above cannot see untranslated call-site literals.
      RegExp(r"\bSettingsSectionLabel\s*\(\s*(?:const\s*)?" + literal),
      RegExp(r"\bSettingsPill\s*\(\s*(?:const\s*)?" + literal),
      RegExp(r"\b(?:SettingsCard|SettingsRow)\s*\([^)]*?\b(?:title|subtitle)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bSettingsThemeCard\s*\([^)]*?\b(?:label|description)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      // Shared option/approval cards also own their text rendering.
      RegExp(r"\b(?:HRadioOptionCard|HCheckOptionCard|HOptionCard|BwOptionCard)\s*\([^)]*?\b(?:title|subtitle)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bBwActionCard\s*\([^)]*?\b(?:label|subtitle)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bSemantics\s*\([^)]*?\blabel\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:HButton|Button|TextButton|ElevatedButton|OutlinedButton|BottomNavigationBarItem|NavigationDestination|Tab)\s*\([^)]*?\blabel\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:AppBar|HAppBar|AlertDialog|CupertinoAlertDialog|SimpleDialog)\s*\([^)]*?\btitle\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      // Material list rows and selection controls render labels outside Text constructors.
      RegExp(r"\b(?:ListTile|ExpansionTile|CheckboxListTile|SwitchListTile|RadioListTile)\s*\([^)]*?\b(?:title|subtitle)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:PopupMenuItem|DropdownMenuItem|MenuItemButton|NavigationRailDestination)\s*\([^)]*?\b(?:child|label)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:ChoiceChip|FilterChip|InputChip|ActionChip|Chip|HChip)\s*\([^)]*?\b(?:label|tooltip|avatarLabel)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:HSectionHeader|HSectionTitle|HEmptyState|HStatusBadge)\s*\([^)]*?\b(?:title|subtitle|label|message)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:showIosToast|showHToast)\s*\([^,]+,\s*" + literal),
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
              bypassed.add(file.path + ':' + line.toString() + ': ' + literalText);
            }
          }
        }
      }
    }

    expect(
      bypassed,
      isEmpty,
      reason: 'Wrap raw Chinese UI literals in tr() or add a reviewed exception:\n'
          + bypassed.take(60).join('\n'),
    );
  });

  test('provider test results and model catalog hints use Russian translations', () {
    setAppLocale('ru');
    expect(
      tr('上下文窗口，如 1M / 128K / 131072（默认 {placeholder}）',
          args: {'placeholder': 'Авто'}),
      'Контекстное окно, например 1M / 128K / 131072 (по умолчанию Авто)',
    );
    expect(
      tr('最大输出，如 32K / 32768（默认 {placeholder}）',
          args: {'placeholder': '16384'}),
      'Максимальный вывод, например 32K / 32768 (по умолчанию 16384)',
    );
    final providerTest = File('lib/widgets/provider_test_button.dart')
        .readAsStringSync();
    for (final sink in <String>[
      "tr('先填 Base URL 和模型名')",
      "tr('✅ 连接成功，模型回：{echo}', args: {",
      "tr('❌ API Key 不对或无权限（{status}）', args: {'status': res.statusCode})",
      "tr('❌ 路径不对（404）—— 请检查 Base URL 与协议类型')",
      "tr('❌ HTTP {status}：{snippet}', args: {'status': res.statusCode, 'snippet': FriendlyError.format(snippet).message})",
      "tr('TLS 握手被中断（若开着 VPN/代理，建议切节点或给该域名直连后重试）')",
      "tr('❌ 连不上：{hint}', args: {'hint': hint})",
    ]) {
      expect(providerTest, contains(sink), reason: sink);
    }
    final modelCatalog = File('lib/widgets/model_catalog_row.dart')
        .readAsStringSync();
    expect(modelCatalog, contains("tr('上下文窗口，如 1M / 128K / 131072（默认 {placeholder}）'"));
    expect(modelCatalog, contains("tr('最大输出，如 32K / 32768（默认 {placeholder}）'"));
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    expect(settings, contains("name: 'Qwen'"));
    expect(settings, contains("name: 'Zhipu AI'"));
    expect(settings, isNot(contains('通义千问')));
    expect(settings, isNot(contains('智谱')));
  });

  test('critical agent and background user-facing copy stays Russian', () {
    final localAgent = File('lib/services/local_agent.dart')
        .readAsStringSync()
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    final background = File('lib/background/agent_background_entry.dart')
        .readAsStringSync()
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    final forbidden = <String>[
      '请默认使用简体中文回复用户',
      '我先看看工作区里有什么',
      '工具调用预算已用',
      '模型 \$from 失败，已自动切换到',
      '后台保护未能启动',
      '这个任务上次在',
      '没有可用的模型配置（请先设置 API Key 与模型）',
    ];
    for (final phrase in forbidden) {
      expect(localAgent.contains(phrase), isFalse, reason: phrase);
      expect(background.contains(phrase), isFalse, reason: phrase);
    }
    expect(localAgent, contains('По умолчанию отвечай пользователю на русском языке'));
    expect(localAgent, contains('Сначала посмотрю, что находится в рабочей области'));
    expect(localAgent, contains('Использовано вызовов инструментов'));
    expect(background, contains('【Продолжение задачи】'));
    expect(background, contains('Нет доступной конфигурации модели'));
  });


  test('settings and decision model labels are Russian', () {
    final settings = File('lib/models/settings.dart').readAsStringSync();
    final jev = File('lib/models/jev.dart').readAsStringSync();
    final userFacingLabels = <String>[
      'Ручное подтверждение', 'Автоматически в рабочей области', 'Полный доступ',
      'Китайский', 'Английский', 'Светлая', 'Тёмная', 'Чёрно-белая',
      'Мягкая дымка', 'Северное сияние', 'Краткий', 'Стандартный',
      'Подробный', 'Отправить в очередь', 'Прервать и отправить',
      'Низкий', 'Высокий', 'Максимальный', 'Спрашивать каждый раз',
      'Всегда без подтверждения',
    ];
    for (final label in userFacingLabels) {
      expect(settings.contains(label), isTrue, reason: label);
    }
    expect(jev, contains("'Облако'"));
    expect(jev, contains("'Локальная 0,8B'"));
    expect(jev, contains("'Локальная 2B'"));
    expect(jev, contains('Обоснование из рассуждения модели решений'));
    expect(settings.contains("manual('手动审批'"), isFalse);
    expect(jev.contains("JevSource.cloud => '云端'"), isFalse);
  });

  test('user-visible local-agent summaries use Russian copy', () {
    final source = File('lib/services/local_agent.dart').readAsStringSync();
    for (final phrase in <String>[
      '任务被用户取消',
      '已用 \$tokensSpent / \$tokenLimit token',
      '连续 \$noProgressStreak 轮没有进展',
      '审批超时未决定，按拒绝处理',
      'Android 后台运行时限已到，任务已暂停。',
    ]) {
      expect(source.contains(phrase), isFalse, reason: phrase);
    }
    expect(source, contains('Задача отменена пользователем'));
    expect(source, contains('Использовано токенов: \$tokensSpent'));
    expect(source, contains('Истёк срок подтверждения; действие отклонено'));
  });


  test('attachment and automation service messages are Russian', () {
    final attachment = File('lib/services/attachment_text.dart').readAsStringSync();
    final automation = File('lib/services/automation_runner.dart').readAsStringSync();
    for (final phrase in <String>[
      '没有发送：本轮附件总量已达上限',
      '是空文件，没有发送',
      '无法直接读取内容',
      '没有可提取的文字',
      '写入任务清单失败',
      '任务不存在（可能已被删除）',
      '同一任务正在执行，本次跳过',
      '执行时异常：',
    ]) {
      expect(attachment.contains(phrase), isFalse, reason: phrase);
      expect(automation.contains(phrase), isFalse, reason: phrase);
    }
    expect(attachment, contains('достигнут лимит вложений'));
    expect(attachment, contains('Не удалось прочитать вложение'));
    expect(automation, contains('Задача отключена и не будет выполнена'));
    expect(automation, contains('Исключение во время выполнения'));
  });

  test('settings, goal, sub-agent and bot service copy stays Russian', () {
    final settings = File('lib/services/device_settings_capability.dart').readAsStringSync();
    final goals = File('lib/services/goal_service.dart').readAsStringSync();
    final subAgents = File('lib/services/sub_agent_controller.dart').readAsStringSync();
    final bots = File('lib/services/bot_service.dart').readAsStringSync();
    for (final phrase in <String>[
      '当前运行环境没有挂载实时设置控制器',
      '已将外观切换为',
      '轮次预算用尽，等你决定',
      '面向用户的解释、步骤、判据、证据和阻塞原因必须用俄语',
      '子代理服务未就绪',
      '请启用子代理并切换回原模型后恢复',
      '早上好，Heracles 在线待命中',
      '请先在 Heracles 设置中配置可用的模型与 API Key',
      '该操作需要你确认后才能继续',
    ]) {
      expect(settings.contains(phrase), isFalse, reason: phrase);
      expect(goals.contains(phrase), isFalse, reason: phrase);
      expect(subAgents.contains(phrase), isFalse, reason: phrase);
      expect(bots.contains(phrase), isFalse, reason: phrase);
    }
    expect(settings, contains('В текущем окружении не подключён контроллер настроек'));
    expect(goals, contains('Все объяснения для пользователя'));
    expect(subAgents, contains('Сервис дочерних агентов не готов'));
    expect(bots, contains('Доброе утро! Heracles на связи.'));
  });

  test('long session paging notices are localized in Russian', () {
    setAppLocale('ru');
    expect(
      tr(
        '（会话记录超过通道 1MB 上限：仅为省内存加载了最近 {count} 条；更早的消息仍在磁盘上，可继续加载。）',
        args: {'count': 200},
      ),
      'Показаны последние 200 записей истории, чтобы снизить расход памяти. Более ранние сообщения сохранены на диске и доступны для загрузки.',
    );
    expect(
      tr('（通道不支持尾部读取且记录超过 1MB：当前显示的是前 1MB 的末尾，**最新消息可能未显示**；请升级 App。）'),
      contains('последние сообщения могли не отобразиться'),
    );
    expect(
      tr('通道不支持尾部读取（旧宿主），且会话超过通道 1MB 上限：当前只拿到前 1MB，**最新消息可能未显示**。请升级 App 后重新打开会话。'),
      contains('последние сообщения могли не отобразиться'),
    );
    expect(
      tr(
        '通道不支持尾部读取（旧宿主）：仅为省内存加载了最近 {count} 条；更早的消息仍在磁盘上。',
        args: {'count': 200},
      ),
      contains('Загружены последние 200 записей'),
    );
    expect(
      tr(
        '（通道不支持尾部读取（旧宿主）：仅为省内存加载了最近 {count} 条；更早的消息仍在磁盘上。）',
        args: {'count': 200},
      ),
      contains('последние 200 записей'),
    );
  });

  test('skill installer outcomes and voice download notes stay Russian', () {
    setAppLocale('ru');
    expect(
      trUserMessage('拿不到技能目录（宿主未返回全局技能路径）'),
      'Не удалось получить каталог навыков: хост не вернул глобальный путь.',
    );
    expect(trUserMessage('一个文件都没读出来'), 'Не удалось прочитать ни одного файла.');
    expect(trUserMessage('没有可安装的技能文件'), 'Нет файлов навыка для установки.');
    expect(trUserMessage('认不出这是技能包'), 'Не удалось распознать пакет навыка.');

    final voice = File('lib/services/voice_service.dart').readAsStringSync()
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    expect(voice, contains(r"note: '${tr('正在下载')} ${f.name}',"));
    expect(voice, isNot(contains(r"note: '正在下载 ${f.name}',")));
  });

  test('terminal and file-preview user-facing messages are Russian', () {
    setAppLocale('ru');
    final terminal = File('lib/widgets/terminal_sheet.dart').readAsStringSync();
    final htmlPreview = File('lib/widgets/html_preview_view.dart').readAsStringSync();
    final filePreview = File('lib/widgets/file_preview_body.dart').readAsStringSync();

    for (final phrase in <String>[
      '内置终端命令：',
      '清屏',
      '恢复默认配色',
      '已切换配色：',
      '无效色号：',
      "name: '默认'",
      "name: '琥珀'",
      "name: '极简白'",
    ]) {
      expect(terminal.contains(phrase), isFalse, reason: phrase);
    }
    expect(terminal, contains('Встроенные команды терминала:'));
    expect(terminal, contains('Палитра изменена:'));
    expect(htmlPreview, contains("stripped.isEmpty ? tr('（空 HTML 页面）')"));
    expect(
      tr('已显示前 {shown} 页（共 {total} 页）', args: {'shown': 2, 'total': 8}),
      'Показаны первые 2 стр. из 8',
    );
    expect(tr('已保存：{name}', args: {'name': 'report.pdf'}), 'Сохранено: report.pdf');
    expect(trUserMessage('文件路径为空'), 'Путь к файлу не указан');
    expect(
      trUserMessage('复杂版式文件暂不支持原排版导出 PDF，可直接分享原文件'),
      'Экспорт PDF с сохранением сложной вёрстки пока не поддерживается. Можно поделиться исходным файлом.',
    );
    expect(trUserMessage('当前文件类型不支持按文本导出 PDF，可直接分享原文件'),
        'Этот тип файла нельзя экспортировать в PDF как текст. Можно поделиться исходным файлом.');
    expect(trUserMessage('分享失败'), 'Не удалось поделиться файлом');
    expect(trUserMessage('当前文件不支持导出 PDF'), 'Экспорт PDF для этого файла не поддерживается');
    expect(trUserMessage('生成 PDF 失败'), 'Не удалось создать PDF');
    expect(trUserMessage('保存 PDF 失败'), 'Не удалось сохранить PDF');
    expect(filePreview, contains("tr('已显示前 {shown} 页（共 {total} 页）'"));
    expect(filePreview, contains("tr('已保存：{name}'"));
  });


  test('device extension and browser capability responses are Russian', () {
    final extensions =
        File('lib/services/device_extra_capabilities.dart').readAsStringSync();
    final browser =
        File('lib/services/device_browser_capability.dart').readAsStringSync();
    for (final phrase in <String>[
      '读取剪贴板失败',
      '写入剪贴板失败',
      '当前没有已安装的技能',
      '当前没有已连接的 MCP 服务器',
      '内置浏览器尚未打开',
      '当前没有捕获到 JS 控制台错误日志',
    ]) {
      expect(extensions.contains(phrase) || browser.contains(phrase), isFalse,
          reason: phrase);
    }
    for (final phrase in <String>[
      'Не удалось прочитать буфер обмена',
      'Буфер обмена обновлён',
      'Установленные навыки отсутствуют',
      'Нет подключённых MCP-серверов',
    ]) {
      expect(extensions, contains(phrase), reason: phrase);
    }
    expect(browser, contains('Встроенный браузер не открыт'));
    expect(browser, contains('Ошибок консоли JavaScript пока нет'));
  });


  test('meeting participant failures use friendly Russian formatting', () {
    final source = File('lib/meeting/workspace.dart').readAsStringSync();
    expect(source, contains('FriendlyError.format(s["failed"][m.id].toString()).message'));
    expect(source, isNot(contains(': s["failed"][m.id] ??')));
  });

  test('meeting organization validation errors use friendly Russian formatting', () {
    final source = File('lib/meeting/organization.dart').readAsStringSync();
    expect(source, contains('FriendlyError.format(error.message.toString()).message'));
    expect(source, isNot(contains('tr(error.message)')));
  });

  test('decision and workspace file errors are formatted before display', () {
    final decision = File('lib/widgets/decision_panel.dart').readAsStringSync();
    expect(decision, contains('FriendlyError.format(jev.lastError!).message'));
    final workspace = File('lib/widgets/workspace_files_sheet.dart').readAsStringSync();
    expect(workspace, contains('FriendlyError.format(err).message'));
  });

  test('chat-plus, GitHub clone and cron errors use the shared Russian formatter', () {
    final githubConnect = File('lib/widgets/github_connect_sheet.dart').readAsStringSync();
    expect(githubConnect, contains('FriendlyError.format(r.reason).message'));
    expect(githubConnect, contains('FriendlyError.format((result as GitHubAuthFailure).reason).message'));
    expect(githubConnect, isNot(contains('_error = (result as GitHubAuthFailure).reason;')));
    expect(githubConnect, isNot(contains('_error = r.reason;')));
    final plus = File('lib/widgets/chat_plus_sheet.dart').readAsStringSync();
    expect(plus, contains('FriendlyError.format(e.toString()).message'));
    expect(plus, contains('FriendlyError.format(snap.error!).message'));
    expect(plus, isNot(contains(r"_filesError = '$e';")));
    expect(plus, isNot(contains(r"_skillsError = '$e';")));
    expect(plus, isNot(contains(r"_mcpsError = '$e';")));
    final git = File('lib/widgets/github_repo_sheet.dart').readAsStringSync();
    expect(git, contains('FriendlyError.format(r.reason).message'));
    final automation = File('lib/widgets/automation_task_sheet.dart').readAsStringSync();
    expect(automation, contains('FriendlyError.format(e.message.toString()).message'));
  });

  test('remaining dynamic preview and automation failures are localized', () {
    final preview = File('lib/widgets/file_preview_body.dart').readAsStringSync();
    expect(preview, contains('FriendlyError.format(data.error!).message'));
    final wiring = File('lib/services/automation_wiring.dart').readAsStringSync();
    expect(wiring, contains('FriendlyError.format(reason).message'));
    final search = File('lib/screens/search_settings_screen.dart').readAsStringSync();
    expect(search, contains('FriendlyError.format(e.toString()).message'));
    expect(search, isNot(contains(r"FriendlyError.format(trUserMessage('$e')).message")));
  });

  test('critical service outputs contain no executable Chinese strings', () {
    final paths = <String>[
      'lib/services/agent_background_client.dart',
      'lib/services/attachment_text.dart',
      'lib/services/automation_schedule_math.dart',
      'lib/services/automation_wiring.dart',
      'lib/services/background_protection.dart',
      'lib/services/config_backup_service.dart',
      'lib/services/custom_mode_store.dart',
      'lib/services/device_extra_capabilities.dart',
      'lib/services/foreground_ticker.dart',
      'lib/services/group_chat_store.dart',
      'lib/services/history_rows_loader.dart',
      'lib/services/image_input.dart',
      'lib/services/jev_service.dart',
      'lib/services/run_request_compose.dart',
      'lib/services/search_config_service.dart',
      'lib/services/skill_installer.dart',
      'lib/services/streaming_buffer_store.dart',
      'lib/services/usage_math.dart',
      'lib/services/voice_cloud_asr.dart',
      'lib/services/voice_input.dart',
      'lib/services/voice_tts.dart',
    ];
    for (final path in paths) {
      final source = File(path)
          .readAsStringSync()
          .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
      final executable = source
          .split('\n')
          .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
          .join('\n');
      expect(
        RegExp(r'[\u3400-\u9fff]').hasMatch(executable),
        isFalse,
        reason: '$path contains untranslated executable Chinese text',
      );
    }
  });

  test('critical widget error and status outputs stay Russian', () {
    final codeEditor = File('lib/widgets/code_editor_view.dart').readAsStringSync();
    expect(codeEditor, contains('FriendlyError.format(raw['));
    expect(codeEditor, contains('Канал записи недоступен'));
    expect(codeEditor, isNot(contains("?? '保存失败'")));

    final preview = File('lib/widgets/file_preview_body.dart').readAsStringSync();
    expect(preview, contains('FriendlyError.format(e.toString()).message'));
    expect(preview, contains('Экспорт этого файла в PDF не поддерживается'));

    final toolCard = File('lib/widgets/v04_tool_card.dart').readAsStringSync();
    expect(toolCard, contains("_row(h, 'Результат'"));
    expect(toolCard, contains('FriendlyError.format(first.isEmpty ? r : first).message'));

    final subAgent = File('lib/widgets/subagent_card.dart').readAsStringSync();
    expect(subAgent, contains('Сводка недоступна на русском языке'));
    expect(subAgent, contains('_safeSubAgentSummary(item.summary)'));
  });

  test('open-source license metadata labels are Russian', () {
    final data = File('lib/data/open_source_licenses.dart').readAsStringSync();
    final metadata = data
        .split('\n')
        .where((line) => line.trimLeft().startsWith('origin:') || line.trimLeft().startsWith('note:'))
        .join('\n');
    expect(RegExp(r'[\u3400-\u9fff]').hasMatch(metadata), isFalse);
    expect(metadata, contains('Клиентская часть'));
    expect(metadata, contains('Транзитивная зависимость'));
    final generator = File('tool/generate_oss_licenses.py').readAsStringSync();
    expect(generator, contains("tags.append('Клиентская часть')"));
    expect(generator, contains("origin[dep] = 'Транзитивная зависимость'"));
  });

  test('approval and workbench visible labels are Russian', () {
    final approval = File('lib/widgets/bw_approval.dart').readAsStringSync();
    expect(approval, contains('Удалять и перемещать любые файлы'));
    expect(approval, contains('Запрос закрыт и считается отклонённым'));
    expect(approval, isNot(contains('tr(line)')));
    expect(approval, isNot(contains('tr(descriptions[mode]!)')));
    expect(approval, isNot(contains('tr(kApprovalDismissedToast)')));
    expect(approval, isNot(contains('· 直接删除、移动任意文件')));
    final pane = File('lib/widgets/workbench_pane.dart').readAsStringSync();
    expect(pane, contains("'Файлы'"));
    expect(pane, contains("'Браузер'"));
    expect(pane, contains("'Терминал'"));
    expect(pane, contains("'Команда'"));
    final step = File('lib/widgets/stream_step.dart').readAsStringSync();
    expect(step, contains("step.title == 'Вывод текущего раунда'"));
    expect(step, contains("step.title == '本轮输出'"));
  });

  test('first-run tutorial is Russian and native route labels stay compatible', () {
    final tutorial = File('lib/screens/tutorial_screen.dart').readAsStringSync();
    expect(tutorial, contains('Поручите задачу ассистенту'));
    expect(tutorial, contains('Ассистент может управлять телефоном'));
    expect(tutorial, isNot(contains('把任务交给它')));
    expect(tutorial, isNot(contains('也能直接操作手机')));
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    expect(settings, contains("(_diag['route'] as String?) == 'Нет'"));
    expect(settings, contains("(_diag['route'] as String?) == '无'"));
  });

  test('default workspace label is Russian and legacy display names migrate', () {
    final registry = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/WorkspaceRegistry.kt',
    ).readAsStringSync();
    expect(registry, contains('APP_WORKSPACE_NAME = "Рабочая область по умолчанию"'));
    expect(registry, contains('storedName == LEGACY_APP_WORKSPACE_NAME'));
    expect(registry, contains('LEGACY_APP_WORKSPACE_NAME = "默认工作区"'));
    final model = File('lib/models/workspace.dart').readAsStringSync();
    expect(model, contains("name == 'Рабочая область по умолчанию'"));
    expect(model, contains("name == '默认工作区'"));
    final bot = File('lib/services/bot_service.dart').readAsStringSync();
    expect(bot, contains("name == 'Рабочая область по умолчанию'"));
    expect(bot, contains("name == '默认工作区'"));
  });

  test('native workspace, shell and skill bridge messages are Russian', () {
    final paths = <String>[
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceFs.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShell.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DevicePermissionChecker.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShellManager.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/SkillsBridge.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/MemoryStore.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/MeetingService.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentBuildService.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentSummaryHistory.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/McpConfigBridge.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/ShizukuManager.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceHealth.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/WirelessPairingService.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/IslandOverlay.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/FileSharePdfBridge.kt',
    ];
    for (final path in paths) {
      final source = File(path)
          .readAsStringSync()
          .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
      final executable = source
          .split('\n')
          .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
          .join('\n');
      expect(
        RegExp(r'[\u3400-\u9fff]').hasMatch(executable),
        isFalse,
        reason: '$path still contains Chinese executable text',
      );
    }
    final deviceChannel = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceChannel.kt',
    ).readAsStringSync();
    expect(deviceChannel, contains('Heracles ждёт подтверждения действия.'));
    expect(deviceChannel, contains(r'Внутренняя ошибка канала устройства (${e.javaClass.simpleName})'));
    final deviceChannelUiFailures = deviceChannel
        .split('\n')
        .where((line) => line.contains('failure(') || line.contains('reply('))
        .join('\n');
    expect(deviceChannelUiFailures, isNot(contains(r'${e.message}')));
    final deviceShellErrorSource = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShell.kt',
    ).readAsStringSync();
    expect(deviceShellErrorSource, contains(r'${e.javaClass.simpleName}'));
    expect(deviceShellErrorSource, isNot(contains(r'${e.message}')));
    expect(deviceChannel, isNot(contains('模型在等你确认一个操作')));
    final folderPicker = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/FolderPickerBridge.kt',
    ).readAsStringSync();
    expect(folderPicker, contains('Heracles может читать и записывать только в настоящую папку рабочей области.'));
    expect(folderPicker, isNot(contains('请选择「内部存储」里的一个子文件夹')));
    final camera = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/CameraBridge.kt',
    ).readAsStringSync();
    expect(camera, contains('Не удалось открыть камеру. Проверьте разрешение'));
    expect(camera, isNot(contains('无法打开相机')));
    final agentChat = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentChatService.kt',
    ).readAsStringSync();
    final agentChatCode = agentChat
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    for (final oldMessage in <String>[
      '任务执行中',
      '正在处理…',
      '全部暂停',
      '任务完成',
      '任务失败：',
      '网络中断，等待重试…',
      '有操作需要你确认',
      '任务需要屏幕操作，等你解锁后继续',
    ]) {
      expect(agentChatCode, isNot(contains(oldMessage)), reason: oldMessage);
    }
    expect(agentChatCode, contains('Выполнение задачи'));
    expect(agentChatCode, contains(r'"step" -> "Выполняется очередной шаг задачи"'));
    expect(agentChatCode, contains(r'"failed" -> "Задача завершилась с ошибкой"'));
    expect(agentChatCode, contains(r'"network_wait" -> "Соединение потеряно; ожидание повтора…"'));
    expect(agentChatCode, isNot(contains(r'"failed" -> "Ошибка задачи: $msg"')));
    expect(agentChatCode, isNot(contains(r'"network_wait" -> if (msg.isNotEmpty()) msg')));
    expect(agentChatCode, contains('Задача завершена'));
    final deviceShell = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShell.kt',
    ).readAsStringSync();
    expect(deviceShell, contains('Команда отменена до запуска'));
    expect(deviceShell, isNot(contains('命令在启动前已取消')));
  });

  test('device capabilities has no executable Chinese UI/tool-result strings', () {
    final source = File('lib/services/device_capabilities.dart')
        .readAsStringSync()
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
    final executable = source
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    expect(
      RegExp(r'[\u3400-\u9fff]').hasMatch(executable),
      isFalse,
      reason: 'Executable device capability strings must be Russian; '
          'Chinese is allowed only in comments/documentation.',
    );
  });

  test('device capability responses use Russian wording', () {
    final source =
        File('lib/services/device_capabilities.dart').readAsStringSync();
    for (final phrase in <String>[
      '无障碍观察没有返回界面 XML。',
      '动作已执行。',
      '请把这条报给开发者',
      '读取二进制失败（通道未返回 bytes）',
      '当前环境不支持二进制读取（通道缺失）',
      '命令为空。',
      'Run 已取消，设备命令未启动。',
      '沙箱拒绝了这次执行',
      '搜索服务返回空结果（没有可用条目）。',
      'URL 里没有主机名',
      '文件不存在：',
      '命令**根本没有执行**',
      '宿主没有返回全局技能目录',
      '⚠️ 输出已截断',
      '手机接管通道失败（无错误详情）。',
      '设备通道返回了失败，但没有给出原因',
      r"'文件太大（${_formatSize(size)}，上限 '",
      '已发送通知',
      '发送通知失败（原因未知）',
      '当前环境不支持本地通知（通道缺失）',
      '已记入',
    ]) {
      expect(source, isNot(contains(phrase)), reason: phrase);
    }
    for (final phrase in <String>[
      'Средство наблюдения доступности не вернуло XML интерфейса.',
      'Действие выполнено.',
      'Ответ канала exec.run имеет неверный формат: отсутствует код завершения. Сообщите об этом разработчику.',
      'Не удалось прочитать двоичные данные',
      'Текущая среда не поддерживает чтение двоичных данных',
      'Команда не должна быть пустой.',
      'Запуск отменён: команда на устройстве не выполнялась.',
      'Песочница отклонила выполнение',
      'Поисковая служба вернула пустой результат.',
      'В URL отсутствует имя хоста',
      'Файл не найден:',
      'Удалено:',
      'Команда **вообще не запускалась**.',
      'Хост не вернул общий каталог навыков',
      '⚠️ Вывод обрезан:',
      'Не удалось управлять телефоном: канал не вернул подробности ошибки.',
      'Канал устройства сообщил об ошибке',
      'Файл слишком большой (',
      'Уведомление отправлено',
      'Не удалось отправить уведомление: причина неизвестна.',
      'Текущая среда не поддерживает локальные уведомления: канал недоступен.',
      'Сохранено в памяти',
    ]) {
      expect(source, contains(phrase), reason: phrase);
    }
  });


  test('chat screen sanitizes exception messages before Russian interpolation', () {
    final source = File('lib/screens/chat_screen.dart').readAsStringSync();
    expect(source, isNot(contains("args: {'error': e}")));
    expect(
      source.split("args: {'error': FriendlyError.format(e.toString()).message}").length - 1,
      6,
      reason: 'All six error interpolations across five catch blocks must translate dynamic exception text.',
    );
    expect(source, contains('String? _localizedToolResult(String? result, bool? ok)'));
    expect(source, contains("decoded['ok'] == false"));
    expect(source, contains("result: _localizedToolResult(e.result ?? 'Ошибка выполнения инструмента', e.ok)"));
  });

  test('tutorial page titles and body copy are direct Russian copy', () {
    expect(kTutorialPages, isNotEmpty);
    final source = File('lib/screens/tutorial_screen.dart').readAsStringSync();
    expect(source, contains('page.title,'));
    expect(source, contains('page.body,'));
    expect(source, isNot(contains('tr(page.title)')));
    expect(source, isNot(contains('tr(page.body)')));
    for (final page in kTutorialPages) {
      expect(
        RegExp(r'[\u0400-\u04ff]').hasMatch(page.title),
        isTrue,
        reason: 'Tutorial title must contain Russian text: ${page.title}',
      );
      expect(
        RegExp(r'[\u0400-\u04ff]').hasMatch(page.body),
        isTrue,
        reason: 'Tutorial body must contain Russian text: ${page.body}',
      );
      expect(RegExp(r'[\u3400-\u9fff]').hasMatch(page.title), isFalse);
      expect(RegExp(r'[\u3400-\u9fff]').hasMatch(page.body), isFalse);
    }
  });


  test('JEV server diagnostic messages are sanitized before Russian UI display', () {
    setAppLocale('ru');
    final source = File('lib/screens/jev_settings_screen.dart').readAsStringSync();
    expect(source, contains("trUserMessage(d.serverMessage ?? '—')"));
    expect(source, isNot(contains(r"message：${d.serverMessage")));
    expect(
      trUserMessage('未知的服务器错误内容'),
      'Операция не выполнена',
    );
    expect(RegExp(r'[\u3400-\u9fff]').hasMatch(
      trUserMessage('未知的服务器错误内容'),
    ), isFalse);
  });


  test('screens sanitize raw exceptions before displaying dynamic errors', () {
    final expected = <String, List<String>>{
      'lib/screens/mcp_screen.dart': [
        'FriendlyError.format(trUserMessage(e.toString())).message',
      ],
      'lib/screens/onboarding_wizard.dart': [
        r"FriendlyError.format(trUserMessage('$e')).message",
      ],
      'lib/screens/robot_access_screen.dart': [
        r"FriendlyError.format(trUserMessage('$e')).message",
      ],
      'lib/screens/search_settings_screen.dart': [
        'FriendlyError.format(e.toString()).message',
      ],
      'lib/screens/settings_screen.dart': [
        r"FriendlyError.format(trUserMessage('$e')).message",
      ],
      'lib/screens/jev_settings_screen.dart': [
        r"failureMessage: FriendlyError.format(e.toString()).message",
      ],
    };
    for (final entry in expected.entries) {
      final source = File(entry.key).readAsStringSync();
      for (final expression in entry.value) {
        expect(source, contains(expression),
            reason: '${entry.key} must sanitize dynamic exception output');
      }
    }
    final mcp = File('lib/screens/mcp_screen.dart').readAsStringSync();
    final onboarding = File('lib/screens/onboarding_wizard.dart').readAsStringSync();
    final robot = File('lib/screens/robot_access_screen.dart').readAsStringSync();
    final search = File('lib/screens/search_settings_screen.dart').readAsStringSync();
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    final jev = File('lib/screens/jev_settings_screen.dart').readAsStringSync();
    final voice = File('lib/screens/voice_settings_screen.dart').readAsStringSync();
    expect(mcp, isNot(contains('_error = e.toString();')));
    expect(onboarding, isNot(contains(r"_sandboxError = '$e';")));
    expect(robot, isNot(contains(r"_qrStatus = '$e';")));
    expect(search, isNot(contains('_readError = e.toString();')));
    expect(settings, isNot(contains(r"_memoryFileError = '$e';")));
    expect(settings, isNot(contains(r"MemoryScopeSnapshot.error('$e')")));
    expect(jev, isNot(contains(r"failureMessage: '$e'")));
    expect(onboarding, contains('FriendlyError.format(trUserMessage(st.termuxError)).message'));
    expect(robot, contains('FriendlyError.format(trUserMessage(r.message)).message'));
    expect(voice, contains('FriendlyError.format(trUserMessage(state.error!)).message'));
    expect(voice, contains('FriendlyError.format(trUserMessage(_voice.prepareError!)).message'));
    expect(onboarding, contains(r"FriendlyError.format(trUserMessage('$e')).message"));
    expect(onboarding, contains("FriendlyError.format(trUserMessage(st.termuxError)).message"));
    expect(search, contains("FriendlyError.format(e.toString()).message"));
    expect(settings, contains("FriendlyError.format(trUserMessage(e.message)).message"));
    expect(settings, contains(r"FriendlyError.format(trUserMessage('$e')).message"));
    final capabilities = File('lib/services/device_capabilities.dart').readAsStringSync();
    final automationWiring = File('lib/services/automation_wiring.dart').readAsStringSync();
    expect(capabilities, contains("import '../i18n/l10n.dart';"));
    expect(capabilities, contains(r"${trUserMessage(_humanize(e))}"));
    expect(capabilities, contains(r"${trUserMessage(e.toString())}"));
    expect(capabilities, isNot(contains('Глобальная памятьпамять')));
    expect(automationWiring, contains('FriendlyError.format(reason).message'));
  });

  test('native meeting service errors never expose raw exception text', () {
    final source = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/MeetingService.kt',
    ).readAsStringSync();
    expect(
      source,
      contains('result.error("meeting_service", meetingServiceFailureMessage(), null)'),
    );
    expect(source, contains('Не удалось выполнить команду службы встречи'));
    expect(
      source,
      isNot(contains('result.error("meeting_service", e.message, null)')),
    );
  });


  test('native browser script errors do not expose exception details', () {
    final native = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/InAppBrowserFactory.kt',
    ).readAsStringSync();
    final browser = File('lib/widgets/in_app_browser_sheet.dart').readAsStringSync();
    expect(native, contains('result.success("__HERACLES_NATIVE_SCRIPT_ERROR__")'));
    expect(native, isNot(contains(r'result.success("ERR:${e.message}")')));
    expect(browser, contains("static const String _nativeScriptError = '__HERACLES_NATIVE_SCRIPT_ERROR__'"));
    expect(browser, contains('Не удалось выполнить действие в браузере'));
    expect(browser, contains('if (_isNativeScriptError(res)) return _scriptFailure();'));
    expect(browser, contains('if (_isNativeScriptError(result)) return _scriptFailure();'));
    expect(browser, contains('if (_isNativeScriptError(html)) return _scriptFailure();'));
  });


  test('native and platform error sinks do not expose raw exception messages', () {
    final mainActivity = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/MainActivity.kt',
    ).readAsStringSync();
    final camera = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/CameraBridge.kt',
    ).readAsStringSync();
    final picker = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/FilePickerBridge.kt',
    ).readAsStringSync();
    expect(mainActivity, contains('Не удалось открыть меню отправки'));
    expect(mainActivity, contains('Не удалось запустить системный установщик'));
    expect(mainActivity, contains('Не удалось открыть настройки разрешений'));
    expect(mainActivity, isNot(contains('e.message ?: "Не удалось поделиться"')));
    expect(mainActivity, isNot(contains(r'Не удалось запустить установщик: ${e.message}')));
    expect(camera, contains('error?.invoke("Не удалось обработать результат камеры")'));
    expect(picker, contains('error?.invoke("Не удалось обработать выбранные файлы")'));

    final update = File('lib/services/app_update_service.dart').readAsStringSync();
    final backup = File('lib/services/config_backup_service.dart').readAsStringSync();
    final capabilities = File('lib/services/device_capabilities.dart').readAsStringSync();
    final voice = File('lib/services/voice_service.dart').readAsStringSync();
    expect(update, contains('FriendlyError.format(nativeError).message'));
    expect(update, contains('FriendlyError.format(e.toString()).message'));
    expect(backup, contains('FriendlyError.format(e.toString()).message'));
    expect(capabilities, contains('FriendlyError.format(e.message ?? e.code).message'));
    expect(capabilities, isNot(contains(r'${e.message ?? e.code}')));
    expect(voice, contains('FriendlyError.format(e.message ?? e.type.name).message'));
    expect(voice, contains('FriendlyError.format(e.toString()).message'));
  });


  test('native voice and wireless ADB errors use safe Russian messages', () {
    final voice = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/VoiceRecorder.kt',
    ).readAsStringSync();
    final adb = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/WirelessAdbBridge.kt',
    ).readAsStringSync();
    expect(voice, contains('Не удалось открыть микрофон. Проверьте разрешение на запись звука.'));
    expect(voice, isNot(contains(r'Не удалось открыть микрофон (${e.javaClass.simpleName}:')));
    expect(adb, contains('Не удалось выполнить команду беспроводного ADB'));
    expect(adb, contains('Не удалось открыть системные настройки'));
    expect(adb, contains('ExecOut(-1, "Не удалось запустить adb", false)'));
    expect(adb, isNot(contains(r'Ошибка вызова беспроводного ADB: ${e.javaClass.simpleName}')));
  });


  test('native device health, Termux, and sandbox errors avoid raw exception text', () {
    final health = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceHealth.kt',
    ).readAsStringSync();
    final termux = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/EmbeddedTermuxRuntime.kt',
    ).readAsStringSync();
    final sandbox = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/SandboxBridge.kt',
    ).readAsStringSync();
    expect(health, contains('failure("Не удалось прочитать данные о состоянии устройства")'));
    expect(health, isNot(contains(r'e.javaClass.simpleName}: ${e.message}')));
    expect(termux, contains('Не удалось запустить Termux. Проверьте, установлен ли Termux и доступна ли среда.'));
    expect(termux, isNot(contains(r'Не удалось запустить Termux: ${e.message}')));
    expect(sandbox, contains('private fun safeSandboxError(cause: Throwable, fallback: String)'));
    expect(sandbox, contains('val code = (cause as? SandboxException)?.code'));
    expect(sandbox, isNot(contains('?.code?.takeIf { it.isNotBlank() }')));
    expect(sandbox, contains('failure(safeSandboxError(e, "Не удалось выполнить операцию песочницы"))'));
    expect(sandbox, isNot(contains('e.message ?: e.javaClass.simpleName')));
    expect(sandbox, isNot(contains(r'${e.javaClass.simpleName}: ${e.message}')));
  });


  test('native filesystem, shell, Shizuku, and renderer errors are sanitized', () {
    final fs = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceFs.kt',
    ).readAsStringSync();
    final shell = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShellManager.kt',
    ).readAsStringSync();
    final shizuku = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/ShizukuManager.kt',
    ).readAsStringSync();
    final renderer = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/HtmlToImageRenderer.kt',
    ).readAsStringSync();
    final sandbox = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/SandboxBridge.kt',
    ).readAsStringSync();
    expect(fs, contains('fail("Недопустимый параметр")'));
    expect(fs, isNot(contains('Ошибка файловой операции:')));
    expect(fs, isNot(contains('Синхронизация не удалась:')));
    expect(shell, contains('onResult(false, "Не удалось запросить разрешение Stellar")'));
    expect(shell, isNot(contains('Не удалось запросить разрешение Stellar:')));
    expect(shizuku, contains('onResult(false, "Не удалось запросить разрешение Shizuku")'));
    expect(shizuku, isNot(contains('Не удалось запросить разрешение Shizuku:')));
    expect(renderer, contains('Не удалось отрисовать или сохранить изображение'));
    expect(renderer, isNot(contains('Не удалось отрисовать или сохранить изображение:')));
    expect(sandbox, isNot(contains('failure(e.message ?: e.javaClass.simpleName)')));
    expect(sandbox, contains('safeSandboxError(e, "Не удалось выполнить операцию песочницы")'));
  });


  test('agent bridge platform and memory errors are formatted before return', () {
    final bridge = File('lib/services/agent_bridge.dart').readAsStringSync();
    expect(bridge, contains('FriendlyError.format(e.message ?? e.code).message'));
    expect(bridge, isNot(contains('throw AgentBridgeException(e.message ?? e.code)')));
    expect(bridge, isNot(contains('error: e.message);')));
    expect(bridge, isNot(contains('MemoryWriteResult.failure(e.message)')));
    expect(bridge, contains('FriendlyError.format(e.toString()).message'));
  });

  test('Android notification UI strings are Russian and contain no missing-translation fallback', () {
    final nativeRoot = Directory('android/app/src/main/kotlin');
    expect(nativeRoot.existsSync(), isTrue,
        reason: 'Android native source directory must be present for this audit');
    final files = nativeRoot
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.kt'));
    final cjk = RegExp(r'[\u3400-\u9fff]');
    final uiCalls = RegExp(
      r'\.setContent(?:Title|Text)\s*\(\s*"((?:\\.|[^"\\])*)"',
    );
    final violations = <String>[];
    for (final file in files) {
      final source = file.readAsStringSync();
      if (source.contains('Перевод отсутствует')) {
        violations.add('${file.path}: contains missing-translation fallback');
      }
      for (final match in uiCalls.allMatches(source)) {
        final value = match.group(1)!;
        if (cjk.hasMatch(value)) {
          violations.add('${file.path}: untranslated notification text: $value');
        }
      }
    }
    expect(violations, isEmpty,
        reason: 'Native notification localization issues:\n${violations.join('\n')}');
    final bridge = File('lib/services/agent_bridge.dart').readAsStringSync();
    expect(bridge, contains("return 'Откройте Heracles, чтобы ответить на вопрос модели.';"));
    expect(bridge, contains("return 'Откройте Heracles, чтобы проверить запрос и подтвердить или отклонить действие.';"));
    expect(bridge, isNot(contains(r"return '$clipped")));

    final buildProgress = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/BuildTaskProgress.kt',
    ).readAsStringSync();
    expect(buildProgress, contains('val safeTitle = if (title.any')); 
    expect(buildProgress, contains('val safeText = if (text.any'));
    expect(buildProgress, contains('Выполняется этап сборки…'));
    expect(buildProgress, isNot(contains('AgentBuildService.progress(context, text)')));

    final backgroundChat = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentChatService.kt',
    ).readAsStringSync();
    expect(backgroundChat, contains('"step" -> "Выполняется очередной шаг задачи"'));
    expect(backgroundChat, isNot(contains(r'"step" -> "Выполняется шаг $step"')));

  });

  test('provider and integration credential field labels are Russian', () {
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    final onboarding = File('lib/screens/onboarding_wizard.dart').readAsStringSync();
    final voice = File('lib/screens/voice_settings_screen.dart').readAsStringSync();
    final robots = File('lib/screens/robot_access_screen.dart').readAsStringSync();
    final mcp = File('lib/screens/mcp_screen.dart').readAsStringSync();

    for (final source in <String>[settings, onboarding]) {
      expect(source, contains("label: 'Базовый URL'"));
      expect(source, contains("label: 'API-ключ'"));
      expect(source, isNot(contains("label: 'Base URL'")));
      expect(source, isNot(contains("label: 'API Key'")));
    }
    for (final source in <String>[onboarding, voice]) {
      expect(source, contains("label: 'Ключ API DashScope'"));
      expect(source, contains("hint: 'Ключ доступа / токен'"));
      expect(source, isNot(contains("hint: 'Access Key / Token'")));
      expect(source, contains("label: 'ID приложения'"));
      expect(source, contains("label: 'Токен доступа'"));
      expect(source, contains("label: 'ID ресурса'"));
      expect(source, isNot(contains("label: 'DashScope API Key'")));
      expect(source, isNot(contains("label: 'Access Token'")));
    }
    for (final label in <String>[
      "label: 'Секрет приложения'",
      "label: 'Секрет клиента'",
      "label: 'Токен бота'",
    ]) {
      expect(robots, contains(label), reason: label);
    }
    expect(robots, isNot(contains("label: 'App Secret'")));
    expect(robots, isNot(contains("label: 'ClientSecret'")));
    expect(robots, isNot(contains("label: 'Bot Token'")));
    expect(mcp, contains("label: 'Команда (stdio)'"));
    expect(mcp, contains("label: 'URL (HTTP)'"));
    expect(mcp, isNot(contains("label: 'command（stdio）'")));
    expect(mcp, isNot(contains("label: 'url（http）'")));
  });

}), '')).join('\\n');
        for (final sink in literalUiSinks) {
          for (final match in sink.allMatches(source)) {
            final value = match.group(1) ?? '';
            if (cjk.hasMatch(value)) {
              final line = source.substring(0, match.start).split('\\n').length;
              violations.add(file.path + ':' + line.toString() + ': ' + value);
            }
          }
        }
      }
    }
    final strings = File('android/app/src/main/res/values/strings.xml');
    if (strings.existsSync()) {
      final source = strings.readAsStringSync();
      final stringElements = RegExp(r'<string\\b[^>]*>([\\s\\S]*?)</string>').allMatches(source);
      for (final match in stringElements) {
        final value = match.group(1) ?? '';
        if (cjk.hasMatch(value)) violations.add('strings.xml: ' + value);
      }
    }
    expect(violations, isEmpty, reason: 'Raw Chinese in native UI sinks/resources:\\n' + violations.join('\\n'));
  });

  test('provider test results and model catalog hints use Russian translations', () {
    setAppLocale('ru');
    expect(
      tr('上下文窗口，如 1M / 128K / 131072（默认 {placeholder}）',
          args: {'placeholder': 'Авто'}),
      'Контекстное окно, например 1M / 128K / 131072 (по умолчанию Авто)',
    );
    expect(
      tr('最大输出，如 32K / 32768（默认 {placeholder}）',
          args: {'placeholder': '16384'}),
      'Максимальный вывод, например 32K / 32768 (по умолчанию 16384)',
    );
    final providerTest = File('lib/widgets/provider_test_button.dart')
        .readAsStringSync();
    for (final sink in <String>[
      "tr('先填 Base URL 和模型名')",
      "tr('✅ 连接成功，模型回：{echo}', args: {",
      "tr('❌ API Key 不对或无权限（{status}）', args: {'status': res.statusCode})",
      "tr('❌ 路径不对（404）—— 请检查 Base URL 与协议类型')",
      "tr('❌ HTTP {status}：{snippet}', args: {'status': res.statusCode, 'snippet': FriendlyError.format(snippet).message})",
      "tr('TLS 握手被中断（若开着 VPN/代理，建议切节点或给该域名直连后重试）')",
      "tr('❌ 连不上：{hint}', args: {'hint': hint})",
    ]) {
      expect(providerTest, contains(sink), reason: sink);
    }
    final modelCatalog = File('lib/widgets/model_catalog_row.dart')
        .readAsStringSync();
    expect(modelCatalog, contains("tr('上下文窗口，如 1M / 128K / 131072（默认 {placeholder}）'"));
    expect(modelCatalog, contains("tr('最大输出，如 32K / 32768（默认 {placeholder}）'"));
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    expect(settings, contains("name: 'Qwen'"));
    expect(settings, contains("name: 'Zhipu AI'"));
    expect(settings, isNot(contains('通义千问')));
    expect(settings, isNot(contains('智谱')));
  });

  test('critical agent and background user-facing copy stays Russian', () {
    final localAgent = File('lib/services/local_agent.dart')
        .readAsStringSync()
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    final background = File('lib/background/agent_background_entry.dart')
        .readAsStringSync()
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    final forbidden = <String>[
      '请默认使用简体中文回复用户',
      '我先看看工作区里有什么',
      '工具调用预算已用',
      '模型 \$from 失败，已自动切换到',
      '后台保护未能启动',
      '这个任务上次在',
      '没有可用的模型配置（请先设置 API Key 与模型）',
    ];
    for (final phrase in forbidden) {
      expect(localAgent.contains(phrase), isFalse, reason: phrase);
      expect(background.contains(phrase), isFalse, reason: phrase);
    }
    expect(localAgent, contains('По умолчанию отвечай пользователю на русском языке'));
    expect(localAgent, contains('Сначала посмотрю, что находится в рабочей области'));
    expect(localAgent, contains('Использовано вызовов инструментов'));
    expect(background, contains('【Продолжение задачи】'));
    expect(background, contains('Нет доступной конфигурации модели'));
  });


  test('settings and decision model labels are Russian', () {
    final settings = File('lib/models/settings.dart').readAsStringSync();
    final jev = File('lib/models/jev.dart').readAsStringSync();
    final userFacingLabels = <String>[
      'Ручное подтверждение', 'Автоматически в рабочей области', 'Полный доступ',
      'Китайский', 'Английский', 'Светлая', 'Тёмная', 'Чёрно-белая',
      'Мягкая дымка', 'Северное сияние', 'Краткий', 'Стандартный',
      'Подробный', 'Отправить в очередь', 'Прервать и отправить',
      'Низкий', 'Высокий', 'Максимальный', 'Спрашивать каждый раз',
      'Всегда без подтверждения',
    ];
    for (final label in userFacingLabels) {
      expect(settings.contains(label), isTrue, reason: label);
    }
    expect(jev, contains("'Облако'"));
    expect(jev, contains("'Локальная 0,8B'"));
    expect(jev, contains("'Локальная 2B'"));
    expect(jev, contains('Обоснование из рассуждения модели решений'));
    expect(settings.contains("manual('手动审批'"), isFalse);
    expect(jev.contains("JevSource.cloud => '云端'"), isFalse);
  });

  test('user-visible local-agent summaries use Russian copy', () {
    final source = File('lib/services/local_agent.dart').readAsStringSync();
    for (final phrase in <String>[
      '任务被用户取消',
      '已用 \$tokensSpent / \$tokenLimit token',
      '连续 \$noProgressStreak 轮没有进展',
      '审批超时未决定，按拒绝处理',
      'Android 后台运行时限已到，任务已暂停。',
    ]) {
      expect(source.contains(phrase), isFalse, reason: phrase);
    }
    expect(source, contains('Задача отменена пользователем'));
    expect(source, contains('Использовано токенов: \$tokensSpent'));
    expect(source, contains('Истёк срок подтверждения; действие отклонено'));
  });


  test('attachment and automation service messages are Russian', () {
    final attachment = File('lib/services/attachment_text.dart').readAsStringSync();
    final automation = File('lib/services/automation_runner.dart').readAsStringSync();
    for (final phrase in <String>[
      '没有发送：本轮附件总量已达上限',
      '是空文件，没有发送',
      '无法直接读取内容',
      '没有可提取的文字',
      '写入任务清单失败',
      '任务不存在（可能已被删除）',
      '同一任务正在执行，本次跳过',
      '执行时异常：',
    ]) {
      expect(attachment.contains(phrase), isFalse, reason: phrase);
      expect(automation.contains(phrase), isFalse, reason: phrase);
    }
    expect(attachment, contains('достигнут лимит вложений'));
    expect(attachment, contains('Не удалось прочитать вложение'));
    expect(automation, contains('Задача отключена и не будет выполнена'));
    expect(automation, contains('Исключение во время выполнения'));
  });

  test('settings, goal, sub-agent and bot service copy stays Russian', () {
    final settings = File('lib/services/device_settings_capability.dart').readAsStringSync();
    final goals = File('lib/services/goal_service.dart').readAsStringSync();
    final subAgents = File('lib/services/sub_agent_controller.dart').readAsStringSync();
    final bots = File('lib/services/bot_service.dart').readAsStringSync();
    for (final phrase in <String>[
      '当前运行环境没有挂载实时设置控制器',
      '已将外观切换为',
      '轮次预算用尽，等你决定',
      '面向用户的解释、步骤、判据、证据和阻塞原因必须用俄语',
      '子代理服务未就绪',
      '请启用子代理并切换回原模型后恢复',
      '早上好，Heracles 在线待命中',
      '请先在 Heracles 设置中配置可用的模型与 API Key',
      '该操作需要你确认后才能继续',
    ]) {
      expect(settings.contains(phrase), isFalse, reason: phrase);
      expect(goals.contains(phrase), isFalse, reason: phrase);
      expect(subAgents.contains(phrase), isFalse, reason: phrase);
      expect(bots.contains(phrase), isFalse, reason: phrase);
    }
    expect(settings, contains('В текущем окружении не подключён контроллер настроек'));
    expect(goals, contains('Все объяснения для пользователя'));
    expect(subAgents, contains('Сервис дочерних агентов не готов'));
    expect(bots, contains('Доброе утро! Heracles на связи.'));
  });

  test('long session paging notices are localized in Russian', () {
    setAppLocale('ru');
    expect(
      tr(
        '（会话记录超过通道 1MB 上限：仅为省内存加载了最近 {count} 条；更早的消息仍在磁盘上，可继续加载。）',
        args: {'count': 200},
      ),
      'Показаны последние 200 записей истории, чтобы снизить расход памяти. Более ранние сообщения сохранены на диске и доступны для загрузки.',
    );
    expect(
      tr('（通道不支持尾部读取且记录超过 1MB：当前显示的是前 1MB 的末尾，**最新消息可能未显示**；请升级 App。）'),
      contains('последние сообщения могли не отобразиться'),
    );
    expect(
      tr('通道不支持尾部读取（旧宿主），且会话超过通道 1MB 上限：当前只拿到前 1MB，**最新消息可能未显示**。请升级 App 后重新打开会话。'),
      contains('последние сообщения могли не отобразиться'),
    );
    expect(
      tr(
        '通道不支持尾部读取（旧宿主）：仅为省内存加载了最近 {count} 条；更早的消息仍在磁盘上。',
        args: {'count': 200},
      ),
      contains('Загружены последние 200 записей'),
    );
    expect(
      tr(
        '（通道不支持尾部读取（旧宿主）：仅为省内存加载了最近 {count} 条；更早的消息仍在磁盘上。）',
        args: {'count': 200},
      ),
      contains('последние 200 записей'),
    );
  });

  test('skill installer outcomes and voice download notes stay Russian', () {
    setAppLocale('ru');
    expect(
      trUserMessage('拿不到技能目录（宿主未返回全局技能路径）'),
      'Не удалось получить каталог навыков: хост не вернул глобальный путь.',
    );
    expect(trUserMessage('一个文件都没读出来'), 'Не удалось прочитать ни одного файла.');
    expect(trUserMessage('没有可安装的技能文件'), 'Нет файлов навыка для установки.');
    expect(trUserMessage('认不出这是技能包'), 'Не удалось распознать пакет навыка.');

    final voice = File('lib/services/voice_service.dart').readAsStringSync()
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    expect(voice, contains(r"note: '${tr('正在下载')} ${f.name}',"));
    expect(voice, isNot(contains(r"note: '正在下载 ${f.name}',")));
  });

  test('terminal and file-preview user-facing messages are Russian', () {
    setAppLocale('ru');
    final terminal = File('lib/widgets/terminal_sheet.dart').readAsStringSync();
    final htmlPreview = File('lib/widgets/html_preview_view.dart').readAsStringSync();
    final filePreview = File('lib/widgets/file_preview_body.dart').readAsStringSync();

    for (final phrase in <String>[
      '内置终端命令：',
      '清屏',
      '恢复默认配色',
      '已切换配色：',
      '无效色号：',
      "name: '默认'",
      "name: '琥珀'",
      "name: '极简白'",
    ]) {
      expect(terminal.contains(phrase), isFalse, reason: phrase);
    }
    expect(terminal, contains('Встроенные команды терминала:'));
    expect(terminal, contains('Палитра изменена:'));
    expect(htmlPreview, contains("stripped.isEmpty ? tr('（空 HTML 页面）')"));
    expect(
      tr('已显示前 {shown} 页（共 {total} 页）', args: {'shown': 2, 'total': 8}),
      'Показаны первые 2 стр. из 8',
    );
    expect(tr('已保存：{name}', args: {'name': 'report.pdf'}), 'Сохранено: report.pdf');
    expect(trUserMessage('文件路径为空'), 'Путь к файлу не указан');
    expect(
      trUserMessage('复杂版式文件暂不支持原排版导出 PDF，可直接分享原文件'),
      'Экспорт PDF с сохранением сложной вёрстки пока не поддерживается. Можно поделиться исходным файлом.',
    );
    expect(trUserMessage('当前文件类型不支持按文本导出 PDF，可直接分享原文件'),
        'Этот тип файла нельзя экспортировать в PDF как текст. Можно поделиться исходным файлом.');
    expect(trUserMessage('分享失败'), 'Не удалось поделиться файлом');
    expect(trUserMessage('当前文件不支持导出 PDF'), 'Экспорт PDF для этого файла не поддерживается');
    expect(trUserMessage('生成 PDF 失败'), 'Не удалось создать PDF');
    expect(trUserMessage('保存 PDF 失败'), 'Не удалось сохранить PDF');
    expect(filePreview, contains("tr('已显示前 {shown} 页（共 {total} 页）'"));
    expect(filePreview, contains("tr('已保存：{name}'"));
  });


  test('device extension and browser capability responses are Russian', () {
    final extensions =
        File('lib/services/device_extra_capabilities.dart').readAsStringSync();
    final browser =
        File('lib/services/device_browser_capability.dart').readAsStringSync();
    for (final phrase in <String>[
      '读取剪贴板失败',
      '写入剪贴板失败',
      '当前没有已安装的技能',
      '当前没有已连接的 MCP 服务器',
      '内置浏览器尚未打开',
      '当前没有捕获到 JS 控制台错误日志',
    ]) {
      expect(extensions.contains(phrase) || browser.contains(phrase), isFalse,
          reason: phrase);
    }
    for (final phrase in <String>[
      'Не удалось прочитать буфер обмена',
      'Буфер обмена обновлён',
      'Установленные навыки отсутствуют',
      'Нет подключённых MCP-серверов',
    ]) {
      expect(extensions, contains(phrase), reason: phrase);
    }
    expect(browser, contains('Встроенный браузер не открыт'));
    expect(browser, contains('Ошибок консоли JavaScript пока нет'));
  });


  test('meeting participant failures use friendly Russian formatting', () {
    final source = File('lib/meeting/workspace.dart').readAsStringSync();
    expect(source, contains('FriendlyError.format(s["failed"][m.id].toString()).message'));
    expect(source, isNot(contains(': s["failed"][m.id] ??')));
  });

  test('meeting organization validation errors use friendly Russian formatting', () {
    final source = File('lib/meeting/organization.dart').readAsStringSync();
    expect(source, contains('FriendlyError.format(error.message.toString()).message'));
    expect(source, isNot(contains('tr(error.message)')));
  });

  test('decision and workspace file errors are formatted before display', () {
    final decision = File('lib/widgets/decision_panel.dart').readAsStringSync();
    expect(decision, contains('FriendlyError.format(jev.lastError!).message'));
    final workspace = File('lib/widgets/workspace_files_sheet.dart').readAsStringSync();
    expect(workspace, contains('FriendlyError.format(err).message'));
  });

  test('chat-plus, GitHub clone and cron errors use the shared Russian formatter', () {
    final githubConnect = File('lib/widgets/github_connect_sheet.dart').readAsStringSync();
    expect(githubConnect, contains('FriendlyError.format(r.reason).message'));
    expect(githubConnect, contains('FriendlyError.format((result as GitHubAuthFailure).reason).message'));
    expect(githubConnect, isNot(contains('_error = (result as GitHubAuthFailure).reason;')));
    expect(githubConnect, isNot(contains('_error = r.reason;')));
    final plus = File('lib/widgets/chat_plus_sheet.dart').readAsStringSync();
    expect(plus, contains('FriendlyError.format(e.toString()).message'));
    expect(plus, contains('FriendlyError.format(snap.error!).message'));
    expect(plus, isNot(contains(r"_filesError = '$e';")));
    expect(plus, isNot(contains(r"_skillsError = '$e';")));
    expect(plus, isNot(contains(r"_mcpsError = '$e';")));
    final git = File('lib/widgets/github_repo_sheet.dart').readAsStringSync();
    expect(git, contains('FriendlyError.format(r.reason).message'));
    final automation = File('lib/widgets/automation_task_sheet.dart').readAsStringSync();
    expect(automation, contains('FriendlyError.format(e.message.toString()).message'));
  });

  test('remaining dynamic preview and automation failures are localized', () {
    final preview = File('lib/widgets/file_preview_body.dart').readAsStringSync();
    expect(preview, contains('FriendlyError.format(data.error!).message'));
    final wiring = File('lib/services/automation_wiring.dart').readAsStringSync();
    expect(wiring, contains('FriendlyError.format(reason).message'));
    final search = File('lib/screens/search_settings_screen.dart').readAsStringSync();
    expect(search, contains('FriendlyError.format(e.toString()).message'));
    expect(search, isNot(contains(r"FriendlyError.format(trUserMessage('$e')).message")));
  });

  test('critical service outputs contain no executable Chinese strings', () {
    final paths = <String>[
      'lib/services/agent_background_client.dart',
      'lib/services/attachment_text.dart',
      'lib/services/automation_schedule_math.dart',
      'lib/services/automation_wiring.dart',
      'lib/services/background_protection.dart',
      'lib/services/config_backup_service.dart',
      'lib/services/custom_mode_store.dart',
      'lib/services/device_extra_capabilities.dart',
      'lib/services/foreground_ticker.dart',
      'lib/services/group_chat_store.dart',
      'lib/services/history_rows_loader.dart',
      'lib/services/image_input.dart',
      'lib/services/jev_service.dart',
      'lib/services/run_request_compose.dart',
      'lib/services/search_config_service.dart',
      'lib/services/skill_installer.dart',
      'lib/services/streaming_buffer_store.dart',
      'lib/services/usage_math.dart',
      'lib/services/voice_cloud_asr.dart',
      'lib/services/voice_input.dart',
      'lib/services/voice_tts.dart',
    ];
    for (final path in paths) {
      final source = File(path)
          .readAsStringSync()
          .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
      final executable = source
          .split('\n')
          .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
          .join('\n');
      expect(
        RegExp(r'[\u3400-\u9fff]').hasMatch(executable),
        isFalse,
        reason: '$path contains untranslated executable Chinese text',
      );
    }
  });

  test('critical widget error and status outputs stay Russian', () {
    final codeEditor = File('lib/widgets/code_editor_view.dart').readAsStringSync();
    expect(codeEditor, contains('FriendlyError.format(raw['));
    expect(codeEditor, contains('Канал записи недоступен'));
    expect(codeEditor, isNot(contains("?? '保存失败'")));

    final preview = File('lib/widgets/file_preview_body.dart').readAsStringSync();
    expect(preview, contains('FriendlyError.format(e.toString()).message'));
    expect(preview, contains('Экспорт этого файла в PDF не поддерживается'));

    final toolCard = File('lib/widgets/v04_tool_card.dart').readAsStringSync();
    expect(toolCard, contains("_row(h, 'Результат'"));
    expect(toolCard, contains('FriendlyError.format(first.isEmpty ? r : first).message'));

    final subAgent = File('lib/widgets/subagent_card.dart').readAsStringSync();
    expect(subAgent, contains('Сводка недоступна на русском языке'));
    expect(subAgent, contains('_safeSubAgentSummary(item.summary)'));
  });

  test('open-source license metadata labels are Russian', () {
    final data = File('lib/data/open_source_licenses.dart').readAsStringSync();
    final metadata = data
        .split('\n')
        .where((line) => line.trimLeft().startsWith('origin:') || line.trimLeft().startsWith('note:'))
        .join('\n');
    expect(RegExp(r'[\u3400-\u9fff]').hasMatch(metadata), isFalse);
    expect(metadata, contains('Клиентская часть'));
    expect(metadata, contains('Транзитивная зависимость'));
    final generator = File('tool/generate_oss_licenses.py').readAsStringSync();
    expect(generator, contains("tags.append('Клиентская часть')"));
    expect(generator, contains("origin[dep] = 'Транзитивная зависимость'"));
  });

  test('approval and workbench visible labels are Russian', () {
    final approval = File('lib/widgets/bw_approval.dart').readAsStringSync();
    expect(approval, contains('Удалять и перемещать любые файлы'));
    expect(approval, contains('Запрос закрыт и считается отклонённым'));
    expect(approval, isNot(contains('tr(line)')));
    expect(approval, isNot(contains('tr(descriptions[mode]!)')));
    expect(approval, isNot(contains('tr(kApprovalDismissedToast)')));
    expect(approval, isNot(contains('· 直接删除、移动任意文件')));
    final pane = File('lib/widgets/workbench_pane.dart').readAsStringSync();
    expect(pane, contains("'Файлы'"));
    expect(pane, contains("'Браузер'"));
    expect(pane, contains("'Терминал'"));
    expect(pane, contains("'Команда'"));
    final step = File('lib/widgets/stream_step.dart').readAsStringSync();
    expect(step, contains("step.title == 'Вывод текущего раунда'"));
    expect(step, contains("step.title == '本轮输出'"));
  });

  test('first-run tutorial is Russian and native route labels stay compatible', () {
    final tutorial = File('lib/screens/tutorial_screen.dart').readAsStringSync();
    expect(tutorial, contains('Поручите задачу ассистенту'));
    expect(tutorial, contains('Ассистент может управлять телефоном'));
    expect(tutorial, isNot(contains('把任务交给它')));
    expect(tutorial, isNot(contains('也能直接操作手机')));
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    expect(settings, contains("(_diag['route'] as String?) == 'Нет'"));
    expect(settings, contains("(_diag['route'] as String?) == '无'"));
  });

  test('default workspace label is Russian and legacy display names migrate', () {
    final registry = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/WorkspaceRegistry.kt',
    ).readAsStringSync();
    expect(registry, contains('APP_WORKSPACE_NAME = "Рабочая область по умолчанию"'));
    expect(registry, contains('storedName == LEGACY_APP_WORKSPACE_NAME'));
    expect(registry, contains('LEGACY_APP_WORKSPACE_NAME = "默认工作区"'));
    final model = File('lib/models/workspace.dart').readAsStringSync();
    expect(model, contains("name == 'Рабочая область по умолчанию'"));
    expect(model, contains("name == '默认工作区'"));
    final bot = File('lib/services/bot_service.dart').readAsStringSync();
    expect(bot, contains("name == 'Рабочая область по умолчанию'"));
    expect(bot, contains("name == '默认工作区'"));
  });

  test('native workspace, shell and skill bridge messages are Russian', () {
    final paths = <String>[
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceFs.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShell.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DevicePermissionChecker.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShellManager.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/SkillsBridge.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/MemoryStore.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/MeetingService.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentBuildService.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentSummaryHistory.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/McpConfigBridge.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/ShizukuManager.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceHealth.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/WirelessPairingService.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/IslandOverlay.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/FileSharePdfBridge.kt',
    ];
    for (final path in paths) {
      final source = File(path)
          .readAsStringSync()
          .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
      final executable = source
          .split('\n')
          .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
          .join('\n');
      expect(
        RegExp(r'[\u3400-\u9fff]').hasMatch(executable),
        isFalse,
        reason: '$path still contains Chinese executable text',
      );
    }
    final deviceChannel = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceChannel.kt',
    ).readAsStringSync();
    expect(deviceChannel, contains('Heracles ждёт подтверждения действия.'));
    expect(deviceChannel, contains(r'Внутренняя ошибка канала устройства (${e.javaClass.simpleName})'));
    final deviceChannelUiFailures = deviceChannel
        .split('\n')
        .where((line) => line.contains('failure(') || line.contains('reply('))
        .join('\n');
    expect(deviceChannelUiFailures, isNot(contains(r'${e.message}')));
    final deviceShellErrorSource = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShell.kt',
    ).readAsStringSync();
    expect(deviceShellErrorSource, contains(r'${e.javaClass.simpleName}'));
    expect(deviceShellErrorSource, isNot(contains(r'${e.message}')));
    expect(deviceChannel, isNot(contains('模型在等你确认一个操作')));
    final folderPicker = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/FolderPickerBridge.kt',
    ).readAsStringSync();
    expect(folderPicker, contains('Heracles может читать и записывать только в настоящую папку рабочей области.'));
    expect(folderPicker, isNot(contains('请选择「内部存储」里的一个子文件夹')));
    final camera = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/CameraBridge.kt',
    ).readAsStringSync();
    expect(camera, contains('Не удалось открыть камеру. Проверьте разрешение'));
    expect(camera, isNot(contains('无法打开相机')));
    final agentChat = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentChatService.kt',
    ).readAsStringSync();
    final agentChatCode = agentChat
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    for (final oldMessage in <String>[
      '任务执行中',
      '正在处理…',
      '全部暂停',
      '任务完成',
      '任务失败：',
      '网络中断，等待重试…',
      '有操作需要你确认',
      '任务需要屏幕操作，等你解锁后继续',
    ]) {
      expect(agentChatCode, isNot(contains(oldMessage)), reason: oldMessage);
    }
    expect(agentChatCode, contains('Выполнение задачи'));
    expect(agentChatCode, contains(r'"step" -> "Выполняется очередной шаг задачи"'));
    expect(agentChatCode, contains(r'"failed" -> "Задача завершилась с ошибкой"'));
    expect(agentChatCode, contains(r'"network_wait" -> "Соединение потеряно; ожидание повтора…"'));
    expect(agentChatCode, isNot(contains(r'"failed" -> "Ошибка задачи: $msg"')));
    expect(agentChatCode, isNot(contains(r'"network_wait" -> if (msg.isNotEmpty()) msg')));
    expect(agentChatCode, contains('Задача завершена'));
    final deviceShell = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShell.kt',
    ).readAsStringSync();
    expect(deviceShell, contains('Команда отменена до запуска'));
    expect(deviceShell, isNot(contains('命令在启动前已取消')));
  });

  test('device capabilities has no executable Chinese UI/tool-result strings', () {
    final source = File('lib/services/device_capabilities.dart')
        .readAsStringSync()
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
    final executable = source
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    expect(
      RegExp(r'[\u3400-\u9fff]').hasMatch(executable),
      isFalse,
      reason: 'Executable device capability strings must be Russian; '
          'Chinese is allowed only in comments/documentation.',
    );
  });

  test('device capability responses use Russian wording', () {
    final source =
        File('lib/services/device_capabilities.dart').readAsStringSync();
    for (final phrase in <String>[
      '无障碍观察没有返回界面 XML。',
      '动作已执行。',
      '请把这条报给开发者',
      '读取二进制失败（通道未返回 bytes）',
      '当前环境不支持二进制读取（通道缺失）',
      '命令为空。',
      'Run 已取消，设备命令未启动。',
      '沙箱拒绝了这次执行',
      '搜索服务返回空结果（没有可用条目）。',
      'URL 里没有主机名',
      '文件不存在：',
      '命令**根本没有执行**',
      '宿主没有返回全局技能目录',
      '⚠️ 输出已截断',
      '手机接管通道失败（无错误详情）。',
      '设备通道返回了失败，但没有给出原因',
      r"'文件太大（${_formatSize(size)}，上限 '",
      '已发送通知',
      '发送通知失败（原因未知）',
      '当前环境不支持本地通知（通道缺失）',
      '已记入',
    ]) {
      expect(source, isNot(contains(phrase)), reason: phrase);
    }
    for (final phrase in <String>[
      'Средство наблюдения доступности не вернуло XML интерфейса.',
      'Действие выполнено.',
      'Ответ канала exec.run имеет неверный формат: отсутствует код завершения. Сообщите об этом разработчику.',
      'Не удалось прочитать двоичные данные',
      'Текущая среда не поддерживает чтение двоичных данных',
      'Команда не должна быть пустой.',
      'Запуск отменён: команда на устройстве не выполнялась.',
      'Песочница отклонила выполнение',
      'Поисковая служба вернула пустой результат.',
      'В URL отсутствует имя хоста',
      'Файл не найден:',
      'Удалено:',
      'Команда **вообще не запускалась**.',
      'Хост не вернул общий каталог навыков',
      '⚠️ Вывод обрезан:',
      'Не удалось управлять телефоном: канал не вернул подробности ошибки.',
      'Канал устройства сообщил об ошибке',
      'Файл слишком большой (',
      'Уведомление отправлено',
      'Не удалось отправить уведомление: причина неизвестна.',
      'Текущая среда не поддерживает локальные уведомления: канал недоступен.',
      'Сохранено в памяти',
    ]) {
      expect(source, contains(phrase), reason: phrase);
    }
  });


  test('chat screen sanitizes exception messages before Russian interpolation', () {
    final source = File('lib/screens/chat_screen.dart').readAsStringSync();
    expect(source, isNot(contains("args: {'error': e}")));
    expect(
      source.split("args: {'error': FriendlyError.format(e.toString()).message}").length - 1,
      6,
      reason: 'All six error interpolations across five catch blocks must translate dynamic exception text.',
    );
    expect(source, contains('String? _localizedToolResult(String? result, bool? ok)'));
    expect(source, contains("decoded['ok'] == false"));
    expect(source, contains("result: _localizedToolResult(e.result ?? 'Ошибка выполнения инструмента', e.ok)"));
  });

  test('tutorial page titles and body copy are direct Russian copy', () {
    expect(kTutorialPages, isNotEmpty);
    final source = File('lib/screens/tutorial_screen.dart').readAsStringSync();
    expect(source, contains('page.title,'));
    expect(source, contains('page.body,'));
    expect(source, isNot(contains('tr(page.title)')));
    expect(source, isNot(contains('tr(page.body)')));
    for (final page in kTutorialPages) {
      expect(
        RegExp(r'[\u0400-\u04ff]').hasMatch(page.title),
        isTrue,
        reason: 'Tutorial title must contain Russian text: ${page.title}',
      );
      expect(
        RegExp(r'[\u0400-\u04ff]').hasMatch(page.body),
        isTrue,
        reason: 'Tutorial body must contain Russian text: ${page.body}',
      );
      expect(RegExp(r'[\u3400-\u9fff]').hasMatch(page.title), isFalse);
      expect(RegExp(r'[\u3400-\u9fff]').hasMatch(page.body), isFalse);
    }
  });


  test('JEV server diagnostic messages are sanitized before Russian UI display', () {
    setAppLocale('ru');
    final source = File('lib/screens/jev_settings_screen.dart').readAsStringSync();
    expect(source, contains("trUserMessage(d.serverMessage ?? '—')"));
    expect(source, isNot(contains(r"message：${d.serverMessage")));
    expect(
      trUserMessage('未知的服务器错误内容'),
      'Операция не выполнена',
    );
    expect(RegExp(r'[\u3400-\u9fff]').hasMatch(
      trUserMessage('未知的服务器错误内容'),
    ), isFalse);
  });


  test('screens sanitize raw exceptions before displaying dynamic errors', () {
    final expected = <String, List<String>>{
      'lib/screens/mcp_screen.dart': [
        'FriendlyError.format(trUserMessage(e.toString())).message',
      ],
      'lib/screens/onboarding_wizard.dart': [
        r"FriendlyError.format(trUserMessage('$e')).message",
      ],
      'lib/screens/robot_access_screen.dart': [
        r"FriendlyError.format(trUserMessage('$e')).message",
      ],
      'lib/screens/search_settings_screen.dart': [
        'FriendlyError.format(e.toString()).message',
      ],
      'lib/screens/settings_screen.dart': [
        r"FriendlyError.format(trUserMessage('$e')).message",
      ],
      'lib/screens/jev_settings_screen.dart': [
        r"failureMessage: FriendlyError.format(e.toString()).message",
      ],
    };
    for (final entry in expected.entries) {
      final source = File(entry.key).readAsStringSync();
      for (final expression in entry.value) {
        expect(source, contains(expression),
            reason: '${entry.key} must sanitize dynamic exception output');
      }
    }
    final mcp = File('lib/screens/mcp_screen.dart').readAsStringSync();
    final onboarding = File('lib/screens/onboarding_wizard.dart').readAsStringSync();
    final robot = File('lib/screens/robot_access_screen.dart').readAsStringSync();
    final search = File('lib/screens/search_settings_screen.dart').readAsStringSync();
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    final jev = File('lib/screens/jev_settings_screen.dart').readAsStringSync();
    final voice = File('lib/screens/voice_settings_screen.dart').readAsStringSync();
    expect(mcp, isNot(contains('_error = e.toString();')));
    expect(onboarding, isNot(contains(r"_sandboxError = '$e';")));
    expect(robot, isNot(contains(r"_qrStatus = '$e';")));
    expect(search, isNot(contains('_readError = e.toString();')));
    expect(settings, isNot(contains(r"_memoryFileError = '$e';")));
    expect(settings, isNot(contains(r"MemoryScopeSnapshot.error('$e')")));
    expect(jev, isNot(contains(r"failureMessage: '$e'")));
    expect(onboarding, contains('FriendlyError.format(trUserMessage(st.termuxError)).message'));
    expect(robot, contains('FriendlyError.format(trUserMessage(r.message)).message'));
    expect(voice, contains('FriendlyError.format(trUserMessage(state.error!)).message'));
    expect(voice, contains('FriendlyError.format(trUserMessage(_voice.prepareError!)).message'));
    expect(onboarding, contains(r"FriendlyError.format(trUserMessage('$e')).message"));
    expect(onboarding, contains("FriendlyError.format(trUserMessage(st.termuxError)).message"));
    expect(search, contains("FriendlyError.format(e.toString()).message"));
    expect(settings, contains("FriendlyError.format(trUserMessage(e.message)).message"));
    expect(settings, contains(r"FriendlyError.format(trUserMessage('$e')).message"));
    final capabilities = File('lib/services/device_capabilities.dart').readAsStringSync();
    final automationWiring = File('lib/services/automation_wiring.dart').readAsStringSync();
    expect(capabilities, contains("import '../i18n/l10n.dart';"));
    expect(capabilities, contains(r"${trUserMessage(_humanize(e))}"));
    expect(capabilities, contains(r"${trUserMessage(e.toString())}"));
    expect(capabilities, isNot(contains('Глобальная памятьпамять')));
    expect(automationWiring, contains('FriendlyError.format(reason).message'));
  });

  test('native meeting service errors never expose raw exception text', () {
    final source = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/MeetingService.kt',
    ).readAsStringSync();
    expect(
      source,
      contains('result.error("meeting_service", meetingServiceFailureMessage(), null)'),
    );
    expect(source, contains('Не удалось выполнить команду службы встречи'));
    expect(
      source,
      isNot(contains('result.error("meeting_service", e.message, null)')),
    );
  });


  test('native browser script errors do not expose exception details', () {
    final native = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/InAppBrowserFactory.kt',
    ).readAsStringSync();
    final browser = File('lib/widgets/in_app_browser_sheet.dart').readAsStringSync();
    expect(native, contains('result.success("__HERACLES_NATIVE_SCRIPT_ERROR__")'));
    expect(native, isNot(contains(r'result.success("ERR:${e.message}")')));
    expect(browser, contains("static const String _nativeScriptError = '__HERACLES_NATIVE_SCRIPT_ERROR__'"));
    expect(browser, contains('Не удалось выполнить действие в браузере'));
    expect(browser, contains('if (_isNativeScriptError(res)) return _scriptFailure();'));
    expect(browser, contains('if (_isNativeScriptError(result)) return _scriptFailure();'));
    expect(browser, contains('if (_isNativeScriptError(html)) return _scriptFailure();'));
  });


  test('native and platform error sinks do not expose raw exception messages', () {
    final mainActivity = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/MainActivity.kt',
    ).readAsStringSync();
    final camera = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/CameraBridge.kt',
    ).readAsStringSync();
    final picker = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/FilePickerBridge.kt',
    ).readAsStringSync();
    expect(mainActivity, contains('Не удалось открыть меню отправки'));
    expect(mainActivity, contains('Не удалось запустить системный установщик'));
    expect(mainActivity, contains('Не удалось открыть настройки разрешений'));
    expect(mainActivity, isNot(contains('e.message ?: "Не удалось поделиться"')));
    expect(mainActivity, isNot(contains(r'Не удалось запустить установщик: ${e.message}')));
    expect(camera, contains('error?.invoke("Не удалось обработать результат камеры")'));
    expect(picker, contains('error?.invoke("Не удалось обработать выбранные файлы")'));

    final update = File('lib/services/app_update_service.dart').readAsStringSync();
    final backup = File('lib/services/config_backup_service.dart').readAsStringSync();
    final capabilities = File('lib/services/device_capabilities.dart').readAsStringSync();
    final voice = File('lib/services/voice_service.dart').readAsStringSync();
    expect(update, contains('FriendlyError.format(nativeError).message'));
    expect(update, contains('FriendlyError.format(e.toString()).message'));
    expect(backup, contains('FriendlyError.format(e.toString()).message'));
    expect(capabilities, contains('FriendlyError.format(e.message ?? e.code).message'));
    expect(capabilities, isNot(contains(r'${e.message ?? e.code}')));
    expect(voice, contains('FriendlyError.format(e.message ?? e.type.name).message'));
    expect(voice, contains('FriendlyError.format(e.toString()).message'));
  });


  test('native voice and wireless ADB errors use safe Russian messages', () {
    final voice = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/VoiceRecorder.kt',
    ).readAsStringSync();
    final adb = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/WirelessAdbBridge.kt',
    ).readAsStringSync();
    expect(voice, contains('Не удалось открыть микрофон. Проверьте разрешение на запись звука.'));
    expect(voice, isNot(contains(r'Не удалось открыть микрофон (${e.javaClass.simpleName}:')));
    expect(adb, contains('Не удалось выполнить команду беспроводного ADB'));
    expect(adb, contains('Не удалось открыть системные настройки'));
    expect(adb, contains('ExecOut(-1, "Не удалось запустить adb", false)'));
    expect(adb, isNot(contains(r'Ошибка вызова беспроводного ADB: ${e.javaClass.simpleName}')));
  });


  test('native device health, Termux, and sandbox errors avoid raw exception text', () {
    final health = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceHealth.kt',
    ).readAsStringSync();
    final termux = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/EmbeddedTermuxRuntime.kt',
    ).readAsStringSync();
    final sandbox = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/SandboxBridge.kt',
    ).readAsStringSync();
    expect(health, contains('failure("Не удалось прочитать данные о состоянии устройства")'));
    expect(health, isNot(contains(r'e.javaClass.simpleName}: ${e.message}')));
    expect(termux, contains('Не удалось запустить Termux. Проверьте, установлен ли Termux и доступна ли среда.'));
    expect(termux, isNot(contains(r'Не удалось запустить Termux: ${e.message}')));
    expect(sandbox, contains('private fun safeSandboxError(cause: Throwable, fallback: String)'));
    expect(sandbox, contains('val code = (cause as? SandboxException)?.code'));
    expect(sandbox, isNot(contains('?.code?.takeIf { it.isNotBlank() }')));
    expect(sandbox, contains('failure(safeSandboxError(e, "Не удалось выполнить операцию песочницы"))'));
    expect(sandbox, isNot(contains('e.message ?: e.javaClass.simpleName')));
    expect(sandbox, isNot(contains(r'${e.javaClass.simpleName}: ${e.message}')));
  });


  test('native filesystem, shell, Shizuku, and renderer errors are sanitized', () {
    final fs = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceFs.kt',
    ).readAsStringSync();
    final shell = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShellManager.kt',
    ).readAsStringSync();
    final shizuku = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/ShizukuManager.kt',
    ).readAsStringSync();
    final renderer = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/HtmlToImageRenderer.kt',
    ).readAsStringSync();
    final sandbox = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/SandboxBridge.kt',
    ).readAsStringSync();
    expect(fs, contains('fail("Недопустимый параметр")'));
    expect(fs, isNot(contains('Ошибка файловой операции:')));
    expect(fs, isNot(contains('Синхронизация не удалась:')));
    expect(shell, contains('onResult(false, "Не удалось запросить разрешение Stellar")'));
    expect(shell, isNot(contains('Не удалось запросить разрешение Stellar:')));
    expect(shizuku, contains('onResult(false, "Не удалось запросить разрешение Shizuku")'));
    expect(shizuku, isNot(contains('Не удалось запросить разрешение Shizuku:')));
    expect(renderer, contains('Не удалось отрисовать или сохранить изображение'));
    expect(renderer, isNot(contains('Не удалось отрисовать или сохранить изображение:')));
    expect(sandbox, isNot(contains('failure(e.message ?: e.javaClass.simpleName)')));
    expect(sandbox, contains('safeSandboxError(e, "Не удалось выполнить операцию песочницы")'));
  });


  test('agent bridge platform and memory errors are formatted before return', () {
    final bridge = File('lib/services/agent_bridge.dart').readAsStringSync();
    expect(bridge, contains('FriendlyError.format(e.message ?? e.code).message'));
    expect(bridge, isNot(contains('throw AgentBridgeException(e.message ?? e.code)')));
    expect(bridge, isNot(contains('error: e.message);')));
    expect(bridge, isNot(contains('MemoryWriteResult.failure(e.message)')));
    expect(bridge, contains('FriendlyError.format(e.toString()).message'));
  });

  test('all native Kotlin UI sinks avoid raw Chinese literals', () {
    final root = Directory('android/app/src/main/kotlin');
    expect(root.existsSync(), isTrue);
    final files = root
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.kt'));
    final cjk = RegExp(r'[\u3400-\u9fff]');
    final literal = r'"((?:\\.|[^"\\])*)"';
    final sinks = <RegExp>[
      RegExp(r'\b(?:setTitle|setMessage|setText|setContentTitle|setContentText|setTicker|setSubText|setBigText|setAccessibilityPaneTitle|announceForAccessibility)\s*\(\s*' + literal, dotAll: true),
      RegExp(r'\bToast\s*\.\s*makeText\s*\([^,]+,\s*' + literal, dotAll: true),
      RegExp(r'\b(?:contentDescription|accessibilityPaneTitle)\s*=\s*' + literal),
      RegExp(r'\b(?:TextView|Button|TextInputLayout)\s*\([^)]*?\b(?:text|hint|contentDescription)\s*=\s*' + literal, dotAll: true),
    ];
    final violations = <String>[];
    for (final file in files) {
      final source = file.readAsStringSync()
          .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
          .split('\n')
          .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
          .join('\n');
      for (final sink in sinks) {
        for (final match in sink.allMatches(source)) {
          final value = match.group(1)!;
          if (!cjk.hasMatch(value)) continue;
          final line = source.substring(0, match.start).split('\n').length;
          violations.add(file.path + ':' + line.toString() + ': ' + value);
        }
      }
    }
    expect(
      violations,
      isEmpty,
      reason: 'Native Android UI contains untranslated Chinese literals:\n' +
          violations.take(60).join('\n'),
    );
  });
  test('Android notification UI strings are Russian and contain no missing-translation fallback', () {
    final nativeRoot = Directory('android/app/src/main/kotlin');
    expect(nativeRoot.existsSync(), isTrue,
        reason: 'Android native source directory must be present for this audit');
    final files = nativeRoot
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.kt'));
    final cjk = RegExp(r'[\u3400-\u9fff]');
    final uiCalls = RegExp(
      r'\.setContent(?:Title|Text)\s*\(\s*"((?:\\.|[^"\\])*)"',
    );
    final violations = <String>[];
    for (final file in files) {
      final source = file.readAsStringSync();
      if (source.contains('Перевод отсутствует')) {
        violations.add('${file.path}: contains missing-translation fallback');
      }
      for (final match in uiCalls.allMatches(source)) {
        final value = match.group(1)!;
        if (cjk.hasMatch(value)) {
          violations.add('${file.path}: untranslated notification text: $value');
        }
      }
    }
    expect(violations, isEmpty,
        reason: 'Native notification localization issues:\n${violations.join('\n')}');
    final bridge = File('lib/services/agent_bridge.dart').readAsStringSync();
    expect(bridge, contains("return 'Откройте Heracles, чтобы ответить на вопрос модели.';"));
    expect(bridge, contains("return 'Откройте Heracles, чтобы проверить запрос и подтвердить или отклонить действие.';"));
    expect(bridge, isNot(contains(r"return '$clipped")));

    final buildProgress = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/BuildTaskProgress.kt',
    ).readAsStringSync();
    expect(buildProgress, contains('val safeTitle = if (title.any')); 
    expect(buildProgress, contains('val safeText = if (text.any'));
    expect(buildProgress, contains('Выполняется этап сборки…'));
    expect(buildProgress, isNot(contains('AgentBuildService.progress(context, text)')));

    final backgroundChat = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentChatService.kt',
    ).readAsStringSync();
    expect(backgroundChat, contains('"step" -> "Выполняется очередной шаг задачи"'));
    expect(backgroundChat, isNot(contains(r'"step" -> "Выполняется шаг $step"')));

  });

  test('provider and integration credential field labels are Russian', () {
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    final onboarding = File('lib/screens/onboarding_wizard.dart').readAsStringSync();
    final voice = File('lib/screens/voice_settings_screen.dart').readAsStringSync();
    final robots = File('lib/screens/robot_access_screen.dart').readAsStringSync();
    final mcp = File('lib/screens/mcp_screen.dart').readAsStringSync();

    for (final source in <String>[settings, onboarding]) {
      expect(source, contains("label: 'Базовый URL'"));
      expect(source, contains("label: 'API-ключ'"));
      expect(source, isNot(contains("label: 'Base URL'")));
      expect(source, isNot(contains("label: 'API Key'")));
    }
    for (final source in <String>[onboarding, voice]) {
      expect(source, contains("label: 'Ключ API DashScope'"));
      expect(source, contains("hint: 'Ключ доступа / токен'"));
      expect(source, isNot(contains("hint: 'Access Key / Token'")));
      expect(source, contains("label: 'ID приложения'"));
      expect(source, contains("label: 'Токен доступа'"));
      expect(source, contains("label: 'ID ресурса'"));
      expect(source, isNot(contains("label: 'DashScope API Key'")));
      expect(source, isNot(contains("label: 'Access Token'")));
    }
    for (final label in <String>[
      "label: 'Секрет приложения'",
      "label: 'Секрет клиента'",
      "label: 'Токен бота'",
    ]) {
      expect(robots, contains(label), reason: label);
    }
    expect(robots, isNot(contains("label: 'App Secret'")));
    expect(robots, isNot(contains("label: 'ClientSecret'")));
    expect(robots, isNot(contains("label: 'Bot Token'")));
    expect(mcp, contains("label: 'Команда (stdio)'"));
    expect(mcp, contains("label: 'URL (HTTP)'"));
    expect(mcp, isNot(contains("label: 'command（stdio）'")));
    expect(mcp, isNot(contains("label: 'url（http）'")));
  });

}), ''))
          .join('\\n');
      for (final sink in sinks) {
        for (final match in sink.allMatches(source)) {
          final value = match.group(1)!;
          if (!cjk.hasMatch(value)) continue;
          final line = source.substring(0, match.start).split('\\n').length;
          violations.add('${file.path}:$line: $value');
        }
      }
    }
    expect(
      violations,
      isEmpty,
      reason: 'Native Android UI contains untranslated Chinese literals:\\n${violations.take(60).join('\\n')}',
    );
  });

  test('Android notification UI strings are Russian and contain no missing-translation fallback', () {
    final nativeRoot = Directory('android/app/src/main/kotlin');
    expect(nativeRoot.existsSync(), isTrue,
        reason: 'Android native source directory must be present for this audit');
    final files = nativeRoot
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.kt'));
    final cjk = RegExp(r'[\u3400-\u9fff]');
    final uiCalls = RegExp(
      r'\.setContent(?:Title|Text)\s*\(\s*"((?:\\.|[^"\\])*)"',
    );
    final violations = <String>[];
    for (final file in files) {
      final source = file.readAsStringSync();
      if (source.contains('Перевод отсутствует')) {
        violations.add('${file.path}: contains missing-translation fallback');
      }
      for (final match in uiCalls.allMatches(source)) {
        final value = match.group(1)!;
        if (cjk.hasMatch(value)) {
          violations.add('${file.path}: untranslated notification text: $value');
        }
      }
    }
    expect(violations, isEmpty,
        reason: 'Native notification localization issues:\n${violations.join('\n')}');
    final bridge = File('lib/services/agent_bridge.dart').readAsStringSync();
    expect(bridge, contains("return 'Откройте Heracles, чтобы ответить на вопрос модели.';"));
    expect(bridge, contains("return 'Откройте Heracles, чтобы проверить запрос и подтвердить или отклонить действие.';"));
    expect(bridge, isNot(contains(r"return '$clipped")));

    final buildProgress = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/BuildTaskProgress.kt',
    ).readAsStringSync();
    expect(buildProgress, contains('val safeTitle = if (title.any')); 
    expect(buildProgress, contains('val safeText = if (text.any'));
    expect(buildProgress, contains('Выполняется этап сборки…'));
    expect(buildProgress, isNot(contains('AgentBuildService.progress(context, text)')));

    final backgroundChat = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentChatService.kt',
    ).readAsStringSync();
    expect(backgroundChat, contains('"step" -> "Выполняется очередной шаг задачи"'));
    expect(backgroundChat, isNot(contains(r'"step" -> "Выполняется шаг $step"')));

  });

  test('provider and integration credential field labels are Russian', () {
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    final onboarding = File('lib/screens/onboarding_wizard.dart').readAsStringSync();
    final voice = File('lib/screens/voice_settings_screen.dart').readAsStringSync();
    final robots = File('lib/screens/robot_access_screen.dart').readAsStringSync();
    final mcp = File('lib/screens/mcp_screen.dart').readAsStringSync();

    for (final source in <String>[settings, onboarding]) {
      expect(source, contains("label: 'Базовый URL'"));
      expect(source, contains("label: 'API-ключ'"));
      expect(source, isNot(contains("label: 'Base URL'")));
      expect(source, isNot(contains("label: 'API Key'")));
    }
    for (final source in <String>[onboarding, voice]) {
      expect(source, contains("label: 'Ключ API DashScope'"));
      expect(source, contains("hint: 'Ключ доступа / токен'"));
      expect(source, isNot(contains("hint: 'Access Key / Token'")));
      expect(source, contains("label: 'ID приложения'"));
      expect(source, contains("label: 'Токен доступа'"));
      expect(source, contains("label: 'ID ресурса'"));
      expect(source, isNot(contains("label: 'DashScope API Key'")));
      expect(source, isNot(contains("label: 'Access Token'")));
    }
    for (final label in <String>[
      "label: 'Секрет приложения'",
      "label: 'Секрет клиента'",
      "label: 'Токен бота'",
    ]) {
      expect(robots, contains(label), reason: label);
    }
    expect(robots, isNot(contains("label: 'App Secret'")));
    expect(robots, isNot(contains("label: 'ClientSecret'")));
    expect(robots, isNot(contains("label: 'Bot Token'")));
    expect(mcp, contains("label: 'Команда (stdio)'"));
    expect(mcp, contains("label: 'URL (HTTP)'"));
    expect(mcp, isNot(contains("label: 'command（stdio）'")));
    expect(mcp, isNot(contains("label: 'url（http）'")));
  });

})) continue;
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

  test('dynamic service messages are translated before reaching the UI', () {
    setAppLocale('ru');
    expect(trUserMessage('没有选择任何文件'), 'Файлы не выбраны');
    expect(
      trUserMessage('金额不能小于 0'),
      'Значение не может быть меньше 0',
    );
    expect(trUserMessage('已恢复偏好设置'), 'Настройки предпочтений восстановлены');
    expect(
      trUserMessage('已恢复 3 个模型配置与偏好设置'),
      'Восстановлены настройки моделей и предпочтения: 3',
    );
    expect(
      trUserMessage('已装上「PDF export」'),
      'Навык «PDF export» установлен',
    );
    expect(
      trUserMessage('解析备份失败：invalid JSON'),
      'Не удалось разобрать резервную копию: Сообщение недоступно на русском языке',
    );
    expect(
      trUserMessage('写入技能目录失败（permission denied）'),
      'Не удалось записать в каталог навыков: Сообщение недоступно на русском языке',
    );
    expect(
      trUserMessage('Operation failed'),
      'Сообщение недоступно на русском языке',
    );
    expect(
      trUserMessage('SocketException: Connection reset'),
      'Сообщение недоступно на русском языке',
    );
    expect(
      trUserMessage('Операция завершилась успешно'),
      'Операция завершилась успешно',
    );
    expect(
      trUserMessage('Ошибка: SocketException: Connection reset'),
      'Сообщение недоступно на русском языке',
    );
    expect(
      trUserMessage('Сбой при запуске: invalid configuration'),
      'Сообщение недоступно на русском языке',
    );
  });

  test('voice and skill screens localize dynamic service errors at UI sinks', () {
    final voiceSettings = File('lib/screens/voice_settings_screen.dart')
        .readAsStringSync();
    for (final sink in <String>[
      'trUserMessage(error)',
      'trUserMessage(state.error!)',
      'trUserMessage(_voice.prepareError!)',
      'trUserMessage(result.failures.first)',
      "trUserMessage(result.message ?? tr('未知原因'))",
    ]) {
      expect(voiceSettings, contains(sink), reason: sink);
    }
    final skillsScreen = File('lib/screens/skills_screen.dart')
        .readAsStringSync();
    final settingsScreen = File('lib/screens/settings_screen.dart')
        .readAsStringSync();
    for (final sink in <String>[
      'FriendlyError.format(r.error ?? tr(\'没能打开系统授权界面\')).message',
      '_shizukuMsg = trUserMessage(r.message);',
      'trUserMessage(budget?.message ?? \'Ожидает подключения серверной части B1\')',
      'trUserMessage(snap.message ?? tr(\'暂不可用\'))',
      'trUserMessage(e.message)',
      r"trUserMessage('$e')",
      'trUserMessage(err)',
      'FriendlyError.format(r.error ?? \'Не удалось очистить\').message',
      'trUserMessage(snap.message!)',
      'FriendlyError.format(r.error ?? tr(\'保存失败\')).message',
      'FriendlyError.format(res.error ?? tr(\'分享失败\')).message',
    ]) {
      expect(settingsScreen, contains(sink), reason: sink);
    }
    for (final sink in <String>[
      'FriendlyError.format(e.toString()).message',
      'FriendlyError.format(r.error ?? tr(\'未知原因\')).message',
      'FriendlyError.format(snap.error ?? tr(\'未知原因\')).message',
      'trUserMessage(e)',
    ]) {
      expect(skillsScreen, contains(sink), reason: sink);
    }
  });

  test('feature screens localize dynamic backend errors before display', () {
    final expectedSinks = <String, List<String>>{
      'lib/screens/agent_files_screen.dart': [
        r"tr('读取失败：{error}', args: {'error': trUserMessage(error!)})",
        r"tr('出错了：{error}', args: {'error': trUserMessage(_error!)})",
      ],
      'lib/background/agent_background_entry.dart': [
        r"error: 'Ошибка фонового выполнения: ${FriendlyError.format(e.toString()).message}'",
      ],
      'lib/services/automation_runner.dart': [
        r"FriendlyError.format(out.error ?? 'Выполнение не удалось (исполнитель не указал причину)').message",
        r"FriendlyError.format(e.toString()).message",
        r"Не удалось сохранить список задач автоматизации: ${FriendlyError.format(e.toString()).message}",
      ],
      'lib/screens/automation_screen.dart': [
        r"args: {'error': FriendlyError.format(e.toString()).message}",
        r"tr('失败：{error}', args: {'error': trUserMessage(err)})",
      ],
      'lib/screens/chat_screen.dart': [
        r"FriendlyError.format(res.error ?? tr('同步失败')).message",
        r"showIosToast(context, FriendlyError.format(notice).message);",
      ],
      'lib/screens/onboarding_wizard.dart': [
        r"_voiceMsg = r.ok ? tr('语音模型已就绪') : trUserMessage(r.message ?? '语音模型初始化失败')",
        r"trUserMessage('$e')",
      ],
      'lib/screens/sandbox_screen.dart': [
        r"args: {'error': trUserMessage(st.termuxError)}",
        r"tr('失败：{error}', args: {'error': trUserMessage(r.message)})",
        r"trUserMessage(f.reason)",
        r"trUserMessage(r.message)",
      ],
      'lib/screens/jev_settings_screen.dart': [
        r"trUserMessage(reason)",
        r"trUserMessage(r.failureMessage ?? tr('本地前置检查未通过'))",
        r"trUserMessage(transport)",
        r"_modelsError = trUserMessage(e.message)",
      ],
      'lib/screens/group_chat_screen.dart': [
        r"showHToast(context, trUserMessage(m));",
      ],
      'lib/screens/robot_access_screen.dart': [
        r"r.ok ? tr('已发送') : FriendlyError.format(trUserMessage(r.message)).message",
        r"r.ok ? tr('连接成功') : FriendlyError.format(trUserMessage(r.message)).message",
      ],
      'lib/screens/wireless_adb_screen.dart': [
        r"FriendlyError.format(r.error.isEmpty ? tr('打不开系统设置页') : r.error).message",
        r"FriendlyError.format(r.error.isEmpty ? tr('没能发出配对通知') : r.error).message",
      ],
      'lib/screens/search_settings_screen.dart': [
        r"_saveMessage = r.ok ? tr('已保存') : trUserMessage(r.message)",
        r"FriendlyError.format(trUserMessage(e.toString())).message",
        r"FriendlyError.format(e.toString()).message",
      ],
      'lib/screens/mcp_screen.dart': [
        r"FriendlyError.format(r.error ?? tr('保存失败')).message",
        r"FriendlyError.format(r.error ?? tr('删除失败')).message",
      ],
    };
    for (final entry in expectedSinks.entries) {
      final source = File(entry.key).readAsStringSync();
      for (final sink in entry.value) {
        expect(source, contains(sink), reason: '${entry.key}: $sink');
      }
    }
  });

  test('visible UI sinks do not contain raw Chinese literals', () {
    // Scan every Dart source file under lib: visible strings can be rendered
    // by feature modules, dialogs, services, and shared components outside the
    // screens/widgets directories. The sink patterns below remain intentionally
    // narrow to avoid treating arbitrary Chinese data/comments as visible UI.
    final roots = <Directory>[Directory('lib')];
    final cjk = RegExp(r'[\u3400-\u9fff]');
    final literal = r"'((?:\\.|[^'\\])*)'";
    // CJK inside a Dart interpolation expression is not literal UI copy.
    // Expressions such as tr("临时团队") already resolve through the Russian
    // dictionary. Remove interpolations with a linear brace scan so nested
    // expressions cannot trigger regex backtracking.
    final sinks = <RegExp>[
      RegExp(r"\b(?:Text|SelectableText)\s*\(\s*(?:const\s*)?" + literal),
      RegExp(r"\bTextSpan\s*\([^)]*?\btext\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bTooltip\s*\([^)]*?\bmessage\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bInputDecoration\s*\([^)]*?\b(?:labelText|hintText|helperText|errorText)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      // Custom design-system fields do not pass through InputDecoration or Text.
      // Scan their string-valued labels/hints directly so future UI copy cannot
      // bypass the localization wrapper just because it uses a shared widget.
      RegExp(r"\bHTextField\s*\([^)]*?\b(?:label|hint)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bHDropdown\s*\([^)]*?\b(?:label|hint)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:_SectionLabel|SectionLabel|_groupLabel|groupLabel)\s*\(\s*(?:const\s*)?" + literal),
      RegExp(r"\b(?:CupertinoActionSheetAction|PopupMenuItem|DropdownMenuItem|MenuItemButton|MenuItem|NavigationRailDestination|FilterChip|ChoiceChip|ActionChip|InputChip)\s*\([^)]*?\b(?:label|text)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:showCupertinoModalPopup|showCupertinoDialog)\s*\([^)]*?\b(?:title|message)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:HOption|HOptionItem|HSegmentedOption|HMenuItem|HActionItem)\s*\([^)]*?\b(?:label|title|subtitle|hint)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:SnackBar|MaterialBanner|ScaffoldMessenger)\s*\([^)]*?\b(?:content|message)\s*:\s*(?:const\s*)?Text\s*\(\s*(?:const\s*)?" + literal, dotAll: true),
      // Shared settings widgets accept plain String values and render their own Text
      // internally, so the Text() sink above cannot see untranslated call-site literals.
      RegExp(r"\bSettingsSectionLabel\s*\(\s*(?:const\s*)?" + literal),
      RegExp(r"\bSettingsPill\s*\(\s*(?:const\s*)?" + literal),
      RegExp(r"\b(?:SettingsCard|SettingsRow)\s*\([^)]*?\b(?:title|subtitle)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bSettingsThemeCard\s*\([^)]*?\b(?:label|description)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      // Shared option/approval cards also own their text rendering.
      RegExp(r"\b(?:HRadioOptionCard|HCheckOptionCard|HOptionCard|BwOptionCard)\s*\([^)]*?\b(?:title|subtitle)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bBwActionCard\s*\([^)]*?\b(?:label|subtitle)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bSemantics\s*\([^)]*?\blabel\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:HButton|Button|TextButton|ElevatedButton|OutlinedButton|BottomNavigationBarItem|NavigationDestination|Tab)\s*\([^)]*?\blabel\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:AppBar|HAppBar|AlertDialog|CupertinoAlertDialog|SimpleDialog)\s*\([^)]*?\btitle\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      // Material list rows and selection controls render labels outside Text constructors.
      RegExp(r"\b(?:ListTile|ExpansionTile|CheckboxListTile|SwitchListTile|RadioListTile)\s*\([^)]*?\b(?:title|subtitle)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:PopupMenuItem|DropdownMenuItem|MenuItemButton|NavigationRailDestination)\s*\([^)]*?\b(?:child|label)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:ChoiceChip|FilterChip|InputChip|ActionChip|Chip|HChip)\s*\([^)]*?\b(?:label|tooltip|avatarLabel)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:HSectionHeader|HSectionTitle|HEmptyState|HStatusBadge)\s*\([^)]*?\b(?:title|subtitle|label|message)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:showIosToast|showHToast)\s*\([^,]+,\s*" + literal),
      // Additional Material/Cupertino presentation sinks used by dialogs and
      // transient status UI. Keep these direct-literal patterns narrow: a
      // translated `tr(...)` call must not be mistaken for a raw string.
      RegExp(r"\bSnackBar\s*\([^)]*?\bcontent\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bMaterialBanner\s*\([^)]*?\bcontent\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:CupertinoButton|CupertinoDialogAction)\s*\([^)]*?\b(?:child|text)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:DrawerHeader|AboutListTile)\s*\([^)]*?\b(?:child|applicationName)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:TextFormField|FormField)\s*\([^)]*?\b(?:labelText|hintText|errorText|helperText)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:HIconButton|HActionButton|HMenuItem|HListTile|HNavigationItem)\s*\([^)]*?\b(?:label|title|subtitle|tooltip|hint)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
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
              bypassed.add(file.path + ':' + line.toString() + ': ' + literalText);
            }
          }
        }
      }
    }

    expect(
      bypassed,
      isEmpty,
      reason: 'Wrap raw Chinese UI literals in tr() or add a reviewed exception:\n'
          + bypassed.take(60).join('\n'),
    );
  });

  test('provider test results and model catalog hints use Russian translations', () {
    setAppLocale('ru');
    expect(
      tr('上下文窗口，如 1M / 128K / 131072（默认 {placeholder}）',
          args: {'placeholder': 'Авто'}),
      'Контекстное окно, например 1M / 128K / 131072 (по умолчанию Авто)',
    );
    expect(
      tr('最大输出，如 32K / 32768（默认 {placeholder}）',
          args: {'placeholder': '16384'}),
      'Максимальный вывод, например 32K / 32768 (по умолчанию 16384)',
    );
    final providerTest = File('lib/widgets/provider_test_button.dart')
        .readAsStringSync();
    for (final sink in <String>[
      "tr('先填 Base URL 和模型名')",
      "tr('✅ 连接成功，模型回：{echo}', args: {",
      "tr('❌ API Key 不对或无权限（{status}）', args: {'status': res.statusCode})",
      "tr('❌ 路径不对（404）—— 请检查 Base URL 与协议类型')",
      "tr('❌ HTTP {status}：{snippet}', args: {'status': res.statusCode, 'snippet': FriendlyError.format(snippet).message})",
      "tr('TLS 握手被中断（若开着 VPN/代理，建议切节点或给该域名直连后重试）')",
      "tr('❌ 连不上：{hint}', args: {'hint': hint})",
    ]) {
      expect(providerTest, contains(sink), reason: sink);
    }
    final modelCatalog = File('lib/widgets/model_catalog_row.dart')
        .readAsStringSync();
    expect(modelCatalog, contains("tr('上下文窗口，如 1M / 128K / 131072（默认 {placeholder}）'"));
    expect(modelCatalog, contains("tr('最大输出，如 32K / 32768（默认 {placeholder}）'"));
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    expect(settings, contains("name: 'Qwen'"));
    expect(settings, contains("name: 'Zhipu AI'"));
    expect(settings, isNot(contains('通义千问')));
    expect(settings, isNot(contains('智谱')));
  });

  test('critical agent and background user-facing copy stays Russian', () {
    final localAgent = File('lib/services/local_agent.dart')
        .readAsStringSync()
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    final background = File('lib/background/agent_background_entry.dart')
        .readAsStringSync()
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    final forbidden = <String>[
      '请默认使用简体中文回复用户',
      '我先看看工作区里有什么',
      '工具调用预算已用',
      '模型 \$from 失败，已自动切换到',
      '后台保护未能启动',
      '这个任务上次在',
      '没有可用的模型配置（请先设置 API Key 与模型）',
    ];
    for (final phrase in forbidden) {
      expect(localAgent.contains(phrase), isFalse, reason: phrase);
      expect(background.contains(phrase), isFalse, reason: phrase);
    }
    expect(localAgent, contains('По умолчанию отвечай пользователю на русском языке'));
    expect(localAgent, contains('Сначала посмотрю, что находится в рабочей области'));
    expect(localAgent, contains('Использовано вызовов инструментов'));
    expect(background, contains('【Продолжение задачи】'));
    expect(background, contains('Нет доступной конфигурации модели'));
  });


  test('settings and decision model labels are Russian', () {
    final settings = File('lib/models/settings.dart').readAsStringSync();
    final jev = File('lib/models/jev.dart').readAsStringSync();
    final userFacingLabels = <String>[
      'Ручное подтверждение', 'Автоматически в рабочей области', 'Полный доступ',
      'Китайский', 'Английский', 'Светлая', 'Тёмная', 'Чёрно-белая',
      'Мягкая дымка', 'Северное сияние', 'Краткий', 'Стандартный',
      'Подробный', 'Отправить в очередь', 'Прервать и отправить',
      'Низкий', 'Высокий', 'Максимальный', 'Спрашивать каждый раз',
      'Всегда без подтверждения',
    ];
    for (final label in userFacingLabels) {
      expect(settings.contains(label), isTrue, reason: label);
    }
    expect(jev, contains("'Облако'"));
    expect(jev, contains("'Локальная 0,8B'"));
    expect(jev, contains("'Локальная 2B'"));
    expect(jev, contains('Обоснование из рассуждения модели решений'));
    expect(settings.contains("manual('手动审批'"), isFalse);
    expect(jev.contains("JevSource.cloud => '云端'"), isFalse);
  });

  test('user-visible local-agent summaries use Russian copy', () {
    final source = File('lib/services/local_agent.dart').readAsStringSync();
    for (final phrase in <String>[
      '任务被用户取消',
      '已用 \$tokensSpent / \$tokenLimit token',
      '连续 \$noProgressStreak 轮没有进展',
      '审批超时未决定，按拒绝处理',
      'Android 后台运行时限已到，任务已暂停。',
    ]) {
      expect(source.contains(phrase), isFalse, reason: phrase);
    }
    expect(source, contains('Задача отменена пользователем'));
    expect(source, contains('Использовано токенов: \$tokensSpent'));
    expect(source, contains('Истёк срок подтверждения; действие отклонено'));
  });


  test('attachment and automation service messages are Russian', () {
    final attachment = File('lib/services/attachment_text.dart').readAsStringSync();
    final automation = File('lib/services/automation_runner.dart').readAsStringSync();
    for (final phrase in <String>[
      '没有发送：本轮附件总量已达上限',
      '是空文件，没有发送',
      '无法直接读取内容',
      '没有可提取的文字',
      '写入任务清单失败',
      '任务不存在（可能已被删除）',
      '同一任务正在执行，本次跳过',
      '执行时异常：',
    ]) {
      expect(attachment.contains(phrase), isFalse, reason: phrase);
      expect(automation.contains(phrase), isFalse, reason: phrase);
    }
    expect(attachment, contains('достигнут лимит вложений'));
    expect(attachment, contains('Не удалось прочитать вложение'));
    expect(automation, contains('Задача отключена и не будет выполнена'));
    expect(automation, contains('Исключение во время выполнения'));
  });

  test('settings, goal, sub-agent and bot service copy stays Russian', () {
    final settings = File('lib/services/device_settings_capability.dart').readAsStringSync();
    final goals = File('lib/services/goal_service.dart').readAsStringSync();
    final subAgents = File('lib/services/sub_agent_controller.dart').readAsStringSync();
    final bots = File('lib/services/bot_service.dart').readAsStringSync();
    for (final phrase in <String>[
      '当前运行环境没有挂载实时设置控制器',
      '已将外观切换为',
      '轮次预算用尽，等你决定',
      '面向用户的解释、步骤、判据、证据和阻塞原因必须用俄语',
      '子代理服务未就绪',
      '请启用子代理并切换回原模型后恢复',
      '早上好，Heracles 在线待命中',
      '请先在 Heracles 设置中配置可用的模型与 API Key',
      '该操作需要你确认后才能继续',
    ]) {
      expect(settings.contains(phrase), isFalse, reason: phrase);
      expect(goals.contains(phrase), isFalse, reason: phrase);
      expect(subAgents.contains(phrase), isFalse, reason: phrase);
      expect(bots.contains(phrase), isFalse, reason: phrase);
    }
    expect(settings, contains('В текущем окружении не подключён контроллер настроек'));
    expect(goals, contains('Все объяснения для пользователя'));
    expect(subAgents, contains('Сервис дочерних агентов не готов'));
    expect(bots, contains('Доброе утро! Heracles на связи.'));
  });

  test('long session paging notices are localized in Russian', () {
    setAppLocale('ru');
    expect(
      tr(
        '（会话记录超过通道 1MB 上限：仅为省内存加载了最近 {count} 条；更早的消息仍在磁盘上，可继续加载。）',
        args: {'count': 200},
      ),
      'Показаны последние 200 записей истории, чтобы снизить расход памяти. Более ранние сообщения сохранены на диске и доступны для загрузки.',
    );
    expect(
      tr('（通道不支持尾部读取且记录超过 1MB：当前显示的是前 1MB 的末尾，**最新消息可能未显示**；请升级 App。）'),
      contains('последние сообщения могли не отобразиться'),
    );
    expect(
      tr('通道不支持尾部读取（旧宿主），且会话超过通道 1MB 上限：当前只拿到前 1MB，**最新消息可能未显示**。请升级 App 后重新打开会话。'),
      contains('последние сообщения могли не отобразиться'),
    );
    expect(
      tr(
        '通道不支持尾部读取（旧宿主）：仅为省内存加载了最近 {count} 条；更早的消息仍在磁盘上。',
        args: {'count': 200},
      ),
      contains('Загружены последние 200 записей'),
    );
    expect(
      tr(
        '（通道不支持尾部读取（旧宿主）：仅为省内存加载了最近 {count} 条；更早的消息仍在磁盘上。）',
        args: {'count': 200},
      ),
      contains('последние 200 записей'),
    );
  });

  test('skill installer outcomes and voice download notes stay Russian', () {
    setAppLocale('ru');
    expect(
      trUserMessage('拿不到技能目录（宿主未返回全局技能路径）'),
      'Не удалось получить каталог навыков: хост не вернул глобальный путь.',
    );
    expect(trUserMessage('一个文件都没读出来'), 'Не удалось прочитать ни одного файла.');
    expect(trUserMessage('没有可安装的技能文件'), 'Нет файлов навыка для установки.');
    expect(trUserMessage('认不出这是技能包'), 'Не удалось распознать пакет навыка.');

    final voice = File('lib/services/voice_service.dart').readAsStringSync()
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    expect(voice, contains(r"note: '${tr('正在下载')} ${f.name}',"));
    expect(voice, isNot(contains(r"note: '正在下载 ${f.name}',")));
  });

  test('terminal and file-preview user-facing messages are Russian', () {
    setAppLocale('ru');
    final terminal = File('lib/widgets/terminal_sheet.dart').readAsStringSync();
    final htmlPreview = File('lib/widgets/html_preview_view.dart').readAsStringSync();
    final filePreview = File('lib/widgets/file_preview_body.dart').readAsStringSync();

    for (final phrase in <String>[
      '内置终端命令：',
      '清屏',
      '恢复默认配色',
      '已切换配色：',
      '无效色号：',
      "name: '默认'",
      "name: '琥珀'",
      "name: '极简白'",
    ]) {
      expect(terminal.contains(phrase), isFalse, reason: phrase);
    }
    expect(terminal, contains('Встроенные команды терминала:'));
    expect(terminal, contains('Палитра изменена:'));
    expect(htmlPreview, contains("stripped.isEmpty ? tr('（空 HTML 页面）')"));
    expect(
      tr('已显示前 {shown} 页（共 {total} 页）', args: {'shown': 2, 'total': 8}),
      'Показаны первые 2 стр. из 8',
    );
    expect(tr('已保存：{name}', args: {'name': 'report.pdf'}), 'Сохранено: report.pdf');
    expect(trUserMessage('文件路径为空'), 'Путь к файлу не указан');
    expect(
      trUserMessage('复杂版式文件暂不支持原排版导出 PDF，可直接分享原文件'),
      'Экспорт PDF с сохранением сложной вёрстки пока не поддерживается. Можно поделиться исходным файлом.',
    );
    expect(trUserMessage('当前文件类型不支持按文本导出 PDF，可直接分享原文件'),
        'Этот тип файла нельзя экспортировать в PDF как текст. Можно поделиться исходным файлом.');
    expect(trUserMessage('分享失败'), 'Не удалось поделиться файлом');
    expect(trUserMessage('当前文件不支持导出 PDF'), 'Экспорт PDF для этого файла не поддерживается');
    expect(trUserMessage('生成 PDF 失败'), 'Не удалось создать PDF');
    expect(trUserMessage('保存 PDF 失败'), 'Не удалось сохранить PDF');
    expect(filePreview, contains("tr('已显示前 {shown} 页（共 {total} 页）'"));
    expect(filePreview, contains("tr('已保存：{name}'"));
  });


  test('device extension and browser capability responses are Russian', () {
    final extensions =
        File('lib/services/device_extra_capabilities.dart').readAsStringSync();
    final browser =
        File('lib/services/device_browser_capability.dart').readAsStringSync();
    for (final phrase in <String>[
      '读取剪贴板失败',
      '写入剪贴板失败',
      '当前没有已安装的技能',
      '当前没有已连接的 MCP 服务器',
      '内置浏览器尚未打开',
      '当前没有捕获到 JS 控制台错误日志',
    ]) {
      expect(extensions.contains(phrase) || browser.contains(phrase), isFalse,
          reason: phrase);
    }
    for (final phrase in <String>[
      'Не удалось прочитать буфер обмена',
      'Буфер обмена обновлён',
      'Установленные навыки отсутствуют',
      'Нет подключённых MCP-серверов',
    ]) {
      expect(extensions, contains(phrase), reason: phrase);
    }
    expect(browser, contains('Встроенный браузер не открыт'));
    expect(browser, contains('Ошибок консоли JavaScript пока нет'));
  });


  test('meeting participant failures use friendly Russian formatting', () {
    final source = File('lib/meeting/workspace.dart').readAsStringSync();
    expect(source, contains('FriendlyError.format(s["failed"][m.id].toString()).message'));
    expect(source, isNot(contains(': s["failed"][m.id] ??')));
  });

  test('meeting organization validation errors use friendly Russian formatting', () {
    final source = File('lib/meeting/organization.dart').readAsStringSync();
    expect(source, contains('FriendlyError.format(error.message.toString()).message'));
    expect(source, isNot(contains('tr(error.message)')));
  });

  test('decision and workspace file errors are formatted before display', () {
    final decision = File('lib/widgets/decision_panel.dart').readAsStringSync();
    expect(decision, contains('FriendlyError.format(jev.lastError!).message'));
    final workspace = File('lib/widgets/workspace_files_sheet.dart').readAsStringSync();
    expect(workspace, contains('FriendlyError.format(err).message'));
  });

  test('chat-plus, GitHub clone and cron errors use the shared Russian formatter', () {
    final githubConnect = File('lib/widgets/github_connect_sheet.dart').readAsStringSync();
    expect(githubConnect, contains('FriendlyError.format(r.reason).message'));
    expect(githubConnect, contains('FriendlyError.format((result as GitHubAuthFailure).reason).message'));
    expect(githubConnect, isNot(contains('_error = (result as GitHubAuthFailure).reason;')));
    expect(githubConnect, isNot(contains('_error = r.reason;')));
    final plus = File('lib/widgets/chat_plus_sheet.dart').readAsStringSync();
    expect(plus, contains('FriendlyError.format(e.toString()).message'));
    expect(plus, contains('FriendlyError.format(snap.error!).message'));
    expect(plus, isNot(contains(r"_filesError = '$e';")));
    expect(plus, isNot(contains(r"_skillsError = '$e';")));
    expect(plus, isNot(contains(r"_mcpsError = '$e';")));
    final git = File('lib/widgets/github_repo_sheet.dart').readAsStringSync();
    expect(git, contains('FriendlyError.format(r.reason).message'));
    final automation = File('lib/widgets/automation_task_sheet.dart').readAsStringSync();
    expect(automation, contains('FriendlyError.format(e.message.toString()).message'));
  });

  test('remaining dynamic preview and automation failures are localized', () {
    final preview = File('lib/widgets/file_preview_body.dart').readAsStringSync();
    expect(preview, contains('FriendlyError.format(data.error!).message'));
    final wiring = File('lib/services/automation_wiring.dart').readAsStringSync();
    expect(wiring, contains('FriendlyError.format(reason).message'));
    final search = File('lib/screens/search_settings_screen.dart').readAsStringSync();
    expect(search, contains('FriendlyError.format(e.toString()).message'));
    expect(search, isNot(contains(r"FriendlyError.format(trUserMessage('$e')).message")));
  });

  test('critical service outputs contain no executable Chinese strings', () {
    final paths = <String>[
      'lib/services/agent_background_client.dart',
      'lib/services/attachment_text.dart',
      'lib/services/automation_schedule_math.dart',
      'lib/services/automation_wiring.dart',
      'lib/services/background_protection.dart',
      'lib/services/config_backup_service.dart',
      'lib/services/custom_mode_store.dart',
      'lib/services/device_extra_capabilities.dart',
      'lib/services/foreground_ticker.dart',
      'lib/services/group_chat_store.dart',
      'lib/services/history_rows_loader.dart',
      'lib/services/image_input.dart',
      'lib/services/jev_service.dart',
      'lib/services/run_request_compose.dart',
      'lib/services/search_config_service.dart',
      'lib/services/skill_installer.dart',
      'lib/services/streaming_buffer_store.dart',
      'lib/services/usage_math.dart',
      'lib/services/voice_cloud_asr.dart',
      'lib/services/voice_input.dart',
      'lib/services/voice_tts.dart',
    ];
    for (final path in paths) {
      final source = File(path)
          .readAsStringSync()
          .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
      final executable = source
          .split('\n')
          .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
          .join('\n');
      expect(
        RegExp(r'[\u3400-\u9fff]').hasMatch(executable),
        isFalse,
        reason: '$path contains untranslated executable Chinese text',
      );
    }
  });

  test('critical widget error and status outputs stay Russian', () {
    final codeEditor = File('lib/widgets/code_editor_view.dart').readAsStringSync();
    expect(codeEditor, contains('FriendlyError.format(raw['));
    expect(codeEditor, contains('Канал записи недоступен'));
    expect(codeEditor, isNot(contains("?? '保存失败'")));

    final preview = File('lib/widgets/file_preview_body.dart').readAsStringSync();
    expect(preview, contains('FriendlyError.format(e.toString()).message'));
    expect(preview, contains('Экспорт этого файла в PDF не поддерживается'));

    final toolCard = File('lib/widgets/v04_tool_card.dart').readAsStringSync();
    expect(toolCard, contains("_row(h, 'Результат'"));
    expect(toolCard, contains('FriendlyError.format(first.isEmpty ? r : first).message'));

    final subAgent = File('lib/widgets/subagent_card.dart').readAsStringSync();
    expect(subAgent, contains('Сводка недоступна на русском языке'));
    expect(subAgent, contains('_safeSubAgentSummary(item.summary)'));
  });

  test('open-source license metadata labels are Russian', () {
    final data = File('lib/data/open_source_licenses.dart').readAsStringSync();
    final metadata = data
        .split('\n')
        .where((line) => line.trimLeft().startsWith('origin:') || line.trimLeft().startsWith('note:'))
        .join('\n');
    expect(RegExp(r'[\u3400-\u9fff]').hasMatch(metadata), isFalse);
    expect(metadata, contains('Клиентская часть'));
    expect(metadata, contains('Транзитивная зависимость'));
    final generator = File('tool/generate_oss_licenses.py').readAsStringSync();
    expect(generator, contains("tags.append('Клиентская часть')"));
    expect(generator, contains("origin[dep] = 'Транзитивная зависимость'"));
  });

  test('approval and workbench visible labels are Russian', () {
    final approval = File('lib/widgets/bw_approval.dart').readAsStringSync();
    expect(approval, contains('Удалять и перемещать любые файлы'));
    expect(approval, contains('Запрос закрыт и считается отклонённым'));
    expect(approval, isNot(contains('tr(line)')));
    expect(approval, isNot(contains('tr(descriptions[mode]!)')));
    expect(approval, isNot(contains('tr(kApprovalDismissedToast)')));
    expect(approval, isNot(contains('· 直接删除、移动任意文件')));
    final pane = File('lib/widgets/workbench_pane.dart').readAsStringSync();
    expect(pane, contains("'Файлы'"));
    expect(pane, contains("'Браузер'"));
    expect(pane, contains("'Терминал'"));
    expect(pane, contains("'Команда'"));
    final step = File('lib/widgets/stream_step.dart').readAsStringSync();
    expect(step, contains("step.title == 'Вывод текущего раунда'"));
    expect(step, contains("step.title == '本轮输出'"));
  });

  test('first-run tutorial is Russian and native route labels stay compatible', () {
    final tutorial = File('lib/screens/tutorial_screen.dart').readAsStringSync();
    expect(tutorial, contains('Поручите задачу ассистенту'));
    expect(tutorial, contains('Ассистент может управлять телефоном'));
    expect(tutorial, isNot(contains('把任务交给它')));
    expect(tutorial, isNot(contains('也能直接操作手机')));
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    expect(settings, contains("(_diag['route'] as String?) == 'Нет'"));
    expect(settings, contains("(_diag['route'] as String?) == '无'"));
  });

  test('default workspace label is Russian and legacy display names migrate', () {
    final registry = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/WorkspaceRegistry.kt',
    ).readAsStringSync();
    expect(registry, contains('APP_WORKSPACE_NAME = "Рабочая область по умолчанию"'));
    expect(registry, contains('storedName == LEGACY_APP_WORKSPACE_NAME'));
    expect(registry, contains('LEGACY_APP_WORKSPACE_NAME = "默认工作区"'));
    final model = File('lib/models/workspace.dart').readAsStringSync();
    expect(model, contains("name == 'Рабочая область по умолчанию'"));
    expect(model, contains("name == '默认工作区'"));
    final bot = File('lib/services/bot_service.dart').readAsStringSync();
    expect(bot, contains("name == 'Рабочая область по умолчанию'"));
    expect(bot, contains("name == '默认工作区'"));
  });

  test('native workspace, shell and skill bridge messages are Russian', () {
    final paths = <String>[
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceFs.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShell.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DevicePermissionChecker.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShellManager.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/SkillsBridge.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/MemoryStore.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/MeetingService.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentBuildService.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentSummaryHistory.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/McpConfigBridge.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/ShizukuManager.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceHealth.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/WirelessPairingService.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/IslandOverlay.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/FileSharePdfBridge.kt',
    ];
    for (final path in paths) {
      final source = File(path)
          .readAsStringSync()
          .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
      final executable = source
          .split('\n')
          .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
          .join('\n');
      expect(
        RegExp(r'[\u3400-\u9fff]').hasMatch(executable),
        isFalse,
        reason: '$path still contains Chinese executable text',
      );
    }
    final deviceChannel = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceChannel.kt',
    ).readAsStringSync();
    expect(deviceChannel, contains('Heracles ждёт подтверждения действия.'));
    expect(deviceChannel, contains(r'Внутренняя ошибка канала устройства (${e.javaClass.simpleName})'));
    final deviceChannelUiFailures = deviceChannel
        .split('\n')
        .where((line) => line.contains('failure(') || line.contains('reply('))
        .join('\n');
    expect(deviceChannelUiFailures, isNot(contains(r'${e.message}')));
    final deviceShellErrorSource = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShell.kt',
    ).readAsStringSync();
    expect(deviceShellErrorSource, contains(r'${e.javaClass.simpleName}'));
    expect(deviceShellErrorSource, isNot(contains(r'${e.message}')));
    expect(deviceChannel, isNot(contains('模型在等你确认一个操作')));
    final folderPicker = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/FolderPickerBridge.kt',
    ).readAsStringSync();
    expect(folderPicker, contains('Heracles может читать и записывать только в настоящую папку рабочей области.'));
    expect(folderPicker, isNot(contains('请选择「内部存储」里的一个子文件夹')));
    final camera = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/CameraBridge.kt',
    ).readAsStringSync();
    expect(camera, contains('Не удалось открыть камеру. Проверьте разрешение'));
    expect(camera, isNot(contains('无法打开相机')));
    final agentChat = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentChatService.kt',
    ).readAsStringSync();
    final agentChatCode = agentChat
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    for (final oldMessage in <String>[
      '任务执行中',
      '正在处理…',
      '全部暂停',
      '任务完成',
      '任务失败：',
      '网络中断，等待重试…',
      '有操作需要你确认',
      '任务需要屏幕操作，等你解锁后继续',
    ]) {
      expect(agentChatCode, isNot(contains(oldMessage)), reason: oldMessage);
    }
    expect(agentChatCode, contains('Выполнение задачи'));
    expect(agentChatCode, contains(r'"step" -> "Выполняется очередной шаг задачи"'));
    expect(agentChatCode, contains(r'"failed" -> "Задача завершилась с ошибкой"'));
    expect(agentChatCode, contains(r'"network_wait" -> "Соединение потеряно; ожидание повтора…"'));
    expect(agentChatCode, isNot(contains(r'"failed" -> "Ошибка задачи: $msg"')));
    expect(agentChatCode, isNot(contains(r'"network_wait" -> if (msg.isNotEmpty()) msg')));
    expect(agentChatCode, contains('Задача завершена'));
    final deviceShell = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShell.kt',
    ).readAsStringSync();
    expect(deviceShell, contains('Команда отменена до запуска'));
    expect(deviceShell, isNot(contains('命令在启动前已取消')));
  });

  test('device capabilities has no executable Chinese UI/tool-result strings', () {
    final source = File('lib/services/device_capabilities.dart')
        .readAsStringSync()
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
    final executable = source
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    expect(
      RegExp(r'[\u3400-\u9fff]').hasMatch(executable),
      isFalse,
      reason: 'Executable device capability strings must be Russian; '
          'Chinese is allowed only in comments/documentation.',
    );
  });

  test('device capability responses use Russian wording', () {
    final source =
        File('lib/services/device_capabilities.dart').readAsStringSync();
    for (final phrase in <String>[
      '无障碍观察没有返回界面 XML。',
      '动作已执行。',
      '请把这条报给开发者',
      '读取二进制失败（通道未返回 bytes）',
      '当前环境不支持二进制读取（通道缺失）',
      '命令为空。',
      'Run 已取消，设备命令未启动。',
      '沙箱拒绝了这次执行',
      '搜索服务返回空结果（没有可用条目）。',
      'URL 里没有主机名',
      '文件不存在：',
      '命令**根本没有执行**',
      '宿主没有返回全局技能目录',
      '⚠️ 输出已截断',
      '手机接管通道失败（无错误详情）。',
      '设备通道返回了失败，但没有给出原因',
      r"'文件太大（${_formatSize(size)}，上限 '",
      '已发送通知',
      '发送通知失败（原因未知）',
      '当前环境不支持本地通知（通道缺失）',
      '已记入',
    ]) {
      expect(source, isNot(contains(phrase)), reason: phrase);
    }
    for (final phrase in <String>[
      'Средство наблюдения доступности не вернуло XML интерфейса.',
      'Действие выполнено.',
      'Ответ канала exec.run имеет неверный формат: отсутствует код завершения. Сообщите об этом разработчику.',
      'Не удалось прочитать двоичные данные',
      'Текущая среда не поддерживает чтение двоичных данных',
      'Команда не должна быть пустой.',
      'Запуск отменён: команда на устройстве не выполнялась.',
      'Песочница отклонила выполнение',
      'Поисковая служба вернула пустой результат.',
      'В URL отсутствует имя хоста',
      'Файл не найден:',
      'Удалено:',
      'Команда **вообще не запускалась**.',
      'Хост не вернул общий каталог навыков',
      '⚠️ Вывод обрезан:',
      'Не удалось управлять телефоном: канал не вернул подробности ошибки.',
      'Канал устройства сообщил об ошибке',
      'Файл слишком большой (',
      'Уведомление отправлено',
      'Не удалось отправить уведомление: причина неизвестна.',
      'Текущая среда не поддерживает локальные уведомления: канал недоступен.',
      'Сохранено в памяти',
    ]) {
      expect(source, contains(phrase), reason: phrase);
    }
  });


  test('chat screen sanitizes exception messages before Russian interpolation', () {
    final source = File('lib/screens/chat_screen.dart').readAsStringSync();
    expect(source, isNot(contains("args: {'error': e}")));
    expect(
      source.split("args: {'error': FriendlyError.format(e.toString()).message}").length - 1,
      6,
      reason: 'All six error interpolations across five catch blocks must translate dynamic exception text.',
    );
    expect(source, contains('String? _localizedToolResult(String? result, bool? ok)'));
    expect(source, contains("decoded['ok'] == false"));
    expect(source, contains("result: _localizedToolResult(e.result ?? 'Ошибка выполнения инструмента', e.ok)"));
  });

  test('tutorial page titles and body copy are direct Russian copy', () {
    expect(kTutorialPages, isNotEmpty);
    final source = File('lib/screens/tutorial_screen.dart').readAsStringSync();
    expect(source, contains('page.title,'));
    expect(source, contains('page.body,'));
    expect(source, isNot(contains('tr(page.title)')));
    expect(source, isNot(contains('tr(page.body)')));
    for (final page in kTutorialPages) {
      expect(
        RegExp(r'[\u0400-\u04ff]').hasMatch(page.title),
        isTrue,
        reason: 'Tutorial title must contain Russian text: ${page.title}',
      );
      expect(
        RegExp(r'[\u0400-\u04ff]').hasMatch(page.body),
        isTrue,
        reason: 'Tutorial body must contain Russian text: ${page.body}',
      );
      expect(RegExp(r'[\u3400-\u9fff]').hasMatch(page.title), isFalse);
      expect(RegExp(r'[\u3400-\u9fff]').hasMatch(page.body), isFalse);
    }
  });


  test('JEV server diagnostic messages are sanitized before Russian UI display', () {
    setAppLocale('ru');
    final source = File('lib/screens/jev_settings_screen.dart').readAsStringSync();
    expect(source, contains("trUserMessage(d.serverMessage ?? '—')"));
    expect(source, isNot(contains(r"message：${d.serverMessage")));
    expect(
      trUserMessage('未知的服务器错误内容'),
      'Операция не выполнена',
    );
    expect(RegExp(r'[\u3400-\u9fff]').hasMatch(
      trUserMessage('未知的服务器错误内容'),
    ), isFalse);
  });


  test('screens sanitize raw exceptions before displaying dynamic errors', () {
    final expected = <String, List<String>>{
      'lib/screens/mcp_screen.dart': [
        'FriendlyError.format(trUserMessage(e.toString())).message',
      ],
      'lib/screens/onboarding_wizard.dart': [
        r"FriendlyError.format(trUserMessage('$e')).message",
      ],
      'lib/screens/robot_access_screen.dart': [
        r"FriendlyError.format(trUserMessage('$e')).message",
      ],
      'lib/screens/search_settings_screen.dart': [
        'FriendlyError.format(e.toString()).message',
      ],
      'lib/screens/settings_screen.dart': [
        r"FriendlyError.format(trUserMessage('$e')).message",
      ],
      'lib/screens/jev_settings_screen.dart': [
        r"failureMessage: FriendlyError.format(e.toString()).message",
      ],
    };
    for (final entry in expected.entries) {
      final source = File(entry.key).readAsStringSync();
      for (final expression in entry.value) {
        expect(source, contains(expression),
            reason: '${entry.key} must sanitize dynamic exception output');
      }
    }
    final mcp = File('lib/screens/mcp_screen.dart').readAsStringSync();
    final onboarding = File('lib/screens/onboarding_wizard.dart').readAsStringSync();
    final robot = File('lib/screens/robot_access_screen.dart').readAsStringSync();
    final search = File('lib/screens/search_settings_screen.dart').readAsStringSync();
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    final jev = File('lib/screens/jev_settings_screen.dart').readAsStringSync();
    final voice = File('lib/screens/voice_settings_screen.dart').readAsStringSync();
    expect(mcp, isNot(contains('_error = e.toString();')));
    expect(onboarding, isNot(contains(r"_sandboxError = '$e';")));
    expect(robot, isNot(contains(r"_qrStatus = '$e';")));
    expect(search, isNot(contains('_readError = e.toString();')));
    expect(settings, isNot(contains(r"_memoryFileError = '$e';")));
    expect(settings, isNot(contains(r"MemoryScopeSnapshot.error('$e')")));
    expect(jev, isNot(contains(r"failureMessage: '$e'")));
    expect(onboarding, contains('FriendlyError.format(trUserMessage(st.termuxError)).message'));
    expect(robot, contains('FriendlyError.format(trUserMessage(r.message)).message'));
    expect(voice, contains('FriendlyError.format(trUserMessage(state.error!)).message'));
    expect(voice, contains('FriendlyError.format(trUserMessage(_voice.prepareError!)).message'));
    expect(onboarding, contains(r"FriendlyError.format(trUserMessage('$e')).message"));
    expect(onboarding, contains("FriendlyError.format(trUserMessage(st.termuxError)).message"));
    expect(search, contains("FriendlyError.format(e.toString()).message"));
    expect(settings, contains("FriendlyError.format(trUserMessage(e.message)).message"));
    expect(settings, contains(r"FriendlyError.format(trUserMessage('$e')).message"));
    final capabilities = File('lib/services/device_capabilities.dart').readAsStringSync();
    final automationWiring = File('lib/services/automation_wiring.dart').readAsStringSync();
    expect(capabilities, contains("import '../i18n/l10n.dart';"));
    expect(capabilities, contains(r"${trUserMessage(_humanize(e))}"));
    expect(capabilities, contains(r"${trUserMessage(e.toString())}"));
    expect(capabilities, isNot(contains('Глобальная памятьпамять')));
    expect(automationWiring, contains('FriendlyError.format(reason).message'));
  });

  test('native meeting service errors never expose raw exception text', () {
    final source = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/MeetingService.kt',
    ).readAsStringSync();
    expect(
      source,
      contains('result.error("meeting_service", meetingServiceFailureMessage(), null)'),
    );
    expect(source, contains('Не удалось выполнить команду службы встречи'));
    expect(
      source,
      isNot(contains('result.error("meeting_service", e.message, null)')),
    );
  });


  test('native browser script errors do not expose exception details', () {
    final native = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/InAppBrowserFactory.kt',
    ).readAsStringSync();
    final browser = File('lib/widgets/in_app_browser_sheet.dart').readAsStringSync();
    expect(native, contains('result.success("__HERACLES_NATIVE_SCRIPT_ERROR__")'));
    expect(native, isNot(contains(r'result.success("ERR:${e.message}")')));
    expect(browser, contains("static const String _nativeScriptError = '__HERACLES_NATIVE_SCRIPT_ERROR__'"));
    expect(browser, contains('Не удалось выполнить действие в браузере'));
    expect(browser, contains('if (_isNativeScriptError(res)) return _scriptFailure();'));
    expect(browser, contains('if (_isNativeScriptError(result)) return _scriptFailure();'));
    expect(browser, contains('if (_isNativeScriptError(html)) return _scriptFailure();'));
  });


  test('native and platform error sinks do not expose raw exception messages', () {
    final mainActivity = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/MainActivity.kt',
    ).readAsStringSync();
    final camera = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/CameraBridge.kt',
    ).readAsStringSync();
    final picker = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/FilePickerBridge.kt',
    ).readAsStringSync();
    expect(mainActivity, contains('Не удалось открыть меню отправки'));
    expect(mainActivity, contains('Не удалось запустить системный установщик'));
    expect(mainActivity, contains('Не удалось открыть настройки разрешений'));
    expect(mainActivity, isNot(contains('e.message ?: "Не удалось поделиться"')));
    expect(mainActivity, isNot(contains(r'Не удалось запустить установщик: ${e.message}')));
    expect(camera, contains('error?.invoke("Не удалось обработать результат камеры")'));
    expect(picker, contains('error?.invoke("Не удалось обработать выбранные файлы")'));

    final update = File('lib/services/app_update_service.dart').readAsStringSync();
    final backup = File('lib/services/config_backup_service.dart').readAsStringSync();
    final capabilities = File('lib/services/device_capabilities.dart').readAsStringSync();
    final voice = File('lib/services/voice_service.dart').readAsStringSync();
    expect(update, contains('FriendlyError.format(nativeError).message'));
    expect(update, contains('FriendlyError.format(e.toString()).message'));
    expect(backup, contains('FriendlyError.format(e.toString()).message'));
    expect(capabilities, contains('FriendlyError.format(e.message ?? e.code).message'));
    expect(capabilities, isNot(contains(r'${e.message ?? e.code}')));
    expect(voice, contains('FriendlyError.format(e.message ?? e.type.name).message'));
    expect(voice, contains('FriendlyError.format(e.toString()).message'));
  });


  test('native voice and wireless ADB errors use safe Russian messages', () {
    final voice = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/VoiceRecorder.kt',
    ).readAsStringSync();
    final adb = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/WirelessAdbBridge.kt',
    ).readAsStringSync();
    expect(voice, contains('Не удалось открыть микрофон. Проверьте разрешение на запись звука.'));
    expect(voice, isNot(contains(r'Не удалось открыть микрофон (${e.javaClass.simpleName}:')));
    expect(adb, contains('Не удалось выполнить команду беспроводного ADB'));
    expect(adb, contains('Не удалось открыть системные настройки'));
    expect(adb, contains('ExecOut(-1, "Не удалось запустить adb", false)'));
    expect(adb, isNot(contains(r'Ошибка вызова беспроводного ADB: ${e.javaClass.simpleName}')));
  });


  test('native device health, Termux, and sandbox errors avoid raw exception text', () {
    final health = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceHealth.kt',
    ).readAsStringSync();
    final termux = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/EmbeddedTermuxRuntime.kt',
    ).readAsStringSync();
    final sandbox = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/SandboxBridge.kt',
    ).readAsStringSync();
    expect(health, contains('failure("Не удалось прочитать данные о состоянии устройства")'));
    expect(health, isNot(contains(r'e.javaClass.simpleName}: ${e.message}')));
    expect(termux, contains('Не удалось запустить Termux. Проверьте, установлен ли Termux и доступна ли среда.'));
    expect(termux, isNot(contains(r'Не удалось запустить Termux: ${e.message}')));
    expect(sandbox, contains('private fun safeSandboxError(cause: Throwable, fallback: String)'));
    expect(sandbox, contains('val code = (cause as? SandboxException)?.code'));
    expect(sandbox, isNot(contains('?.code?.takeIf { it.isNotBlank() }')));
    expect(sandbox, contains('failure(safeSandboxError(e, "Не удалось выполнить операцию песочницы"))'));
    expect(sandbox, isNot(contains('e.message ?: e.javaClass.simpleName')));
    expect(sandbox, isNot(contains(r'${e.javaClass.simpleName}: ${e.message}')));
  });


  test('native filesystem, shell, Shizuku, and renderer errors are sanitized', () {
    final fs = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceFs.kt',
    ).readAsStringSync();
    final shell = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShellManager.kt',
    ).readAsStringSync();
    final shizuku = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/ShizukuManager.kt',
    ).readAsStringSync();
    final renderer = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/HtmlToImageRenderer.kt',
    ).readAsStringSync();
    final sandbox = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/SandboxBridge.kt',
    ).readAsStringSync();
    expect(fs, contains('fail("Недопустимый параметр")'));
    expect(fs, isNot(contains('Ошибка файловой операции:')));
    expect(fs, isNot(contains('Синхронизация не удалась:')));
    expect(shell, contains('onResult(false, "Не удалось запросить разрешение Stellar")'));
    expect(shell, isNot(contains('Не удалось запросить разрешение Stellar:')));
    expect(shizuku, contains('onResult(false, "Не удалось запросить разрешение Shizuku")'));
    expect(shizuku, isNot(contains('Не удалось запросить разрешение Shizuku:')));
    expect(renderer, contains('Не удалось отрисовать или сохранить изображение'));
    expect(renderer, isNot(contains('Не удалось отрисовать или сохранить изображение:')));
    expect(sandbox, isNot(contains('failure(e.message ?: e.javaClass.simpleName)')));
    expect(sandbox, contains('safeSandboxError(e, "Не удалось выполнить операцию песочницы")'));
  });


  test('agent bridge platform and memory errors are formatted before return', () {
    final bridge = File('lib/services/agent_bridge.dart').readAsStringSync();
    expect(bridge, contains('FriendlyError.format(e.message ?? e.code).message'));
    expect(bridge, isNot(contains('throw AgentBridgeException(e.message ?? e.code)')));
    expect(bridge, isNot(contains('error: e.message);')));
    expect(bridge, isNot(contains('MemoryWriteResult.failure(e.message)')));
    expect(bridge, contains('FriendlyError.format(e.toString()).message'));
  });

  test('Android notification UI strings are Russian and contain no missing-translation fallback', () {
    final nativeRoot = Directory('android/app/src/main/kotlin');
    expect(nativeRoot.existsSync(), isTrue,
        reason: 'Android native source directory must be present for this audit');
    final files = nativeRoot
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.kt'));
    final cjk = RegExp(r'[\u3400-\u9fff]');
    final uiCalls = RegExp(
      r'\.setContent(?:Title|Text)\s*\(\s*"((?:\\.|[^"\\])*)"',
    );
    final violations = <String>[];
    for (final file in files) {
      final source = file.readAsStringSync();
      if (source.contains('Перевод отсутствует')) {
        violations.add('${file.path}: contains missing-translation fallback');
      }
      for (final match in uiCalls.allMatches(source)) {
        final value = match.group(1)!;
        if (cjk.hasMatch(value)) {
          violations.add('${file.path}: untranslated notification text: $value');
        }
      }
    }
    expect(violations, isEmpty,
        reason: 'Native notification localization issues:\n${violations.join('\n')}');
    final bridge = File('lib/services/agent_bridge.dart').readAsStringSync();
    expect(bridge, contains("return 'Откройте Heracles, чтобы ответить на вопрос модели.';"));
    expect(bridge, contains("return 'Откройте Heracles, чтобы проверить запрос и подтвердить или отклонить действие.';"));
    expect(bridge, isNot(contains(r"return '$clipped")));

    final buildProgress = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/BuildTaskProgress.kt',
    ).readAsStringSync();
    expect(buildProgress, contains('val safeTitle = if (title.any')); 
    expect(buildProgress, contains('val safeText = if (text.any'));
    expect(buildProgress, contains('Выполняется этап сборки…'));
    expect(buildProgress, isNot(contains('AgentBuildService.progress(context, text)')));

    final backgroundChat = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentChatService.kt',
    ).readAsStringSync();
    expect(backgroundChat, contains('"step" -> "Выполняется очередной шаг задачи"'));
    expect(backgroundChat, isNot(contains(r'"step" -> "Выполняется шаг $step"')));

  });

  test('provider and integration credential field labels are Russian', () {
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    final onboarding = File('lib/screens/onboarding_wizard.dart').readAsStringSync();
    final voice = File('lib/screens/voice_settings_screen.dart').readAsStringSync();
    final robots = File('lib/screens/robot_access_screen.dart').readAsStringSync();
    final mcp = File('lib/screens/mcp_screen.dart').readAsStringSync();

    for (final source in <String>[settings, onboarding]) {
      expect(source, contains("label: 'Базовый URL'"));
      expect(source, contains("label: 'API-ключ'"));
      expect(source, isNot(contains("label: 'Base URL'")));
      expect(source, isNot(contains("label: 'API Key'")));
    }
    for (final source in <String>[onboarding, voice]) {
      expect(source, contains("label: 'Ключ API DashScope'"));
      expect(source, contains("hint: 'Ключ доступа / токен'"));
      expect(source, isNot(contains("hint: 'Access Key / Token'")));
      expect(source, contains("label: 'ID приложения'"));
      expect(source, contains("label: 'Токен доступа'"));
      expect(source, contains("label: 'ID ресурса'"));
      expect(source, isNot(contains("label: 'DashScope API Key'")));
      expect(source, isNot(contains("label: 'Access Token'")));
    }
    for (final label in <String>[
      "label: 'Секрет приложения'",
      "label: 'Секрет клиента'",
      "label: 'Токен бота'",
    ]) {
      expect(robots, contains(label), reason: label);
    }
    expect(robots, isNot(contains("label: 'App Secret'")));
    expect(robots, isNot(contains("label: 'ClientSecret'")));
    expect(robots, isNot(contains("label: 'Bot Token'")));
    expect(mcp, contains("label: 'Команда (stdio)'"));
    expect(mcp, contains("label: 'URL (HTTP)'"));
    expect(mcp, isNot(contains("label: 'command（stdio）'")));
    expect(mcp, isNot(contains("label: 'url（http）'")));
  });

}), ''))
          .join('\\n');
      for (final map in argsMap.allMatches(source)) {
        final body = map.group(1)!;
        for (final value in stringValues.allMatches(body)) {
          final literalValue = _withoutDartInterpolations(value.group(1)!);
          if (!cjk.hasMatch(literalValue)) continue;
          final absoluteOffset = map.start + value.start;
          final line = source.substring(0, absoluteOffset).split('\\n').length;
          violations.add('${file.path}:$line: $literalValue');
        }
      }
    }

    expect(
      violations,
      isEmpty,
      reason: 'Translate literal values passed to tr(args: ...):\\n'
          + violations.take(60).join('\\n'),
    );
  });

  test('Android native UI sinks and string resources do not expose raw Chinese', () {
    final kotlinRoot = Directory('android/app/src/main/kotlin');
    final cjk = RegExp(r'[\\u3400-\\u9fff]');
    final literalUiSinks = <RegExp>[
      RegExp(r'\\.(?:setContentTitle|setContentText|setTicker|setTitle|setMessage)\\s*\\(\\s*"([^"]*)"'),
      RegExp(r'Toast\\.makeText\\s*\\([^,]+,\\s*"([^"]*)"'),
      RegExp(r'Snackbar\\.make\\s*\\([^,]+,\\s*"([^"]*)"'),
    ];
    final violations = <String>[];
    if (kotlinRoot.existsSync()) {
      for (final file in kotlinRoot.listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.kt'))) {
        final source = file.readAsStringSync().replaceAll(RegExp(r'/\\*[\\s\\S]*?\\*/'), '').split('\\n').map((line) => line.replaceFirst(RegExp(r'//.*
    setAppLocale('ru');
    expect(
      tr('上下文窗口，如 1M / 128K / 131072（默认 {placeholder}）',
          args: {'placeholder': 'Авто'}),
      'Контекстное окно, например 1M / 128K / 131072 (по умолчанию Авто)',
    );
    expect(
      tr('最大输出，如 32K / 32768（默认 {placeholder}）',
          args: {'placeholder': '16384'}),
      'Максимальный вывод, например 32K / 32768 (по умолчанию 16384)',
    );
    final providerTest = File('lib/widgets/provider_test_button.dart')
        .readAsStringSync();
    for (final sink in <String>[
      "tr('先填 Base URL 和模型名')",
      "tr('✅ 连接成功，模型回：{echo}', args: {",
      "tr('❌ API Key 不对或无权限（{status}）', args: {'status': res.statusCode})",
      "tr('❌ 路径不对（404）—— 请检查 Base URL 与协议类型')",
      "tr('❌ HTTP {status}：{snippet}', args: {'status': res.statusCode, 'snippet': FriendlyError.format(snippet).message})",
      "tr('TLS 握手被中断（若开着 VPN/代理，建议切节点或给该域名直连后重试）')",
      "tr('❌ 连不上：{hint}', args: {'hint': hint})",
    ]) {
      expect(providerTest, contains(sink), reason: sink);
    }
    final modelCatalog = File('lib/widgets/model_catalog_row.dart')
        .readAsStringSync();
    expect(modelCatalog, contains("tr('上下文窗口，如 1M / 128K / 131072（默认 {placeholder}）'"));
    expect(modelCatalog, contains("tr('最大输出，如 32K / 32768（默认 {placeholder}）'"));
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    expect(settings, contains("name: 'Qwen'"));
    expect(settings, contains("name: 'Zhipu AI'"));
    expect(settings, isNot(contains('通义千问')));
    expect(settings, isNot(contains('智谱')));
  });

  test('critical agent and background user-facing copy stays Russian', () {
    final localAgent = File('lib/services/local_agent.dart')
        .readAsStringSync()
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    final background = File('lib/background/agent_background_entry.dart')
        .readAsStringSync()
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    final forbidden = <String>[
      '请默认使用简体中文回复用户',
      '我先看看工作区里有什么',
      '工具调用预算已用',
      '模型 \$from 失败，已自动切换到',
      '后台保护未能启动',
      '这个任务上次在',
      '没有可用的模型配置（请先设置 API Key 与模型）',
    ];
    for (final phrase in forbidden) {
      expect(localAgent.contains(phrase), isFalse, reason: phrase);
      expect(background.contains(phrase), isFalse, reason: phrase);
    }
    expect(localAgent, contains('По умолчанию отвечай пользователю на русском языке'));
    expect(localAgent, contains('Сначала посмотрю, что находится в рабочей области'));
    expect(localAgent, contains('Использовано вызовов инструментов'));
    expect(background, contains('【Продолжение задачи】'));
    expect(background, contains('Нет доступной конфигурации модели'));
  });


  test('settings and decision model labels are Russian', () {
    final settings = File('lib/models/settings.dart').readAsStringSync();
    final jev = File('lib/models/jev.dart').readAsStringSync();
    final userFacingLabels = <String>[
      'Ручное подтверждение', 'Автоматически в рабочей области', 'Полный доступ',
      'Китайский', 'Английский', 'Светлая', 'Тёмная', 'Чёрно-белая',
      'Мягкая дымка', 'Северное сияние', 'Краткий', 'Стандартный',
      'Подробный', 'Отправить в очередь', 'Прервать и отправить',
      'Низкий', 'Высокий', 'Максимальный', 'Спрашивать каждый раз',
      'Всегда без подтверждения',
    ];
    for (final label in userFacingLabels) {
      expect(settings.contains(label), isTrue, reason: label);
    }
    expect(jev, contains("'Облако'"));
    expect(jev, contains("'Локальная 0,8B'"));
    expect(jev, contains("'Локальная 2B'"));
    expect(jev, contains('Обоснование из рассуждения модели решений'));
    expect(settings.contains("manual('手动审批'"), isFalse);
    expect(jev.contains("JevSource.cloud => '云端'"), isFalse);
  });

  test('user-visible local-agent summaries use Russian copy', () {
    final source = File('lib/services/local_agent.dart').readAsStringSync();
    for (final phrase in <String>[
      '任务被用户取消',
      '已用 \$tokensSpent / \$tokenLimit token',
      '连续 \$noProgressStreak 轮没有进展',
      '审批超时未决定，按拒绝处理',
      'Android 后台运行时限已到，任务已暂停。',
    ]) {
      expect(source.contains(phrase), isFalse, reason: phrase);
    }
    expect(source, contains('Задача отменена пользователем'));
    expect(source, contains('Использовано токенов: \$tokensSpent'));
    expect(source, contains('Истёк срок подтверждения; действие отклонено'));
  });


  test('attachment and automation service messages are Russian', () {
    final attachment = File('lib/services/attachment_text.dart').readAsStringSync();
    final automation = File('lib/services/automation_runner.dart').readAsStringSync();
    for (final phrase in <String>[
      '没有发送：本轮附件总量已达上限',
      '是空文件，没有发送',
      '无法直接读取内容',
      '没有可提取的文字',
      '写入任务清单失败',
      '任务不存在（可能已被删除）',
      '同一任务正在执行，本次跳过',
      '执行时异常：',
    ]) {
      expect(attachment.contains(phrase), isFalse, reason: phrase);
      expect(automation.contains(phrase), isFalse, reason: phrase);
    }
    expect(attachment, contains('достигнут лимит вложений'));
    expect(attachment, contains('Не удалось прочитать вложение'));
    expect(automation, contains('Задача отключена и не будет выполнена'));
    expect(automation, contains('Исключение во время выполнения'));
  });

  test('settings, goal, sub-agent and bot service copy stays Russian', () {
    final settings = File('lib/services/device_settings_capability.dart').readAsStringSync();
    final goals = File('lib/services/goal_service.dart').readAsStringSync();
    final subAgents = File('lib/services/sub_agent_controller.dart').readAsStringSync();
    final bots = File('lib/services/bot_service.dart').readAsStringSync();
    for (final phrase in <String>[
      '当前运行环境没有挂载实时设置控制器',
      '已将外观切换为',
      '轮次预算用尽，等你决定',
      '面向用户的解释、步骤、判据、证据和阻塞原因必须用俄语',
      '子代理服务未就绪',
      '请启用子代理并切换回原模型后恢复',
      '早上好，Heracles 在线待命中',
      '请先在 Heracles 设置中配置可用的模型与 API Key',
      '该操作需要你确认后才能继续',
    ]) {
      expect(settings.contains(phrase), isFalse, reason: phrase);
      expect(goals.contains(phrase), isFalse, reason: phrase);
      expect(subAgents.contains(phrase), isFalse, reason: phrase);
      expect(bots.contains(phrase), isFalse, reason: phrase);
    }
    expect(settings, contains('В текущем окружении не подключён контроллер настроек'));
    expect(goals, contains('Все объяснения для пользователя'));
    expect(subAgents, contains('Сервис дочерних агентов не готов'));
    expect(bots, contains('Доброе утро! Heracles на связи.'));
  });

  test('long session paging notices are localized in Russian', () {
    setAppLocale('ru');
    expect(
      tr(
        '（会话记录超过通道 1MB 上限：仅为省内存加载了最近 {count} 条；更早的消息仍在磁盘上，可继续加载。）',
        args: {'count': 200},
      ),
      'Показаны последние 200 записей истории, чтобы снизить расход памяти. Более ранние сообщения сохранены на диске и доступны для загрузки.',
    );
    expect(
      tr('（通道不支持尾部读取且记录超过 1MB：当前显示的是前 1MB 的末尾，**最新消息可能未显示**；请升级 App。）'),
      contains('последние сообщения могли не отобразиться'),
    );
    expect(
      tr('通道不支持尾部读取（旧宿主），且会话超过通道 1MB 上限：当前只拿到前 1MB，**最新消息可能未显示**。请升级 App 后重新打开会话。'),
      contains('последние сообщения могли не отобразиться'),
    );
    expect(
      tr(
        '通道不支持尾部读取（旧宿主）：仅为省内存加载了最近 {count} 条；更早的消息仍在磁盘上。',
        args: {'count': 200},
      ),
      contains('Загружены последние 200 записей'),
    );
    expect(
      tr(
        '（通道不支持尾部读取（旧宿主）：仅为省内存加载了最近 {count} 条；更早的消息仍在磁盘上。）',
        args: {'count': 200},
      ),
      contains('последние 200 записей'),
    );
  });

  test('skill installer outcomes and voice download notes stay Russian', () {
    setAppLocale('ru');
    expect(
      trUserMessage('拿不到技能目录（宿主未返回全局技能路径）'),
      'Не удалось получить каталог навыков: хост не вернул глобальный путь.',
    );
    expect(trUserMessage('一个文件都没读出来'), 'Не удалось прочитать ни одного файла.');
    expect(trUserMessage('没有可安装的技能文件'), 'Нет файлов навыка для установки.');
    expect(trUserMessage('认不出这是技能包'), 'Не удалось распознать пакет навыка.');

    final voice = File('lib/services/voice_service.dart').readAsStringSync()
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    expect(voice, contains(r"note: '${tr('正在下载')} ${f.name}',"));
    expect(voice, isNot(contains(r"note: '正在下载 ${f.name}',")));
  });

  test('terminal and file-preview user-facing messages are Russian', () {
    setAppLocale('ru');
    final terminal = File('lib/widgets/terminal_sheet.dart').readAsStringSync();
    final htmlPreview = File('lib/widgets/html_preview_view.dart').readAsStringSync();
    final filePreview = File('lib/widgets/file_preview_body.dart').readAsStringSync();

    for (final phrase in <String>[
      '内置终端命令：',
      '清屏',
      '恢复默认配色',
      '已切换配色：',
      '无效色号：',
      "name: '默认'",
      "name: '琥珀'",
      "name: '极简白'",
    ]) {
      expect(terminal.contains(phrase), isFalse, reason: phrase);
    }
    expect(terminal, contains('Встроенные команды терминала:'));
    expect(terminal, contains('Палитра изменена:'));
    expect(htmlPreview, contains("stripped.isEmpty ? tr('（空 HTML 页面）')"));
    expect(
      tr('已显示前 {shown} 页（共 {total} 页）', args: {'shown': 2, 'total': 8}),
      'Показаны первые 2 стр. из 8',
    );
    expect(tr('已保存：{name}', args: {'name': 'report.pdf'}), 'Сохранено: report.pdf');
    expect(trUserMessage('文件路径为空'), 'Путь к файлу не указан');
    expect(
      trUserMessage('复杂版式文件暂不支持原排版导出 PDF，可直接分享原文件'),
      'Экспорт PDF с сохранением сложной вёрстки пока не поддерживается. Можно поделиться исходным файлом.',
    );
    expect(trUserMessage('当前文件类型不支持按文本导出 PDF，可直接分享原文件'),
        'Этот тип файла нельзя экспортировать в PDF как текст. Можно поделиться исходным файлом.');
    expect(trUserMessage('分享失败'), 'Не удалось поделиться файлом');
    expect(trUserMessage('当前文件不支持导出 PDF'), 'Экспорт PDF для этого файла не поддерживается');
    expect(trUserMessage('生成 PDF 失败'), 'Не удалось создать PDF');
    expect(trUserMessage('保存 PDF 失败'), 'Не удалось сохранить PDF');
    expect(filePreview, contains("tr('已显示前 {shown} 页（共 {total} 页）'"));
    expect(filePreview, contains("tr('已保存：{name}'"));
  });


  test('device extension and browser capability responses are Russian', () {
    final extensions =
        File('lib/services/device_extra_capabilities.dart').readAsStringSync();
    final browser =
        File('lib/services/device_browser_capability.dart').readAsStringSync();
    for (final phrase in <String>[
      '读取剪贴板失败',
      '写入剪贴板失败',
      '当前没有已安装的技能',
      '当前没有已连接的 MCP 服务器',
      '内置浏览器尚未打开',
      '当前没有捕获到 JS 控制台错误日志',
    ]) {
      expect(extensions.contains(phrase) || browser.contains(phrase), isFalse,
          reason: phrase);
    }
    for (final phrase in <String>[
      'Не удалось прочитать буфер обмена',
      'Буфер обмена обновлён',
      'Установленные навыки отсутствуют',
      'Нет подключённых MCP-серверов',
    ]) {
      expect(extensions, contains(phrase), reason: phrase);
    }
    expect(browser, contains('Встроенный браузер не открыт'));
    expect(browser, contains('Ошибок консоли JavaScript пока нет'));
  });


  test('meeting participant failures use friendly Russian formatting', () {
    final source = File('lib/meeting/workspace.dart').readAsStringSync();
    expect(source, contains('FriendlyError.format(s["failed"][m.id].toString()).message'));
    expect(source, isNot(contains(': s["failed"][m.id] ??')));
  });

  test('meeting organization validation errors use friendly Russian formatting', () {
    final source = File('lib/meeting/organization.dart').readAsStringSync();
    expect(source, contains('FriendlyError.format(error.message.toString()).message'));
    expect(source, isNot(contains('tr(error.message)')));
  });

  test('decision and workspace file errors are formatted before display', () {
    final decision = File('lib/widgets/decision_panel.dart').readAsStringSync();
    expect(decision, contains('FriendlyError.format(jev.lastError!).message'));
    final workspace = File('lib/widgets/workspace_files_sheet.dart').readAsStringSync();
    expect(workspace, contains('FriendlyError.format(err).message'));
  });

  test('chat-plus, GitHub clone and cron errors use the shared Russian formatter', () {
    final githubConnect = File('lib/widgets/github_connect_sheet.dart').readAsStringSync();
    expect(githubConnect, contains('FriendlyError.format(r.reason).message'));
    expect(githubConnect, contains('FriendlyError.format((result as GitHubAuthFailure).reason).message'));
    expect(githubConnect, isNot(contains('_error = (result as GitHubAuthFailure).reason;')));
    expect(githubConnect, isNot(contains('_error = r.reason;')));
    final plus = File('lib/widgets/chat_plus_sheet.dart').readAsStringSync();
    expect(plus, contains('FriendlyError.format(e.toString()).message'));
    expect(plus, contains('FriendlyError.format(snap.error!).message'));
    expect(plus, isNot(contains(r"_filesError = '$e';")));
    expect(plus, isNot(contains(r"_skillsError = '$e';")));
    expect(plus, isNot(contains(r"_mcpsError = '$e';")));
    final git = File('lib/widgets/github_repo_sheet.dart').readAsStringSync();
    expect(git, contains('FriendlyError.format(r.reason).message'));
    final automation = File('lib/widgets/automation_task_sheet.dart').readAsStringSync();
    expect(automation, contains('FriendlyError.format(e.message.toString()).message'));
  });

  test('remaining dynamic preview and automation failures are localized', () {
    final preview = File('lib/widgets/file_preview_body.dart').readAsStringSync();
    expect(preview, contains('FriendlyError.format(data.error!).message'));
    final wiring = File('lib/services/automation_wiring.dart').readAsStringSync();
    expect(wiring, contains('FriendlyError.format(reason).message'));
    final search = File('lib/screens/search_settings_screen.dart').readAsStringSync();
    expect(search, contains('FriendlyError.format(e.toString()).message'));
    expect(search, isNot(contains(r"FriendlyError.format(trUserMessage('$e')).message")));
  });

  test('critical service outputs contain no executable Chinese strings', () {
    final paths = <String>[
      'lib/services/agent_background_client.dart',
      'lib/services/attachment_text.dart',
      'lib/services/automation_schedule_math.dart',
      'lib/services/automation_wiring.dart',
      'lib/services/background_protection.dart',
      'lib/services/config_backup_service.dart',
      'lib/services/custom_mode_store.dart',
      'lib/services/device_extra_capabilities.dart',
      'lib/services/foreground_ticker.dart',
      'lib/services/group_chat_store.dart',
      'lib/services/history_rows_loader.dart',
      'lib/services/image_input.dart',
      'lib/services/jev_service.dart',
      'lib/services/run_request_compose.dart',
      'lib/services/search_config_service.dart',
      'lib/services/skill_installer.dart',
      'lib/services/streaming_buffer_store.dart',
      'lib/services/usage_math.dart',
      'lib/services/voice_cloud_asr.dart',
      'lib/services/voice_input.dart',
      'lib/services/voice_tts.dart',
    ];
    for (final path in paths) {
      final source = File(path)
          .readAsStringSync()
          .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
      final executable = source
          .split('\n')
          .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
          .join('\n');
      expect(
        RegExp(r'[\u3400-\u9fff]').hasMatch(executable),
        isFalse,
        reason: '$path contains untranslated executable Chinese text',
      );
    }
  });

  test('critical widget error and status outputs stay Russian', () {
    final codeEditor = File('lib/widgets/code_editor_view.dart').readAsStringSync();
    expect(codeEditor, contains('FriendlyError.format(raw['));
    expect(codeEditor, contains('Канал записи недоступен'));
    expect(codeEditor, isNot(contains("?? '保存失败'")));

    final preview = File('lib/widgets/file_preview_body.dart').readAsStringSync();
    expect(preview, contains('FriendlyError.format(e.toString()).message'));
    expect(preview, contains('Экспорт этого файла в PDF не поддерживается'));

    final toolCard = File('lib/widgets/v04_tool_card.dart').readAsStringSync();
    expect(toolCard, contains("_row(h, 'Результат'"));
    expect(toolCard, contains('FriendlyError.format(first.isEmpty ? r : first).message'));

    final subAgent = File('lib/widgets/subagent_card.dart').readAsStringSync();
    expect(subAgent, contains('Сводка недоступна на русском языке'));
    expect(subAgent, contains('_safeSubAgentSummary(item.summary)'));
  });

  test('open-source license metadata labels are Russian', () {
    final data = File('lib/data/open_source_licenses.dart').readAsStringSync();
    final metadata = data
        .split('\n')
        .where((line) => line.trimLeft().startsWith('origin:') || line.trimLeft().startsWith('note:'))
        .join('\n');
    expect(RegExp(r'[\u3400-\u9fff]').hasMatch(metadata), isFalse);
    expect(metadata, contains('Клиентская часть'));
    expect(metadata, contains('Транзитивная зависимость'));
    final generator = File('tool/generate_oss_licenses.py').readAsStringSync();
    expect(generator, contains("tags.append('Клиентская часть')"));
    expect(generator, contains("origin[dep] = 'Транзитивная зависимость'"));
  });

  test('approval and workbench visible labels are Russian', () {
    final approval = File('lib/widgets/bw_approval.dart').readAsStringSync();
    expect(approval, contains('Удалять и перемещать любые файлы'));
    expect(approval, contains('Запрос закрыт и считается отклонённым'));
    expect(approval, isNot(contains('tr(line)')));
    expect(approval, isNot(contains('tr(descriptions[mode]!)')));
    expect(approval, isNot(contains('tr(kApprovalDismissedToast)')));
    expect(approval, isNot(contains('· 直接删除、移动任意文件')));
    final pane = File('lib/widgets/workbench_pane.dart').readAsStringSync();
    expect(pane, contains("'Файлы'"));
    expect(pane, contains("'Браузер'"));
    expect(pane, contains("'Терминал'"));
    expect(pane, contains("'Команда'"));
    final step = File('lib/widgets/stream_step.dart').readAsStringSync();
    expect(step, contains("step.title == 'Вывод текущего раунда'"));
    expect(step, contains("step.title == '本轮输出'"));
  });

  test('first-run tutorial is Russian and native route labels stay compatible', () {
    final tutorial = File('lib/screens/tutorial_screen.dart').readAsStringSync();
    expect(tutorial, contains('Поручите задачу ассистенту'));
    expect(tutorial, contains('Ассистент может управлять телефоном'));
    expect(tutorial, isNot(contains('把任务交给它')));
    expect(tutorial, isNot(contains('也能直接操作手机')));
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    expect(settings, contains("(_diag['route'] as String?) == 'Нет'"));
    expect(settings, contains("(_diag['route'] as String?) == '无'"));
  });

  test('default workspace label is Russian and legacy display names migrate', () {
    final registry = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/WorkspaceRegistry.kt',
    ).readAsStringSync();
    expect(registry, contains('APP_WORKSPACE_NAME = "Рабочая область по умолчанию"'));
    expect(registry, contains('storedName == LEGACY_APP_WORKSPACE_NAME'));
    expect(registry, contains('LEGACY_APP_WORKSPACE_NAME = "默认工作区"'));
    final model = File('lib/models/workspace.dart').readAsStringSync();
    expect(model, contains("name == 'Рабочая область по умолчанию'"));
    expect(model, contains("name == '默认工作区'"));
    final bot = File('lib/services/bot_service.dart').readAsStringSync();
    expect(bot, contains("name == 'Рабочая область по умолчанию'"));
    expect(bot, contains("name == '默认工作区'"));
  });

  test('native workspace, shell and skill bridge messages are Russian', () {
    final paths = <String>[
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceFs.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShell.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DevicePermissionChecker.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShellManager.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/SkillsBridge.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/MemoryStore.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/MeetingService.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentBuildService.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentSummaryHistory.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/McpConfigBridge.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/ShizukuManager.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceHealth.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/WirelessPairingService.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/IslandOverlay.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/FileSharePdfBridge.kt',
    ];
    for (final path in paths) {
      final source = File(path)
          .readAsStringSync()
          .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
      final executable = source
          .split('\n')
          .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
          .join('\n');
      expect(
        RegExp(r'[\u3400-\u9fff]').hasMatch(executable),
        isFalse,
        reason: '$path still contains Chinese executable text',
      );
    }
    final deviceChannel = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceChannel.kt',
    ).readAsStringSync();
    expect(deviceChannel, contains('Heracles ждёт подтверждения действия.'));
    expect(deviceChannel, contains(r'Внутренняя ошибка канала устройства (${e.javaClass.simpleName})'));
    final deviceChannelUiFailures = deviceChannel
        .split('\n')
        .where((line) => line.contains('failure(') || line.contains('reply('))
        .join('\n');
    expect(deviceChannelUiFailures, isNot(contains(r'${e.message}')));
    final deviceShellErrorSource = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShell.kt',
    ).readAsStringSync();
    expect(deviceShellErrorSource, contains(r'${e.javaClass.simpleName}'));
    expect(deviceShellErrorSource, isNot(contains(r'${e.message}')));
    expect(deviceChannel, isNot(contains('模型在等你确认一个操作')));
    final folderPicker = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/FolderPickerBridge.kt',
    ).readAsStringSync();
    expect(folderPicker, contains('Heracles может читать и записывать только в настоящую папку рабочей области.'));
    expect(folderPicker, isNot(contains('请选择「内部存储」里的一个子文件夹')));
    final camera = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/CameraBridge.kt',
    ).readAsStringSync();
    expect(camera, contains('Не удалось открыть камеру. Проверьте разрешение'));
    expect(camera, isNot(contains('无法打开相机')));
    final agentChat = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentChatService.kt',
    ).readAsStringSync();
    final agentChatCode = agentChat
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    for (final oldMessage in <String>[
      '任务执行中',
      '正在处理…',
      '全部暂停',
      '任务完成',
      '任务失败：',
      '网络中断，等待重试…',
      '有操作需要你确认',
      '任务需要屏幕操作，等你解锁后继续',
    ]) {
      expect(agentChatCode, isNot(contains(oldMessage)), reason: oldMessage);
    }
    expect(agentChatCode, contains('Выполнение задачи'));
    expect(agentChatCode, contains(r'"step" -> "Выполняется очередной шаг задачи"'));
    expect(agentChatCode, contains(r'"failed" -> "Задача завершилась с ошибкой"'));
    expect(agentChatCode, contains(r'"network_wait" -> "Соединение потеряно; ожидание повтора…"'));
    expect(agentChatCode, isNot(contains(r'"failed" -> "Ошибка задачи: $msg"')));
    expect(agentChatCode, isNot(contains(r'"network_wait" -> if (msg.isNotEmpty()) msg')));
    expect(agentChatCode, contains('Задача завершена'));
    final deviceShell = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShell.kt',
    ).readAsStringSync();
    expect(deviceShell, contains('Команда отменена до запуска'));
    expect(deviceShell, isNot(contains('命令在启动前已取消')));
  });

  test('device capabilities has no executable Chinese UI/tool-result strings', () {
    final source = File('lib/services/device_capabilities.dart')
        .readAsStringSync()
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
    final executable = source
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    expect(
      RegExp(r'[\u3400-\u9fff]').hasMatch(executable),
      isFalse,
      reason: 'Executable device capability strings must be Russian; '
          'Chinese is allowed only in comments/documentation.',
    );
  });

  test('device capability responses use Russian wording', () {
    final source =
        File('lib/services/device_capabilities.dart').readAsStringSync();
    for (final phrase in <String>[
      '无障碍观察没有返回界面 XML。',
      '动作已执行。',
      '请把这条报给开发者',
      '读取二进制失败（通道未返回 bytes）',
      '当前环境不支持二进制读取（通道缺失）',
      '命令为空。',
      'Run 已取消，设备命令未启动。',
      '沙箱拒绝了这次执行',
      '搜索服务返回空结果（没有可用条目）。',
      'URL 里没有主机名',
      '文件不存在：',
      '命令**根本没有执行**',
      '宿主没有返回全局技能目录',
      '⚠️ 输出已截断',
      '手机接管通道失败（无错误详情）。',
      '设备通道返回了失败，但没有给出原因',
      r"'文件太大（${_formatSize(size)}，上限 '",
      '已发送通知',
      '发送通知失败（原因未知）',
      '当前环境不支持本地通知（通道缺失）',
      '已记入',
    ]) {
      expect(source, isNot(contains(phrase)), reason: phrase);
    }
    for (final phrase in <String>[
      'Средство наблюдения доступности не вернуло XML интерфейса.',
      'Действие выполнено.',
      'Ответ канала exec.run имеет неверный формат: отсутствует код завершения. Сообщите об этом разработчику.',
      'Не удалось прочитать двоичные данные',
      'Текущая среда не поддерживает чтение двоичных данных',
      'Команда не должна быть пустой.',
      'Запуск отменён: команда на устройстве не выполнялась.',
      'Песочница отклонила выполнение',
      'Поисковая служба вернула пустой результат.',
      'В URL отсутствует имя хоста',
      'Файл не найден:',
      'Удалено:',
      'Команда **вообще не запускалась**.',
      'Хост не вернул общий каталог навыков',
      '⚠️ Вывод обрезан:',
      'Не удалось управлять телефоном: канал не вернул подробности ошибки.',
      'Канал устройства сообщил об ошибке',
      'Файл слишком большой (',
      'Уведомление отправлено',
      'Не удалось отправить уведомление: причина неизвестна.',
      'Текущая среда не поддерживает локальные уведомления: канал недоступен.',
      'Сохранено в памяти',
    ]) {
      expect(source, contains(phrase), reason: phrase);
    }
  });


  test('chat screen sanitizes exception messages before Russian interpolation', () {
    final source = File('lib/screens/chat_screen.dart').readAsStringSync();
    expect(source, isNot(contains("args: {'error': e}")));
    expect(
      source.split("args: {'error': FriendlyError.format(e.toString()).message}").length - 1,
      6,
      reason: 'All six error interpolations across five catch blocks must translate dynamic exception text.',
    );
    expect(source, contains('String? _localizedToolResult(String? result, bool? ok)'));
    expect(source, contains("decoded['ok'] == false"));
    expect(source, contains("result: _localizedToolResult(e.result ?? 'Ошибка выполнения инструмента', e.ok)"));
  });

  test('tutorial page titles and body copy are direct Russian copy', () {
    expect(kTutorialPages, isNotEmpty);
    final source = File('lib/screens/tutorial_screen.dart').readAsStringSync();
    expect(source, contains('page.title,'));
    expect(source, contains('page.body,'));
    expect(source, isNot(contains('tr(page.title)')));
    expect(source, isNot(contains('tr(page.body)')));
    for (final page in kTutorialPages) {
      expect(
        RegExp(r'[\u0400-\u04ff]').hasMatch(page.title),
        isTrue,
        reason: 'Tutorial title must contain Russian text: ${page.title}',
      );
      expect(
        RegExp(r'[\u0400-\u04ff]').hasMatch(page.body),
        isTrue,
        reason: 'Tutorial body must contain Russian text: ${page.body}',
      );
      expect(RegExp(r'[\u3400-\u9fff]').hasMatch(page.title), isFalse);
      expect(RegExp(r'[\u3400-\u9fff]').hasMatch(page.body), isFalse);
    }
  });


  test('JEV server diagnostic messages are sanitized before Russian UI display', () {
    setAppLocale('ru');
    final source = File('lib/screens/jev_settings_screen.dart').readAsStringSync();
    expect(source, contains("trUserMessage(d.serverMessage ?? '—')"));
    expect(source, isNot(contains(r"message：${d.serverMessage")));
    expect(
      trUserMessage('未知的服务器错误内容'),
      'Операция не выполнена',
    );
    expect(RegExp(r'[\u3400-\u9fff]').hasMatch(
      trUserMessage('未知的服务器错误内容'),
    ), isFalse);
  });


  test('screens sanitize raw exceptions before displaying dynamic errors', () {
    final expected = <String, List<String>>{
      'lib/screens/mcp_screen.dart': [
        'FriendlyError.format(trUserMessage(e.toString())).message',
      ],
      'lib/screens/onboarding_wizard.dart': [
        r"FriendlyError.format(trUserMessage('$e')).message",
      ],
      'lib/screens/robot_access_screen.dart': [
        r"FriendlyError.format(trUserMessage('$e')).message",
      ],
      'lib/screens/search_settings_screen.dart': [
        'FriendlyError.format(e.toString()).message',
      ],
      'lib/screens/settings_screen.dart': [
        r"FriendlyError.format(trUserMessage('$e')).message",
      ],
      'lib/screens/jev_settings_screen.dart': [
        r"failureMessage: FriendlyError.format(e.toString()).message",
      ],
    };
    for (final entry in expected.entries) {
      final source = File(entry.key).readAsStringSync();
      for (final expression in entry.value) {
        expect(source, contains(expression),
            reason: '${entry.key} must sanitize dynamic exception output');
      }
    }
    final mcp = File('lib/screens/mcp_screen.dart').readAsStringSync();
    final onboarding = File('lib/screens/onboarding_wizard.dart').readAsStringSync();
    final robot = File('lib/screens/robot_access_screen.dart').readAsStringSync();
    final search = File('lib/screens/search_settings_screen.dart').readAsStringSync();
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    final jev = File('lib/screens/jev_settings_screen.dart').readAsStringSync();
    final voice = File('lib/screens/voice_settings_screen.dart').readAsStringSync();
    expect(mcp, isNot(contains('_error = e.toString();')));
    expect(onboarding, isNot(contains(r"_sandboxError = '$e';")));
    expect(robot, isNot(contains(r"_qrStatus = '$e';")));
    expect(search, isNot(contains('_readError = e.toString();')));
    expect(settings, isNot(contains(r"_memoryFileError = '$e';")));
    expect(settings, isNot(contains(r"MemoryScopeSnapshot.error('$e')")));
    expect(jev, isNot(contains(r"failureMessage: '$e'")));
    expect(onboarding, contains('FriendlyError.format(trUserMessage(st.termuxError)).message'));
    expect(robot, contains('FriendlyError.format(trUserMessage(r.message)).message'));
    expect(voice, contains('FriendlyError.format(trUserMessage(state.error!)).message'));
    expect(voice, contains('FriendlyError.format(trUserMessage(_voice.prepareError!)).message'));
    expect(onboarding, contains(r"FriendlyError.format(trUserMessage('$e')).message"));
    expect(onboarding, contains("FriendlyError.format(trUserMessage(st.termuxError)).message"));
    expect(search, contains("FriendlyError.format(e.toString()).message"));
    expect(settings, contains("FriendlyError.format(trUserMessage(e.message)).message"));
    expect(settings, contains(r"FriendlyError.format(trUserMessage('$e')).message"));
    final capabilities = File('lib/services/device_capabilities.dart').readAsStringSync();
    final automationWiring = File('lib/services/automation_wiring.dart').readAsStringSync();
    expect(capabilities, contains("import '../i18n/l10n.dart';"));
    expect(capabilities, contains(r"${trUserMessage(_humanize(e))}"));
    expect(capabilities, contains(r"${trUserMessage(e.toString())}"));
    expect(capabilities, isNot(contains('Глобальная памятьпамять')));
    expect(automationWiring, contains('FriendlyError.format(reason).message'));
  });

  test('native meeting service errors never expose raw exception text', () {
    final source = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/MeetingService.kt',
    ).readAsStringSync();
    expect(
      source,
      contains('result.error("meeting_service", meetingServiceFailureMessage(), null)'),
    );
    expect(source, contains('Не удалось выполнить команду службы встречи'));
    expect(
      source,
      isNot(contains('result.error("meeting_service", e.message, null)')),
    );
  });


  test('native browser script errors do not expose exception details', () {
    final native = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/InAppBrowserFactory.kt',
    ).readAsStringSync();
    final browser = File('lib/widgets/in_app_browser_sheet.dart').readAsStringSync();
    expect(native, contains('result.success("__HERACLES_NATIVE_SCRIPT_ERROR__")'));
    expect(native, isNot(contains(r'result.success("ERR:${e.message}")')));
    expect(browser, contains("static const String _nativeScriptError = '__HERACLES_NATIVE_SCRIPT_ERROR__'"));
    expect(browser, contains('Не удалось выполнить действие в браузере'));
    expect(browser, contains('if (_isNativeScriptError(res)) return _scriptFailure();'));
    expect(browser, contains('if (_isNativeScriptError(result)) return _scriptFailure();'));
    expect(browser, contains('if (_isNativeScriptError(html)) return _scriptFailure();'));
  });


  test('native and platform error sinks do not expose raw exception messages', () {
    final mainActivity = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/MainActivity.kt',
    ).readAsStringSync();
    final camera = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/CameraBridge.kt',
    ).readAsStringSync();
    final picker = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/FilePickerBridge.kt',
    ).readAsStringSync();
    expect(mainActivity, contains('Не удалось открыть меню отправки'));
    expect(mainActivity, contains('Не удалось запустить системный установщик'));
    expect(mainActivity, contains('Не удалось открыть настройки разрешений'));
    expect(mainActivity, isNot(contains('e.message ?: "Не удалось поделиться"')));
    expect(mainActivity, isNot(contains(r'Не удалось запустить установщик: ${e.message}')));
    expect(camera, contains('error?.invoke("Не удалось обработать результат камеры")'));
    expect(picker, contains('error?.invoke("Не удалось обработать выбранные файлы")'));

    final update = File('lib/services/app_update_service.dart').readAsStringSync();
    final backup = File('lib/services/config_backup_service.dart').readAsStringSync();
    final capabilities = File('lib/services/device_capabilities.dart').readAsStringSync();
    final voice = File('lib/services/voice_service.dart').readAsStringSync();
    expect(update, contains('FriendlyError.format(nativeError).message'));
    expect(update, contains('FriendlyError.format(e.toString()).message'));
    expect(backup, contains('FriendlyError.format(e.toString()).message'));
    expect(capabilities, contains('FriendlyError.format(e.message ?? e.code).message'));
    expect(capabilities, isNot(contains(r'${e.message ?? e.code}')));
    expect(voice, contains('FriendlyError.format(e.message ?? e.type.name).message'));
    expect(voice, contains('FriendlyError.format(e.toString()).message'));
  });


  test('native voice and wireless ADB errors use safe Russian messages', () {
    final voice = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/VoiceRecorder.kt',
    ).readAsStringSync();
    final adb = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/WirelessAdbBridge.kt',
    ).readAsStringSync();
    expect(voice, contains('Не удалось открыть микрофон. Проверьте разрешение на запись звука.'));
    expect(voice, isNot(contains(r'Не удалось открыть микрофон (${e.javaClass.simpleName}:')));
    expect(adb, contains('Не удалось выполнить команду беспроводного ADB'));
    expect(adb, contains('Не удалось открыть системные настройки'));
    expect(adb, contains('ExecOut(-1, "Не удалось запустить adb", false)'));
    expect(adb, isNot(contains(r'Ошибка вызова беспроводного ADB: ${e.javaClass.simpleName}')));
  });


  test('native device health, Termux, and sandbox errors avoid raw exception text', () {
    final health = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceHealth.kt',
    ).readAsStringSync();
    final termux = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/EmbeddedTermuxRuntime.kt',
    ).readAsStringSync();
    final sandbox = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/SandboxBridge.kt',
    ).readAsStringSync();
    expect(health, contains('failure("Не удалось прочитать данные о состоянии устройства")'));
    expect(health, isNot(contains(r'e.javaClass.simpleName}: ${e.message}')));
    expect(termux, contains('Не удалось запустить Termux. Проверьте, установлен ли Termux и доступна ли среда.'));
    expect(termux, isNot(contains(r'Не удалось запустить Termux: ${e.message}')));
    expect(sandbox, contains('private fun safeSandboxError(cause: Throwable, fallback: String)'));
    expect(sandbox, contains('val code = (cause as? SandboxException)?.code'));
    expect(sandbox, isNot(contains('?.code?.takeIf { it.isNotBlank() }')));
    expect(sandbox, contains('failure(safeSandboxError(e, "Не удалось выполнить операцию песочницы"))'));
    expect(sandbox, isNot(contains('e.message ?: e.javaClass.simpleName')));
    expect(sandbox, isNot(contains(r'${e.javaClass.simpleName}: ${e.message}')));
  });


  test('native filesystem, shell, Shizuku, and renderer errors are sanitized', () {
    final fs = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceFs.kt',
    ).readAsStringSync();
    final shell = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShellManager.kt',
    ).readAsStringSync();
    final shizuku = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/ShizukuManager.kt',
    ).readAsStringSync();
    final renderer = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/HtmlToImageRenderer.kt',
    ).readAsStringSync();
    final sandbox = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/SandboxBridge.kt',
    ).readAsStringSync();
    expect(fs, contains('fail("Недопустимый параметр")'));
    expect(fs, isNot(contains('Ошибка файловой операции:')));
    expect(fs, isNot(contains('Синхронизация не удалась:')));
    expect(shell, contains('onResult(false, "Не удалось запросить разрешение Stellar")'));
    expect(shell, isNot(contains('Не удалось запросить разрешение Stellar:')));
    expect(shizuku, contains('onResult(false, "Не удалось запросить разрешение Shizuku")'));
    expect(shizuku, isNot(contains('Не удалось запросить разрешение Shizuku:')));
    expect(renderer, contains('Не удалось отрисовать или сохранить изображение'));
    expect(renderer, isNot(contains('Не удалось отрисовать или сохранить изображение:')));
    expect(sandbox, isNot(contains('failure(e.message ?: e.javaClass.simpleName)')));
    expect(sandbox, contains('safeSandboxError(e, "Не удалось выполнить операцию песочницы")'));
  });


  test('agent bridge platform and memory errors are formatted before return', () {
    final bridge = File('lib/services/agent_bridge.dart').readAsStringSync();
    expect(bridge, contains('FriendlyError.format(e.message ?? e.code).message'));
    expect(bridge, isNot(contains('throw AgentBridgeException(e.message ?? e.code)')));
    expect(bridge, isNot(contains('error: e.message);')));
    expect(bridge, isNot(contains('MemoryWriteResult.failure(e.message)')));
    expect(bridge, contains('FriendlyError.format(e.toString()).message'));
  });

  test('all native Kotlin UI sinks avoid raw Chinese literals', () {
    final root = Directory('android/app/src/main/kotlin');
    expect(root.existsSync(), isTrue);
    final files = root
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.kt'));
    final cjk = RegExp(r'[\u3400-\u9fff]');
    final literal = r'"((?:\\.|[^"\\])*)"';
    final sinks = <RegExp>[
      RegExp(r'\b(?:setTitle|setMessage|setText|setContentTitle|setContentText|setTicker|setSubText|setBigText|setAccessibilityPaneTitle|announceForAccessibility)\s*\(\s*' + literal, dotAll: true),
      RegExp(r'\bToast\s*\.\s*makeText\s*\([^,]+,\s*' + literal, dotAll: true),
      RegExp(r'\b(?:contentDescription|accessibilityPaneTitle)\s*=\s*' + literal),
      RegExp(r'\b(?:TextView|Button|TextInputLayout)\s*\([^)]*?\b(?:text|hint|contentDescription)\s*=\s*' + literal, dotAll: true),
    ];
    final violations = <String>[];
    for (final file in files) {
      final source = file.readAsStringSync()
          .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
          .split('\n')
          .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
          .join('\n');
      for (final sink in sinks) {
        for (final match in sink.allMatches(source)) {
          final value = match.group(1)!;
          if (!cjk.hasMatch(value)) continue;
          final line = source.substring(0, match.start).split('\n').length;
          violations.add(file.path + ':' + line.toString() + ': ' + value);
        }
      }
    }
    expect(
      violations,
      isEmpty,
      reason: 'Native Android UI contains untranslated Chinese literals:\n' +
          violations.take(60).join('\n'),
    );
  });
  test('Android notification UI strings are Russian and contain no missing-translation fallback', () {
    final nativeRoot = Directory('android/app/src/main/kotlin');
    expect(nativeRoot.existsSync(), isTrue,
        reason: 'Android native source directory must be present for this audit');
    final files = nativeRoot
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.kt'));
    final cjk = RegExp(r'[\u3400-\u9fff]');
    final uiCalls = RegExp(
      r'\.setContent(?:Title|Text)\s*\(\s*"((?:\\.|[^"\\])*)"',
    );
    final violations = <String>[];
    for (final file in files) {
      final source = file.readAsStringSync();
      if (source.contains('Перевод отсутствует')) {
        violations.add('${file.path}: contains missing-translation fallback');
      }
      for (final match in uiCalls.allMatches(source)) {
        final value = match.group(1)!;
        if (cjk.hasMatch(value)) {
          violations.add('${file.path}: untranslated notification text: $value');
        }
      }
    }
    expect(violations, isEmpty,
        reason: 'Native notification localization issues:\n${violations.join('\n')}');
    final bridge = File('lib/services/agent_bridge.dart').readAsStringSync();
    expect(bridge, contains("return 'Откройте Heracles, чтобы ответить на вопрос модели.';"));
    expect(bridge, contains("return 'Откройте Heracles, чтобы проверить запрос и подтвердить или отклонить действие.';"));
    expect(bridge, isNot(contains(r"return '$clipped")));

    final buildProgress = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/BuildTaskProgress.kt',
    ).readAsStringSync();
    expect(buildProgress, contains('val safeTitle = if (title.any')); 
    expect(buildProgress, contains('val safeText = if (text.any'));
    expect(buildProgress, contains('Выполняется этап сборки…'));
    expect(buildProgress, isNot(contains('AgentBuildService.progress(context, text)')));

    final backgroundChat = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentChatService.kt',
    ).readAsStringSync();
    expect(backgroundChat, contains('"step" -> "Выполняется очередной шаг задачи"'));
    expect(backgroundChat, isNot(contains(r'"step" -> "Выполняется шаг $step"')));

  });

  test('provider and integration credential field labels are Russian', () {
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    final onboarding = File('lib/screens/onboarding_wizard.dart').readAsStringSync();
    final voice = File('lib/screens/voice_settings_screen.dart').readAsStringSync();
    final robots = File('lib/screens/robot_access_screen.dart').readAsStringSync();
    final mcp = File('lib/screens/mcp_screen.dart').readAsStringSync();

    for (final source in <String>[settings, onboarding]) {
      expect(source, contains("label: 'Базовый URL'"));
      expect(source, contains("label: 'API-ключ'"));
      expect(source, isNot(contains("label: 'Base URL'")));
      expect(source, isNot(contains("label: 'API Key'")));
    }
    for (final source in <String>[onboarding, voice]) {
      expect(source, contains("label: 'Ключ API DashScope'"));
      expect(source, contains("hint: 'Ключ доступа / токен'"));
      expect(source, isNot(contains("hint: 'Access Key / Token'")));
      expect(source, contains("label: 'ID приложения'"));
      expect(source, contains("label: 'Токен доступа'"));
      expect(source, contains("label: 'ID ресурса'"));
      expect(source, isNot(contains("label: 'DashScope API Key'")));
      expect(source, isNot(contains("label: 'Access Token'")));
    }
    for (final label in <String>[
      "label: 'Секрет приложения'",
      "label: 'Секрет клиента'",
      "label: 'Токен бота'",
    ]) {
      expect(robots, contains(label), reason: label);
    }
    expect(robots, isNot(contains("label: 'App Secret'")));
    expect(robots, isNot(contains("label: 'ClientSecret'")));
    expect(robots, isNot(contains("label: 'Bot Token'")));
    expect(mcp, contains("label: 'Команда (stdio)'"));
    expect(mcp, contains("label: 'URL (HTTP)'"));
    expect(mcp, isNot(contains("label: 'command（stdio）'")));
    expect(mcp, isNot(contains("label: 'url（http）'")));
  });

}), ''))
          .join('\\n');
      for (final sink in sinks) {
        for (final match in sink.allMatches(source)) {
          final value = match.group(1)!;
          if (!cjk.hasMatch(value)) continue;
          final line = source.substring(0, match.start).split('\\n').length;
          violations.add('${file.path}:$line: $value');
        }
      }
    }
    expect(
      violations,
      isEmpty,
      reason: 'Native Android UI contains untranslated Chinese literals:\\n${violations.take(60).join('\\n')}',
    );
  });

  test('Android notification UI strings are Russian and contain no missing-translation fallback', () {
    final nativeRoot = Directory('android/app/src/main/kotlin');
    expect(nativeRoot.existsSync(), isTrue,
        reason: 'Android native source directory must be present for this audit');
    final files = nativeRoot
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.kt'));
    final cjk = RegExp(r'[\u3400-\u9fff]');
    final uiCalls = RegExp(
      r'\.setContent(?:Title|Text)\s*\(\s*"((?:\\.|[^"\\])*)"',
    );
    final violations = <String>[];
    for (final file in files) {
      final source = file.readAsStringSync();
      if (source.contains('Перевод отсутствует')) {
        violations.add('${file.path}: contains missing-translation fallback');
      }
      for (final match in uiCalls.allMatches(source)) {
        final value = match.group(1)!;
        if (cjk.hasMatch(value)) {
          violations.add('${file.path}: untranslated notification text: $value');
        }
      }
    }
    expect(violations, isEmpty,
        reason: 'Native notification localization issues:\n${violations.join('\n')}');
    final bridge = File('lib/services/agent_bridge.dart').readAsStringSync();
    expect(bridge, contains("return 'Откройте Heracles, чтобы ответить на вопрос модели.';"));
    expect(bridge, contains("return 'Откройте Heracles, чтобы проверить запрос и подтвердить или отклонить действие.';"));
    expect(bridge, isNot(contains(r"return '$clipped")));

    final buildProgress = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/BuildTaskProgress.kt',
    ).readAsStringSync();
    expect(buildProgress, contains('val safeTitle = if (title.any')); 
    expect(buildProgress, contains('val safeText = if (text.any'));
    expect(buildProgress, contains('Выполняется этап сборки…'));
    expect(buildProgress, isNot(contains('AgentBuildService.progress(context, text)')));

    final backgroundChat = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentChatService.kt',
    ).readAsStringSync();
    expect(backgroundChat, contains('"step" -> "Выполняется очередной шаг задачи"'));
    expect(backgroundChat, isNot(contains(r'"step" -> "Выполняется шаг $step"')));

  });

  test('provider and integration credential field labels are Russian', () {
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    final onboarding = File('lib/screens/onboarding_wizard.dart').readAsStringSync();
    final voice = File('lib/screens/voice_settings_screen.dart').readAsStringSync();
    final robots = File('lib/screens/robot_access_screen.dart').readAsStringSync();
    final mcp = File('lib/screens/mcp_screen.dart').readAsStringSync();

    for (final source in <String>[settings, onboarding]) {
      expect(source, contains("label: 'Базовый URL'"));
      expect(source, contains("label: 'API-ключ'"));
      expect(source, isNot(contains("label: 'Base URL'")));
      expect(source, isNot(contains("label: 'API Key'")));
    }
    for (final source in <String>[onboarding, voice]) {
      expect(source, contains("label: 'Ключ API DashScope'"));
      expect(source, contains("hint: 'Ключ доступа / токен'"));
      expect(source, isNot(contains("hint: 'Access Key / Token'")));
      expect(source, contains("label: 'ID приложения'"));
      expect(source, contains("label: 'Токен доступа'"));
      expect(source, contains("label: 'ID ресурса'"));
      expect(source, isNot(contains("label: 'DashScope API Key'")));
      expect(source, isNot(contains("label: 'Access Token'")));
    }
    for (final label in <String>[
      "label: 'Секрет приложения'",
      "label: 'Секрет клиента'",
      "label: 'Токен бота'",
    ]) {
      expect(robots, contains(label), reason: label);
    }
    expect(robots, isNot(contains("label: 'App Secret'")));
    expect(robots, isNot(contains("label: 'ClientSecret'")));
    expect(robots, isNot(contains("label: 'Bot Token'")));
    expect(mcp, contains("label: 'Команда (stdio)'"));
    expect(mcp, contains("label: 'URL (HTTP)'"));
    expect(mcp, isNot(contains("label: 'command（stdio）'")));
    expect(mcp, isNot(contains("label: 'url（http）'")));
  });

})) continue;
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

  test('dynamic service messages are translated before reaching the UI', () {
    setAppLocale('ru');
    expect(trUserMessage('没有选择任何文件'), 'Файлы не выбраны');
    expect(
      trUserMessage('金额不能小于 0'),
      'Значение не может быть меньше 0',
    );
    expect(trUserMessage('已恢复偏好设置'), 'Настройки предпочтений восстановлены');
    expect(
      trUserMessage('已恢复 3 个模型配置与偏好设置'),
      'Восстановлены настройки моделей и предпочтения: 3',
    );
    expect(
      trUserMessage('已装上「PDF export」'),
      'Навык «PDF export» установлен',
    );
    expect(
      trUserMessage('解析备份失败：invalid JSON'),
      'Не удалось разобрать резервную копию: Сообщение недоступно на русском языке',
    );
    expect(
      trUserMessage('写入技能目录失败（permission denied）'),
      'Не удалось записать в каталог навыков: Сообщение недоступно на русском языке',
    );
    expect(
      trUserMessage('Operation failed'),
      'Сообщение недоступно на русском языке',
    );
    expect(
      trUserMessage('SocketException: Connection reset'),
      'Сообщение недоступно на русском языке',
    );
    expect(
      trUserMessage('Операция завершилась успешно'),
      'Операция завершилась успешно',
    );
    expect(
      trUserMessage('Ошибка: SocketException: Connection reset'),
      'Сообщение недоступно на русском языке',
    );
    expect(
      trUserMessage('Сбой при запуске: invalid configuration'),
      'Сообщение недоступно на русском языке',
    );
  });

  test('voice and skill screens localize dynamic service errors at UI sinks', () {
    final voiceSettings = File('lib/screens/voice_settings_screen.dart')
        .readAsStringSync();
    for (final sink in <String>[
      'trUserMessage(error)',
      'trUserMessage(state.error!)',
      'trUserMessage(_voice.prepareError!)',
      'trUserMessage(result.failures.first)',
      "trUserMessage(result.message ?? tr('未知原因'))",
    ]) {
      expect(voiceSettings, contains(sink), reason: sink);
    }
    final skillsScreen = File('lib/screens/skills_screen.dart')
        .readAsStringSync();
    final settingsScreen = File('lib/screens/settings_screen.dart')
        .readAsStringSync();
    for (final sink in <String>[
      'FriendlyError.format(r.error ?? tr(\'没能打开系统授权界面\')).message',
      '_shizukuMsg = trUserMessage(r.message);',
      'trUserMessage(budget?.message ?? \'Ожидает подключения серверной части B1\')',
      'trUserMessage(snap.message ?? tr(\'暂不可用\'))',
      'trUserMessage(e.message)',
      r"trUserMessage('$e')",
      'trUserMessage(err)',
      'FriendlyError.format(r.error ?? \'Не удалось очистить\').message',
      'trUserMessage(snap.message!)',
      'FriendlyError.format(r.error ?? tr(\'保存失败\')).message',
      'FriendlyError.format(res.error ?? tr(\'分享失败\')).message',
    ]) {
      expect(settingsScreen, contains(sink), reason: sink);
    }
    for (final sink in <String>[
      'FriendlyError.format(e.toString()).message',
      'FriendlyError.format(r.error ?? tr(\'未知原因\')).message',
      'FriendlyError.format(snap.error ?? tr(\'未知原因\')).message',
      'trUserMessage(e)',
    ]) {
      expect(skillsScreen, contains(sink), reason: sink);
    }
  });

  test('feature screens localize dynamic backend errors before display', () {
    final expectedSinks = <String, List<String>>{
      'lib/screens/agent_files_screen.dart': [
        r"tr('读取失败：{error}', args: {'error': trUserMessage(error!)})",
        r"tr('出错了：{error}', args: {'error': trUserMessage(_error!)})",
      ],
      'lib/background/agent_background_entry.dart': [
        r"error: 'Ошибка фонового выполнения: ${FriendlyError.format(e.toString()).message}'",
      ],
      'lib/services/automation_runner.dart': [
        r"FriendlyError.format(out.error ?? 'Выполнение не удалось (исполнитель не указал причину)').message",
        r"FriendlyError.format(e.toString()).message",
        r"Не удалось сохранить список задач автоматизации: ${FriendlyError.format(e.toString()).message}",
      ],
      'lib/screens/automation_screen.dart': [
        r"args: {'error': FriendlyError.format(e.toString()).message}",
        r"tr('失败：{error}', args: {'error': trUserMessage(err)})",
      ],
      'lib/screens/chat_screen.dart': [
        r"FriendlyError.format(res.error ?? tr('同步失败')).message",
        r"showIosToast(context, FriendlyError.format(notice).message);",
      ],
      'lib/screens/onboarding_wizard.dart': [
        r"_voiceMsg = r.ok ? tr('语音模型已就绪') : trUserMessage(r.message ?? '语音模型初始化失败')",
        r"trUserMessage('$e')",
      ],
      'lib/screens/sandbox_screen.dart': [
        r"args: {'error': trUserMessage(st.termuxError)}",
        r"tr('失败：{error}', args: {'error': trUserMessage(r.message)})",
        r"trUserMessage(f.reason)",
        r"trUserMessage(r.message)",
      ],
      'lib/screens/jev_settings_screen.dart': [
        r"trUserMessage(reason)",
        r"trUserMessage(r.failureMessage ?? tr('本地前置检查未通过'))",
        r"trUserMessage(transport)",
        r"_modelsError = trUserMessage(e.message)",
      ],
      'lib/screens/group_chat_screen.dart': [
        r"showHToast(context, trUserMessage(m));",
      ],
      'lib/screens/robot_access_screen.dart': [
        r"r.ok ? tr('已发送') : FriendlyError.format(trUserMessage(r.message)).message",
        r"r.ok ? tr('连接成功') : FriendlyError.format(trUserMessage(r.message)).message",
      ],
      'lib/screens/wireless_adb_screen.dart': [
        r"FriendlyError.format(r.error.isEmpty ? tr('打不开系统设置页') : r.error).message",
        r"FriendlyError.format(r.error.isEmpty ? tr('没能发出配对通知') : r.error).message",
      ],
      'lib/screens/search_settings_screen.dart': [
        r"_saveMessage = r.ok ? tr('已保存') : trUserMessage(r.message)",
        r"FriendlyError.format(trUserMessage(e.toString())).message",
        r"FriendlyError.format(e.toString()).message",
      ],
      'lib/screens/mcp_screen.dart': [
        r"FriendlyError.format(r.error ?? tr('保存失败')).message",
        r"FriendlyError.format(r.error ?? tr('删除失败')).message",
      ],
    };
    for (final entry in expectedSinks.entries) {
      final source = File(entry.key).readAsStringSync();
      for (final sink in entry.value) {
        expect(source, contains(sink), reason: '${entry.key}: $sink');
      }
    }
  });

  test('visible UI sinks do not contain raw Chinese literals', () {
    // Scan every Dart source file under lib: visible strings can be rendered
    // by feature modules, dialogs, services, and shared components outside the
    // screens/widgets directories. The sink patterns below remain intentionally
    // narrow to avoid treating arbitrary Chinese data/comments as visible UI.
    final roots = <Directory>[Directory('lib')];
    final cjk = RegExp(r'[\u3400-\u9fff]');
    final literal = r"'((?:\\.|[^'\\])*)'";
    // CJK inside a Dart interpolation expression is not literal UI copy.
    // Expressions such as tr("临时团队") already resolve through the Russian
    // dictionary. Remove interpolations with a linear brace scan so nested
    // expressions cannot trigger regex backtracking.
    final sinks = <RegExp>[
      RegExp(r"\b(?:Text|SelectableText)\s*\(\s*(?:const\s*)?" + literal),
      RegExp(r"\bTextSpan\s*\([^)]*?\btext\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bTooltip\s*\([^)]*?\bmessage\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bInputDecoration\s*\([^)]*?\b(?:labelText|hintText|helperText|errorText)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      // Custom design-system fields do not pass through InputDecoration or Text.
      // Scan their string-valued labels/hints directly so future UI copy cannot
      // bypass the localization wrapper just because it uses a shared widget.
      RegExp(r"\bHTextField\s*\([^)]*?\b(?:label|hint)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bHDropdown\s*\([^)]*?\b(?:label|hint)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:_SectionLabel|SectionLabel|_groupLabel|groupLabel)\s*\(\s*(?:const\s*)?" + literal),
      RegExp(r"\b(?:CupertinoActionSheetAction|PopupMenuItem|DropdownMenuItem|MenuItemButton|MenuItem|NavigationRailDestination|FilterChip|ChoiceChip|ActionChip|InputChip)\s*\([^)]*?\b(?:label|text)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:showCupertinoModalPopup|showCupertinoDialog)\s*\([^)]*?\b(?:title|message)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:HOption|HOptionItem|HSegmentedOption|HMenuItem|HActionItem)\s*\([^)]*?\b(?:label|title|subtitle|hint)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:SnackBar|MaterialBanner|ScaffoldMessenger)\s*\([^)]*?\b(?:content|message)\s*:\s*(?:const\s*)?Text\s*\(\s*(?:const\s*)?" + literal, dotAll: true),
      // Shared settings widgets accept plain String values and render their own Text
      // internally, so the Text() sink above cannot see untranslated call-site literals.
      RegExp(r"\bSettingsSectionLabel\s*\(\s*(?:const\s*)?" + literal),
      RegExp(r"\bSettingsPill\s*\(\s*(?:const\s*)?" + literal),
      RegExp(r"\b(?:SettingsCard|SettingsRow)\s*\([^)]*?\b(?:title|subtitle)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bSettingsThemeCard\s*\([^)]*?\b(?:label|description)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      // Shared option/approval cards also own their text rendering.
      RegExp(r"\b(?:HRadioOptionCard|HCheckOptionCard|HOptionCard|BwOptionCard)\s*\([^)]*?\b(?:title|subtitle)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bBwActionCard\s*\([^)]*?\b(?:label|subtitle)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bSemantics\s*\([^)]*?\blabel\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:HButton|Button|TextButton|ElevatedButton|OutlinedButton|BottomNavigationBarItem|NavigationDestination|Tab)\s*\([^)]*?\blabel\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:AppBar|HAppBar|AlertDialog|CupertinoAlertDialog|SimpleDialog)\s*\([^)]*?\btitle\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      // Material list rows and selection controls render labels outside Text constructors.
      RegExp(r"\b(?:ListTile|ExpansionTile|CheckboxListTile|SwitchListTile|RadioListTile)\s*\([^)]*?\b(?:title|subtitle)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:PopupMenuItem|DropdownMenuItem|MenuItemButton|NavigationRailDestination)\s*\([^)]*?\b(?:child|label)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:ChoiceChip|FilterChip|InputChip|ActionChip|Chip|HChip)\s*\([^)]*?\b(?:label|tooltip|avatarLabel)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:HSectionHeader|HSectionTitle|HEmptyState|HStatusBadge)\s*\([^)]*?\b(?:title|subtitle|label|message)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:showIosToast|showHToast)\s*\([^,]+,\s*" + literal),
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
              bypassed.add(file.path + ':' + line.toString() + ': ' + literalText);
            }
          }
        }
      }
    }

    expect(
      bypassed,
      isEmpty,
      reason: 'Wrap raw Chinese UI literals in tr() or add a reviewed exception:\n'
          + bypassed.take(60).join('\n'),
    );
  });

  test('provider test results and model catalog hints use Russian translations', () {
    setAppLocale('ru');
    expect(
      tr('上下文窗口，如 1M / 128K / 131072（默认 {placeholder}）',
          args: {'placeholder': 'Авто'}),
      'Контекстное окно, например 1M / 128K / 131072 (по умолчанию Авто)',
    );
    expect(
      tr('最大输出，如 32K / 32768（默认 {placeholder}）',
          args: {'placeholder': '16384'}),
      'Максимальный вывод, например 32K / 32768 (по умолчанию 16384)',
    );
    final providerTest = File('lib/widgets/provider_test_button.dart')
        .readAsStringSync();
    for (final sink in <String>[
      "tr('先填 Base URL 和模型名')",
      "tr('✅ 连接成功，模型回：{echo}', args: {",
      "tr('❌ API Key 不对或无权限（{status}）', args: {'status': res.statusCode})",
      "tr('❌ 路径不对（404）—— 请检查 Base URL 与协议类型')",
      "tr('❌ HTTP {status}：{snippet}', args: {'status': res.statusCode, 'snippet': FriendlyError.format(snippet).message})",
      "tr('TLS 握手被中断（若开着 VPN/代理，建议切节点或给该域名直连后重试）')",
      "tr('❌ 连不上：{hint}', args: {'hint': hint})",
    ]) {
      expect(providerTest, contains(sink), reason: sink);
    }
    final modelCatalog = File('lib/widgets/model_catalog_row.dart')
        .readAsStringSync();
    expect(modelCatalog, contains("tr('上下文窗口，如 1M / 128K / 131072（默认 {placeholder}）'"));
    expect(modelCatalog, contains("tr('最大输出，如 32K / 32768（默认 {placeholder}）'"));
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    expect(settings, contains("name: 'Qwen'"));
    expect(settings, contains("name: 'Zhipu AI'"));
    expect(settings, isNot(contains('通义千问')));
    expect(settings, isNot(contains('智谱')));
  });

  test('critical agent and background user-facing copy stays Russian', () {
    final localAgent = File('lib/services/local_agent.dart')
        .readAsStringSync()
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    final background = File('lib/background/agent_background_entry.dart')
        .readAsStringSync()
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    final forbidden = <String>[
      '请默认使用简体中文回复用户',
      '我先看看工作区里有什么',
      '工具调用预算已用',
      '模型 \$from 失败，已自动切换到',
      '后台保护未能启动',
      '这个任务上次在',
      '没有可用的模型配置（请先设置 API Key 与模型）',
    ];
    for (final phrase in forbidden) {
      expect(localAgent.contains(phrase), isFalse, reason: phrase);
      expect(background.contains(phrase), isFalse, reason: phrase);
    }
    expect(localAgent, contains('По умолчанию отвечай пользователю на русском языке'));
    expect(localAgent, contains('Сначала посмотрю, что находится в рабочей области'));
    expect(localAgent, contains('Использовано вызовов инструментов'));
    expect(background, contains('【Продолжение задачи】'));
    expect(background, contains('Нет доступной конфигурации модели'));
  });


  test('settings and decision model labels are Russian', () {
    final settings = File('lib/models/settings.dart').readAsStringSync();
    final jev = File('lib/models/jev.dart').readAsStringSync();
    final userFacingLabels = <String>[
      'Ручное подтверждение', 'Автоматически в рабочей области', 'Полный доступ',
      'Китайский', 'Английский', 'Светлая', 'Тёмная', 'Чёрно-белая',
      'Мягкая дымка', 'Северное сияние', 'Краткий', 'Стандартный',
      'Подробный', 'Отправить в очередь', 'Прервать и отправить',
      'Низкий', 'Высокий', 'Максимальный', 'Спрашивать каждый раз',
      'Всегда без подтверждения',
    ];
    for (final label in userFacingLabels) {
      expect(settings.contains(label), isTrue, reason: label);
    }
    expect(jev, contains("'Облако'"));
    expect(jev, contains("'Локальная 0,8B'"));
    expect(jev, contains("'Локальная 2B'"));
    expect(jev, contains('Обоснование из рассуждения модели решений'));
    expect(settings.contains("manual('手动审批'"), isFalse);
    expect(jev.contains("JevSource.cloud => '云端'"), isFalse);
  });

  test('user-visible local-agent summaries use Russian copy', () {
    final source = File('lib/services/local_agent.dart').readAsStringSync();
    for (final phrase in <String>[
      '任务被用户取消',
      '已用 \$tokensSpent / \$tokenLimit token',
      '连续 \$noProgressStreak 轮没有进展',
      '审批超时未决定，按拒绝处理',
      'Android 后台运行时限已到，任务已暂停。',
    ]) {
      expect(source.contains(phrase), isFalse, reason: phrase);
    }
    expect(source, contains('Задача отменена пользователем'));
    expect(source, contains('Использовано токенов: \$tokensSpent'));
    expect(source, contains('Истёк срок подтверждения; действие отклонено'));
  });


  test('attachment and automation service messages are Russian', () {
    final attachment = File('lib/services/attachment_text.dart').readAsStringSync();
    final automation = File('lib/services/automation_runner.dart').readAsStringSync();
    for (final phrase in <String>[
      '没有发送：本轮附件总量已达上限',
      '是空文件，没有发送',
      '无法直接读取内容',
      '没有可提取的文字',
      '写入任务清单失败',
      '任务不存在（可能已被删除）',
      '同一任务正在执行，本次跳过',
      '执行时异常：',
    ]) {
      expect(attachment.contains(phrase), isFalse, reason: phrase);
      expect(automation.contains(phrase), isFalse, reason: phrase);
    }
    expect(attachment, contains('достигнут лимит вложений'));
    expect(attachment, contains('Не удалось прочитать вложение'));
    expect(automation, contains('Задача отключена и не будет выполнена'));
    expect(automation, contains('Исключение во время выполнения'));
  });

  test('settings, goal, sub-agent and bot service copy stays Russian', () {
    final settings = File('lib/services/device_settings_capability.dart').readAsStringSync();
    final goals = File('lib/services/goal_service.dart').readAsStringSync();
    final subAgents = File('lib/services/sub_agent_controller.dart').readAsStringSync();
    final bots = File('lib/services/bot_service.dart').readAsStringSync();
    for (final phrase in <String>[
      '当前运行环境没有挂载实时设置控制器',
      '已将外观切换为',
      '轮次预算用尽，等你决定',
      '面向用户的解释、步骤、判据、证据和阻塞原因必须用俄语',
      '子代理服务未就绪',
      '请启用子代理并切换回原模型后恢复',
      '早上好，Heracles 在线待命中',
      '请先在 Heracles 设置中配置可用的模型与 API Key',
      '该操作需要你确认后才能继续',
    ]) {
      expect(settings.contains(phrase), isFalse, reason: phrase);
      expect(goals.contains(phrase), isFalse, reason: phrase);
      expect(subAgents.contains(phrase), isFalse, reason: phrase);
      expect(bots.contains(phrase), isFalse, reason: phrase);
    }
    expect(settings, contains('В текущем окружении не подключён контроллер настроек'));
    expect(goals, contains('Все объяснения для пользователя'));
    expect(subAgents, contains('Сервис дочерних агентов не готов'));
    expect(bots, contains('Доброе утро! Heracles на связи.'));
  });

  test('long session paging notices are localized in Russian', () {
    setAppLocale('ru');
    expect(
      tr(
        '（会话记录超过通道 1MB 上限：仅为省内存加载了最近 {count} 条；更早的消息仍在磁盘上，可继续加载。）',
        args: {'count': 200},
      ),
      'Показаны последние 200 записей истории, чтобы снизить расход памяти. Более ранние сообщения сохранены на диске и доступны для загрузки.',
    );
    expect(
      tr('（通道不支持尾部读取且记录超过 1MB：当前显示的是前 1MB 的末尾，**最新消息可能未显示**；请升级 App。）'),
      contains('последние сообщения могли не отобразиться'),
    );
    expect(
      tr('通道不支持尾部读取（旧宿主），且会话超过通道 1MB 上限：当前只拿到前 1MB，**最新消息可能未显示**。请升级 App 后重新打开会话。'),
      contains('последние сообщения могли не отобразиться'),
    );
    expect(
      tr(
        '通道不支持尾部读取（旧宿主）：仅为省内存加载了最近 {count} 条；更早的消息仍在磁盘上。',
        args: {'count': 200},
      ),
      contains('Загружены последние 200 записей'),
    );
    expect(
      tr(
        '（通道不支持尾部读取（旧宿主）：仅为省内存加载了最近 {count} 条；更早的消息仍在磁盘上。）',
        args: {'count': 200},
      ),
      contains('последние 200 записей'),
    );
  });

  test('skill installer outcomes and voice download notes stay Russian', () {
    setAppLocale('ru');
    expect(
      trUserMessage('拿不到技能目录（宿主未返回全局技能路径）'),
      'Не удалось получить каталог навыков: хост не вернул глобальный путь.',
    );
    expect(trUserMessage('一个文件都没读出来'), 'Не удалось прочитать ни одного файла.');
    expect(trUserMessage('没有可安装的技能文件'), 'Нет файлов навыка для установки.');
    expect(trUserMessage('认不出这是技能包'), 'Не удалось распознать пакет навыка.');

    final voice = File('lib/services/voice_service.dart').readAsStringSync()
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    expect(voice, contains(r"note: '${tr('正在下载')} ${f.name}',"));
    expect(voice, isNot(contains(r"note: '正在下载 ${f.name}',")));
  });

  test('terminal and file-preview user-facing messages are Russian', () {
    setAppLocale('ru');
    final terminal = File('lib/widgets/terminal_sheet.dart').readAsStringSync();
    final htmlPreview = File('lib/widgets/html_preview_view.dart').readAsStringSync();
    final filePreview = File('lib/widgets/file_preview_body.dart').readAsStringSync();

    for (final phrase in <String>[
      '内置终端命令：',
      '清屏',
      '恢复默认配色',
      '已切换配色：',
      '无效色号：',
      "name: '默认'",
      "name: '琥珀'",
      "name: '极简白'",
    ]) {
      expect(terminal.contains(phrase), isFalse, reason: phrase);
    }
    expect(terminal, contains('Встроенные команды терминала:'));
    expect(terminal, contains('Палитра изменена:'));
    expect(htmlPreview, contains("stripped.isEmpty ? tr('（空 HTML 页面）')"));
    expect(
      tr('已显示前 {shown} 页（共 {total} 页）', args: {'shown': 2, 'total': 8}),
      'Показаны первые 2 стр. из 8',
    );
    expect(tr('已保存：{name}', args: {'name': 'report.pdf'}), 'Сохранено: report.pdf');
    expect(trUserMessage('文件路径为空'), 'Путь к файлу не указан');
    expect(
      trUserMessage('复杂版式文件暂不支持原排版导出 PDF，可直接分享原文件'),
      'Экспорт PDF с сохранением сложной вёрстки пока не поддерживается. Можно поделиться исходным файлом.',
    );
    expect(trUserMessage('当前文件类型不支持按文本导出 PDF，可直接分享原文件'),
        'Этот тип файла нельзя экспортировать в PDF как текст. Можно поделиться исходным файлом.');
    expect(trUserMessage('分享失败'), 'Не удалось поделиться файлом');
    expect(trUserMessage('当前文件不支持导出 PDF'), 'Экспорт PDF для этого файла не поддерживается');
    expect(trUserMessage('生成 PDF 失败'), 'Не удалось создать PDF');
    expect(trUserMessage('保存 PDF 失败'), 'Не удалось сохранить PDF');
    expect(filePreview, contains("tr('已显示前 {shown} 页（共 {total} 页）'"));
    expect(filePreview, contains("tr('已保存：{name}'"));
  });


  test('device extension and browser capability responses are Russian', () {
    final extensions =
        File('lib/services/device_extra_capabilities.dart').readAsStringSync();
    final browser =
        File('lib/services/device_browser_capability.dart').readAsStringSync();
    for (final phrase in <String>[
      '读取剪贴板失败',
      '写入剪贴板失败',
      '当前没有已安装的技能',
      '当前没有已连接的 MCP 服务器',
      '内置浏览器尚未打开',
      '当前没有捕获到 JS 控制台错误日志',
    ]) {
      expect(extensions.contains(phrase) || browser.contains(phrase), isFalse,
          reason: phrase);
    }
    for (final phrase in <String>[
      'Не удалось прочитать буфер обмена',
      'Буфер обмена обновлён',
      'Установленные навыки отсутствуют',
      'Нет подключённых MCP-серверов',
    ]) {
      expect(extensions, contains(phrase), reason: phrase);
    }
    expect(browser, contains('Встроенный браузер не открыт'));
    expect(browser, contains('Ошибок консоли JavaScript пока нет'));
  });


  test('meeting participant failures use friendly Russian formatting', () {
    final source = File('lib/meeting/workspace.dart').readAsStringSync();
    expect(source, contains('FriendlyError.format(s["failed"][m.id].toString()).message'));
    expect(source, isNot(contains(': s["failed"][m.id] ??')));
  });

  test('meeting organization validation errors use friendly Russian formatting', () {
    final source = File('lib/meeting/organization.dart').readAsStringSync();
    expect(source, contains('FriendlyError.format(error.message.toString()).message'));
    expect(source, isNot(contains('tr(error.message)')));
  });

  test('decision and workspace file errors are formatted before display', () {
    final decision = File('lib/widgets/decision_panel.dart').readAsStringSync();
    expect(decision, contains('FriendlyError.format(jev.lastError!).message'));
    final workspace = File('lib/widgets/workspace_files_sheet.dart').readAsStringSync();
    expect(workspace, contains('FriendlyError.format(err).message'));
  });

  test('chat-plus, GitHub clone and cron errors use the shared Russian formatter', () {
    final githubConnect = File('lib/widgets/github_connect_sheet.dart').readAsStringSync();
    expect(githubConnect, contains('FriendlyError.format(r.reason).message'));
    expect(githubConnect, contains('FriendlyError.format((result as GitHubAuthFailure).reason).message'));
    expect(githubConnect, isNot(contains('_error = (result as GitHubAuthFailure).reason;')));
    expect(githubConnect, isNot(contains('_error = r.reason;')));
    final plus = File('lib/widgets/chat_plus_sheet.dart').readAsStringSync();
    expect(plus, contains('FriendlyError.format(e.toString()).message'));
    expect(plus, contains('FriendlyError.format(snap.error!).message'));
    expect(plus, isNot(contains(r"_filesError = '$e';")));
    expect(plus, isNot(contains(r"_skillsError = '$e';")));
    expect(plus, isNot(contains(r"_mcpsError = '$e';")));
    final git = File('lib/widgets/github_repo_sheet.dart').readAsStringSync();
    expect(git, contains('FriendlyError.format(r.reason).message'));
    final automation = File('lib/widgets/automation_task_sheet.dart').readAsStringSync();
    expect(automation, contains('FriendlyError.format(e.message.toString()).message'));
  });

  test('remaining dynamic preview and automation failures are localized', () {
    final preview = File('lib/widgets/file_preview_body.dart').readAsStringSync();
    expect(preview, contains('FriendlyError.format(data.error!).message'));
    final wiring = File('lib/services/automation_wiring.dart').readAsStringSync();
    expect(wiring, contains('FriendlyError.format(reason).message'));
    final search = File('lib/screens/search_settings_screen.dart').readAsStringSync();
    expect(search, contains('FriendlyError.format(e.toString()).message'));
    expect(search, isNot(contains(r"FriendlyError.format(trUserMessage('$e')).message")));
  });

  test('critical service outputs contain no executable Chinese strings', () {
    final paths = <String>[
      'lib/services/agent_background_client.dart',
      'lib/services/attachment_text.dart',
      'lib/services/automation_schedule_math.dart',
      'lib/services/automation_wiring.dart',
      'lib/services/background_protection.dart',
      'lib/services/config_backup_service.dart',
      'lib/services/custom_mode_store.dart',
      'lib/services/device_extra_capabilities.dart',
      'lib/services/foreground_ticker.dart',
      'lib/services/group_chat_store.dart',
      'lib/services/history_rows_loader.dart',
      'lib/services/image_input.dart',
      'lib/services/jev_service.dart',
      'lib/services/run_request_compose.dart',
      'lib/services/search_config_service.dart',
      'lib/services/skill_installer.dart',
      'lib/services/streaming_buffer_store.dart',
      'lib/services/usage_math.dart',
      'lib/services/voice_cloud_asr.dart',
      'lib/services/voice_input.dart',
      'lib/services/voice_tts.dart',
    ];
    for (final path in paths) {
      final source = File(path)
          .readAsStringSync()
          .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
      final executable = source
          .split('\n')
          .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
          .join('\n');
      expect(
        RegExp(r'[\u3400-\u9fff]').hasMatch(executable),
        isFalse,
        reason: '$path contains untranslated executable Chinese text',
      );
    }
  });

  test('critical widget error and status outputs stay Russian', () {
    final codeEditor = File('lib/widgets/code_editor_view.dart').readAsStringSync();
    expect(codeEditor, contains('FriendlyError.format(raw['));
    expect(codeEditor, contains('Канал записи недоступен'));
    expect(codeEditor, isNot(contains("?? '保存失败'")));

    final preview = File('lib/widgets/file_preview_body.dart').readAsStringSync();
    expect(preview, contains('FriendlyError.format(e.toString()).message'));
    expect(preview, contains('Экспорт этого файла в PDF не поддерживается'));

    final toolCard = File('lib/widgets/v04_tool_card.dart').readAsStringSync();
    expect(toolCard, contains("_row(h, 'Результат'"));
    expect(toolCard, contains('FriendlyError.format(first.isEmpty ? r : first).message'));

    final subAgent = File('lib/widgets/subagent_card.dart').readAsStringSync();
    expect(subAgent, contains('Сводка недоступна на русском языке'));
    expect(subAgent, contains('_safeSubAgentSummary(item.summary)'));
  });

  test('open-source license metadata labels are Russian', () {
    final data = File('lib/data/open_source_licenses.dart').readAsStringSync();
    final metadata = data
        .split('\n')
        .where((line) => line.trimLeft().startsWith('origin:') || line.trimLeft().startsWith('note:'))
        .join('\n');
    expect(RegExp(r'[\u3400-\u9fff]').hasMatch(metadata), isFalse);
    expect(metadata, contains('Клиентская часть'));
    expect(metadata, contains('Транзитивная зависимость'));
    final generator = File('tool/generate_oss_licenses.py').readAsStringSync();
    expect(generator, contains("tags.append('Клиентская часть')"));
    expect(generator, contains("origin[dep] = 'Транзитивная зависимость'"));
  });

  test('approval and workbench visible labels are Russian', () {
    final approval = File('lib/widgets/bw_approval.dart').readAsStringSync();
    expect(approval, contains('Удалять и перемещать любые файлы'));
    expect(approval, contains('Запрос закрыт и считается отклонённым'));
    expect(approval, isNot(contains('tr(line)')));
    expect(approval, isNot(contains('tr(descriptions[mode]!)')));
    expect(approval, isNot(contains('tr(kApprovalDismissedToast)')));
    expect(approval, isNot(contains('· 直接删除、移动任意文件')));
    final pane = File('lib/widgets/workbench_pane.dart').readAsStringSync();
    expect(pane, contains("'Файлы'"));
    expect(pane, contains("'Браузер'"));
    expect(pane, contains("'Терминал'"));
    expect(pane, contains("'Команда'"));
    final step = File('lib/widgets/stream_step.dart').readAsStringSync();
    expect(step, contains("step.title == 'Вывод текущего раунда'"));
    expect(step, contains("step.title == '本轮输出'"));
  });

  test('first-run tutorial is Russian and native route labels stay compatible', () {
    final tutorial = File('lib/screens/tutorial_screen.dart').readAsStringSync();
    expect(tutorial, contains('Поручите задачу ассистенту'));
    expect(tutorial, contains('Ассистент может управлять телефоном'));
    expect(tutorial, isNot(contains('把任务交给它')));
    expect(tutorial, isNot(contains('也能直接操作手机')));
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    expect(settings, contains("(_diag['route'] as String?) == 'Нет'"));
    expect(settings, contains("(_diag['route'] as String?) == '无'"));
  });

  test('default workspace label is Russian and legacy display names migrate', () {
    final registry = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/WorkspaceRegistry.kt',
    ).readAsStringSync();
    expect(registry, contains('APP_WORKSPACE_NAME = "Рабочая область по умолчанию"'));
    expect(registry, contains('storedName == LEGACY_APP_WORKSPACE_NAME'));
    expect(registry, contains('LEGACY_APP_WORKSPACE_NAME = "默认工作区"'));
    final model = File('lib/models/workspace.dart').readAsStringSync();
    expect(model, contains("name == 'Рабочая область по умолчанию'"));
    expect(model, contains("name == '默认工作区'"));
    final bot = File('lib/services/bot_service.dart').readAsStringSync();
    expect(bot, contains("name == 'Рабочая область по умолчанию'"));
    expect(bot, contains("name == '默认工作区'"));
  });

  test('native workspace, shell and skill bridge messages are Russian', () {
    final paths = <String>[
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceFs.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShell.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DevicePermissionChecker.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShellManager.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/SkillsBridge.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/MemoryStore.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/MeetingService.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentBuildService.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentSummaryHistory.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/McpConfigBridge.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/ShizukuManager.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceHealth.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/WirelessPairingService.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/IslandOverlay.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/FileSharePdfBridge.kt',
    ];
    for (final path in paths) {
      final source = File(path)
          .readAsStringSync()
          .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
      final executable = source
          .split('\n')
          .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
          .join('\n');
      expect(
        RegExp(r'[\u3400-\u9fff]').hasMatch(executable),
        isFalse,
        reason: '$path still contains Chinese executable text',
      );
    }
    final deviceChannel = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceChannel.kt',
    ).readAsStringSync();
    expect(deviceChannel, contains('Heracles ждёт подтверждения действия.'));
    expect(deviceChannel, contains(r'Внутренняя ошибка канала устройства (${e.javaClass.simpleName})'));
    final deviceChannelUiFailures = deviceChannel
        .split('\n')
        .where((line) => line.contains('failure(') || line.contains('reply('))
        .join('\n');
    expect(deviceChannelUiFailures, isNot(contains(r'${e.message}')));
    final deviceShellErrorSource = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShell.kt',
    ).readAsStringSync();
    expect(deviceShellErrorSource, contains(r'${e.javaClass.simpleName}'));
    expect(deviceShellErrorSource, isNot(contains(r'${e.message}')));
    expect(deviceChannel, isNot(contains('模型在等你确认一个操作')));
    final folderPicker = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/FolderPickerBridge.kt',
    ).readAsStringSync();
    expect(folderPicker, contains('Heracles может читать и записывать только в настоящую папку рабочей области.'));
    expect(folderPicker, isNot(contains('请选择「内部存储」里的一个子文件夹')));
    final camera = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/CameraBridge.kt',
    ).readAsStringSync();
    expect(camera, contains('Не удалось открыть камеру. Проверьте разрешение'));
    expect(camera, isNot(contains('无法打开相机')));
    final agentChat = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentChatService.kt',
    ).readAsStringSync();
    final agentChatCode = agentChat
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    for (final oldMessage in <String>[
      '任务执行中',
      '正在处理…',
      '全部暂停',
      '任务完成',
      '任务失败：',
      '网络中断，等待重试…',
      '有操作需要你确认',
      '任务需要屏幕操作，等你解锁后继续',
    ]) {
      expect(agentChatCode, isNot(contains(oldMessage)), reason: oldMessage);
    }
    expect(agentChatCode, contains('Выполнение задачи'));
    expect(agentChatCode, contains(r'"step" -> "Выполняется очередной шаг задачи"'));
    expect(agentChatCode, contains(r'"failed" -> "Задача завершилась с ошибкой"'));
    expect(agentChatCode, contains(r'"network_wait" -> "Соединение потеряно; ожидание повтора…"'));
    expect(agentChatCode, isNot(contains(r'"failed" -> "Ошибка задачи: $msg"')));
    expect(agentChatCode, isNot(contains(r'"network_wait" -> if (msg.isNotEmpty()) msg')));
    expect(agentChatCode, contains('Задача завершена'));
    final deviceShell = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShell.kt',
    ).readAsStringSync();
    expect(deviceShell, contains('Команда отменена до запуска'));
    expect(deviceShell, isNot(contains('命令在启动前已取消')));
  });

  test('device capabilities has no executable Chinese UI/tool-result strings', () {
    final source = File('lib/services/device_capabilities.dart')
        .readAsStringSync()
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
    final executable = source
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    expect(
      RegExp(r'[\u3400-\u9fff]').hasMatch(executable),
      isFalse,
      reason: 'Executable device capability strings must be Russian; '
          'Chinese is allowed only in comments/documentation.',
    );
  });

  test('device capability responses use Russian wording', () {
    final source =
        File('lib/services/device_capabilities.dart').readAsStringSync();
    for (final phrase in <String>[
      '无障碍观察没有返回界面 XML。',
      '动作已执行。',
      '请把这条报给开发者',
      '读取二进制失败（通道未返回 bytes）',
      '当前环境不支持二进制读取（通道缺失）',
      '命令为空。',
      'Run 已取消，设备命令未启动。',
      '沙箱拒绝了这次执行',
      '搜索服务返回空结果（没有可用条目）。',
      'URL 里没有主机名',
      '文件不存在：',
      '命令**根本没有执行**',
      '宿主没有返回全局技能目录',
      '⚠️ 输出已截断',
      '手机接管通道失败（无错误详情）。',
      '设备通道返回了失败，但没有给出原因',
      r"'文件太大（${_formatSize(size)}，上限 '",
      '已发送通知',
      '发送通知失败（原因未知）',
      '当前环境不支持本地通知（通道缺失）',
      '已记入',
    ]) {
      expect(source, isNot(contains(phrase)), reason: phrase);
    }
    for (final phrase in <String>[
      'Средство наблюдения доступности не вернуло XML интерфейса.',
      'Действие выполнено.',
      'Ответ канала exec.run имеет неверный формат: отсутствует код завершения. Сообщите об этом разработчику.',
      'Не удалось прочитать двоичные данные',
      'Текущая среда не поддерживает чтение двоичных данных',
      'Команда не должна быть пустой.',
      'Запуск отменён: команда на устройстве не выполнялась.',
      'Песочница отклонила выполнение',
      'Поисковая служба вернула пустой результат.',
      'В URL отсутствует имя хоста',
      'Файл не найден:',
      'Удалено:',
      'Команда **вообще не запускалась**.',
      'Хост не вернул общий каталог навыков',
      '⚠️ Вывод обрезан:',
      'Не удалось управлять телефоном: канал не вернул подробности ошибки.',
      'Канал устройства сообщил об ошибке',
      'Файл слишком большой (',
      'Уведомление отправлено',
      'Не удалось отправить уведомление: причина неизвестна.',
      'Текущая среда не поддерживает локальные уведомления: канал недоступен.',
      'Сохранено в памяти',
    ]) {
      expect(source, contains(phrase), reason: phrase);
    }
  });


  test('chat screen sanitizes exception messages before Russian interpolation', () {
    final source = File('lib/screens/chat_screen.dart').readAsStringSync();
    expect(source, isNot(contains("args: {'error': e}")));
    expect(
      source.split("args: {'error': FriendlyError.format(e.toString()).message}").length - 1,
      6,
      reason: 'All six error interpolations across five catch blocks must translate dynamic exception text.',
    );
    expect(source, contains('String? _localizedToolResult(String? result, bool? ok)'));
    expect(source, contains("decoded['ok'] == false"));
    expect(source, contains("result: _localizedToolResult(e.result ?? 'Ошибка выполнения инструмента', e.ok)"));
  });

  test('tutorial page titles and body copy are direct Russian copy', () {
    expect(kTutorialPages, isNotEmpty);
    final source = File('lib/screens/tutorial_screen.dart').readAsStringSync();
    expect(source, contains('page.title,'));
    expect(source, contains('page.body,'));
    expect(source, isNot(contains('tr(page.title)')));
    expect(source, isNot(contains('tr(page.body)')));
    for (final page in kTutorialPages) {
      expect(
        RegExp(r'[\u0400-\u04ff]').hasMatch(page.title),
        isTrue,
        reason: 'Tutorial title must contain Russian text: ${page.title}',
      );
      expect(
        RegExp(r'[\u0400-\u04ff]').hasMatch(page.body),
        isTrue,
        reason: 'Tutorial body must contain Russian text: ${page.body}',
      );
      expect(RegExp(r'[\u3400-\u9fff]').hasMatch(page.title), isFalse);
      expect(RegExp(r'[\u3400-\u9fff]').hasMatch(page.body), isFalse);
    }
  });


  test('JEV server diagnostic messages are sanitized before Russian UI display', () {
    setAppLocale('ru');
    final source = File('lib/screens/jev_settings_screen.dart').readAsStringSync();
    expect(source, contains("trUserMessage(d.serverMessage ?? '—')"));
    expect(source, isNot(contains(r"message：${d.serverMessage")));
    expect(
      trUserMessage('未知的服务器错误内容'),
      'Операция не выполнена',
    );
    expect(RegExp(r'[\u3400-\u9fff]').hasMatch(
      trUserMessage('未知的服务器错误内容'),
    ), isFalse);
  });


  test('screens sanitize raw exceptions before displaying dynamic errors', () {
    final expected = <String, List<String>>{
      'lib/screens/mcp_screen.dart': [
        'FriendlyError.format(trUserMessage(e.toString())).message',
      ],
      'lib/screens/onboarding_wizard.dart': [
        r"FriendlyError.format(trUserMessage('$e')).message",
      ],
      'lib/screens/robot_access_screen.dart': [
        r"FriendlyError.format(trUserMessage('$e')).message",
      ],
      'lib/screens/search_settings_screen.dart': [
        'FriendlyError.format(e.toString()).message',
      ],
      'lib/screens/settings_screen.dart': [
        r"FriendlyError.format(trUserMessage('$e')).message",
      ],
      'lib/screens/jev_settings_screen.dart': [
        r"failureMessage: FriendlyError.format(e.toString()).message",
      ],
    };
    for (final entry in expected.entries) {
      final source = File(entry.key).readAsStringSync();
      for (final expression in entry.value) {
        expect(source, contains(expression),
            reason: '${entry.key} must sanitize dynamic exception output');
      }
    }
    final mcp = File('lib/screens/mcp_screen.dart').readAsStringSync();
    final onboarding = File('lib/screens/onboarding_wizard.dart').readAsStringSync();
    final robot = File('lib/screens/robot_access_screen.dart').readAsStringSync();
    final search = File('lib/screens/search_settings_screen.dart').readAsStringSync();
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    final jev = File('lib/screens/jev_settings_screen.dart').readAsStringSync();
    final voice = File('lib/screens/voice_settings_screen.dart').readAsStringSync();
    expect(mcp, isNot(contains('_error = e.toString();')));
    expect(onboarding, isNot(contains(r"_sandboxError = '$e';")));
    expect(robot, isNot(contains(r"_qrStatus = '$e';")));
    expect(search, isNot(contains('_readError = e.toString();')));
    expect(settings, isNot(contains(r"_memoryFileError = '$e';")));
    expect(settings, isNot(contains(r"MemoryScopeSnapshot.error('$e')")));
    expect(jev, isNot(contains(r"failureMessage: '$e'")));
    expect(onboarding, contains('FriendlyError.format(trUserMessage(st.termuxError)).message'));
    expect(robot, contains('FriendlyError.format(trUserMessage(r.message)).message'));
    expect(voice, contains('FriendlyError.format(trUserMessage(state.error!)).message'));
    expect(voice, contains('FriendlyError.format(trUserMessage(_voice.prepareError!)).message'));
    expect(onboarding, contains(r"FriendlyError.format(trUserMessage('$e')).message"));
    expect(onboarding, contains("FriendlyError.format(trUserMessage(st.termuxError)).message"));
    expect(search, contains("FriendlyError.format(e.toString()).message"));
    expect(settings, contains("FriendlyError.format(trUserMessage(e.message)).message"));
    expect(settings, contains(r"FriendlyError.format(trUserMessage('$e')).message"));
    final capabilities = File('lib/services/device_capabilities.dart').readAsStringSync();
    final automationWiring = File('lib/services/automation_wiring.dart').readAsStringSync();
    expect(capabilities, contains("import '../i18n/l10n.dart';"));
    expect(capabilities, contains(r"${trUserMessage(_humanize(e))}"));
    expect(capabilities, contains(r"${trUserMessage(e.toString())}"));
    expect(capabilities, isNot(contains('Глобальная памятьпамять')));
    expect(automationWiring, contains('FriendlyError.format(reason).message'));
  });

  test('native meeting service errors never expose raw exception text', () {
    final source = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/MeetingService.kt',
    ).readAsStringSync();
    expect(
      source,
      contains('result.error("meeting_service", meetingServiceFailureMessage(), null)'),
    );
    expect(source, contains('Не удалось выполнить команду службы встречи'));
    expect(
      source,
      isNot(contains('result.error("meeting_service", e.message, null)')),
    );
  });


  test('native browser script errors do not expose exception details', () {
    final native = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/InAppBrowserFactory.kt',
    ).readAsStringSync();
    final browser = File('lib/widgets/in_app_browser_sheet.dart').readAsStringSync();
    expect(native, contains('result.success("__HERACLES_NATIVE_SCRIPT_ERROR__")'));
    expect(native, isNot(contains(r'result.success("ERR:${e.message}")')));
    expect(browser, contains("static const String _nativeScriptError = '__HERACLES_NATIVE_SCRIPT_ERROR__'"));
    expect(browser, contains('Не удалось выполнить действие в браузере'));
    expect(browser, contains('if (_isNativeScriptError(res)) return _scriptFailure();'));
    expect(browser, contains('if (_isNativeScriptError(result)) return _scriptFailure();'));
    expect(browser, contains('if (_isNativeScriptError(html)) return _scriptFailure();'));
  });


  test('native and platform error sinks do not expose raw exception messages', () {
    final mainActivity = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/MainActivity.kt',
    ).readAsStringSync();
    final camera = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/CameraBridge.kt',
    ).readAsStringSync();
    final picker = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/FilePickerBridge.kt',
    ).readAsStringSync();
    expect(mainActivity, contains('Не удалось открыть меню отправки'));
    expect(mainActivity, contains('Не удалось запустить системный установщик'));
    expect(mainActivity, contains('Не удалось открыть настройки разрешений'));
    expect(mainActivity, isNot(contains('e.message ?: "Не удалось поделиться"')));
    expect(mainActivity, isNot(contains(r'Не удалось запустить установщик: ${e.message}')));
    expect(camera, contains('error?.invoke("Не удалось обработать результат камеры")'));
    expect(picker, contains('error?.invoke("Не удалось обработать выбранные файлы")'));

    final update = File('lib/services/app_update_service.dart').readAsStringSync();
    final backup = File('lib/services/config_backup_service.dart').readAsStringSync();
    final capabilities = File('lib/services/device_capabilities.dart').readAsStringSync();
    final voice = File('lib/services/voice_service.dart').readAsStringSync();
    expect(update, contains('FriendlyError.format(nativeError).message'));
    expect(update, contains('FriendlyError.format(e.toString()).message'));
    expect(backup, contains('FriendlyError.format(e.toString()).message'));
    expect(capabilities, contains('FriendlyError.format(e.message ?? e.code).message'));
    expect(capabilities, isNot(contains(r'${e.message ?? e.code}')));
    expect(voice, contains('FriendlyError.format(e.message ?? e.type.name).message'));
    expect(voice, contains('FriendlyError.format(e.toString()).message'));
  });


  test('native voice and wireless ADB errors use safe Russian messages', () {
    final voice = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/VoiceRecorder.kt',
    ).readAsStringSync();
    final adb = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/WirelessAdbBridge.kt',
    ).readAsStringSync();
    expect(voice, contains('Не удалось открыть микрофон. Проверьте разрешение на запись звука.'));
    expect(voice, isNot(contains(r'Не удалось открыть микрофон (${e.javaClass.simpleName}:')));
    expect(adb, contains('Не удалось выполнить команду беспроводного ADB'));
    expect(adb, contains('Не удалось открыть системные настройки'));
    expect(adb, contains('ExecOut(-1, "Не удалось запустить adb", false)'));
    expect(adb, isNot(contains(r'Ошибка вызова беспроводного ADB: ${e.javaClass.simpleName}')));
  });


  test('native device health, Termux, and sandbox errors avoid raw exception text', () {
    final health = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceHealth.kt',
    ).readAsStringSync();
    final termux = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/EmbeddedTermuxRuntime.kt',
    ).readAsStringSync();
    final sandbox = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/SandboxBridge.kt',
    ).readAsStringSync();
    expect(health, contains('failure("Не удалось прочитать данные о состоянии устройства")'));
    expect(health, isNot(contains(r'e.javaClass.simpleName}: ${e.message}')));
    expect(termux, contains('Не удалось запустить Termux. Проверьте, установлен ли Termux и доступна ли среда.'));
    expect(termux, isNot(contains(r'Не удалось запустить Termux: ${e.message}')));
    expect(sandbox, contains('private fun safeSandboxError(cause: Throwable, fallback: String)'));
    expect(sandbox, contains('val code = (cause as? SandboxException)?.code'));
    expect(sandbox, isNot(contains('?.code?.takeIf { it.isNotBlank() }')));
    expect(sandbox, contains('failure(safeSandboxError(e, "Не удалось выполнить операцию песочницы"))'));
    expect(sandbox, isNot(contains('e.message ?: e.javaClass.simpleName')));
    expect(sandbox, isNot(contains(r'${e.javaClass.simpleName}: ${e.message}')));
  });


  test('native filesystem, shell, Shizuku, and renderer errors are sanitized', () {
    final fs = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceFs.kt',
    ).readAsStringSync();
    final shell = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShellManager.kt',
    ).readAsStringSync();
    final shizuku = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/ShizukuManager.kt',
    ).readAsStringSync();
    final renderer = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/HtmlToImageRenderer.kt',
    ).readAsStringSync();
    final sandbox = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/SandboxBridge.kt',
    ).readAsStringSync();
    expect(fs, contains('fail("Недопустимый параметр")'));
    expect(fs, isNot(contains('Ошибка файловой операции:')));
    expect(fs, isNot(contains('Синхронизация не удалась:')));
    expect(shell, contains('onResult(false, "Не удалось запросить разрешение Stellar")'));
    expect(shell, isNot(contains('Не удалось запросить разрешение Stellar:')));
    expect(shizuku, contains('onResult(false, "Не удалось запросить разрешение Shizuku")'));
    expect(shizuku, isNot(contains('Не удалось запросить разрешение Shizuku:')));
    expect(renderer, contains('Не удалось отрисовать или сохранить изображение'));
    expect(renderer, isNot(contains('Не удалось отрисовать или сохранить изображение:')));
    expect(sandbox, isNot(contains('failure(e.message ?: e.javaClass.simpleName)')));
    expect(sandbox, contains('safeSandboxError(e, "Не удалось выполнить операцию песочницы")'));
  });


  test('agent bridge platform and memory errors are formatted before return', () {
    final bridge = File('lib/services/agent_bridge.dart').readAsStringSync();
    expect(bridge, contains('FriendlyError.format(e.message ?? e.code).message'));
    expect(bridge, isNot(contains('throw AgentBridgeException(e.message ?? e.code)')));
    expect(bridge, isNot(contains('error: e.message);')));
    expect(bridge, isNot(contains('MemoryWriteResult.failure(e.message)')));
    expect(bridge, contains('FriendlyError.format(e.toString()).message'));
  });

  test('Android notification UI strings are Russian and contain no missing-translation fallback', () {
    final nativeRoot = Directory('android/app/src/main/kotlin');
    expect(nativeRoot.existsSync(), isTrue,
        reason: 'Android native source directory must be present for this audit');
    final files = nativeRoot
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.kt'));
    final cjk = RegExp(r'[\u3400-\u9fff]');
    final uiCalls = RegExp(
      r'\.setContent(?:Title|Text)\s*\(\s*"((?:\\.|[^"\\])*)"',
    );
    final violations = <String>[];
    for (final file in files) {
      final source = file.readAsStringSync();
      if (source.contains('Перевод отсутствует')) {
        violations.add('${file.path}: contains missing-translation fallback');
      }
      for (final match in uiCalls.allMatches(source)) {
        final value = match.group(1)!;
        if (cjk.hasMatch(value)) {
          violations.add('${file.path}: untranslated notification text: $value');
        }
      }
    }
    expect(violations, isEmpty,
        reason: 'Native notification localization issues:\n${violations.join('\n')}');
    final bridge = File('lib/services/agent_bridge.dart').readAsStringSync();
    expect(bridge, contains("return 'Откройте Heracles, чтобы ответить на вопрос модели.';"));
    expect(bridge, contains("return 'Откройте Heracles, чтобы проверить запрос и подтвердить или отклонить действие.';"));
    expect(bridge, isNot(contains(r"return '$clipped")));

    final buildProgress = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/BuildTaskProgress.kt',
    ).readAsStringSync();
    expect(buildProgress, contains('val safeTitle = if (title.any')); 
    expect(buildProgress, contains('val safeText = if (text.any'));
    expect(buildProgress, contains('Выполняется этап сборки…'));
    expect(buildProgress, isNot(contains('AgentBuildService.progress(context, text)')));

    final backgroundChat = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentChatService.kt',
    ).readAsStringSync();
    expect(backgroundChat, contains('"step" -> "Выполняется очередной шаг задачи"'));
    expect(backgroundChat, isNot(contains(r'"step" -> "Выполняется шаг $step"')));

  });

  test('provider and integration credential field labels are Russian', () {
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    final onboarding = File('lib/screens/onboarding_wizard.dart').readAsStringSync();
    final voice = File('lib/screens/voice_settings_screen.dart').readAsStringSync();
    final robots = File('lib/screens/robot_access_screen.dart').readAsStringSync();
    final mcp = File('lib/screens/mcp_screen.dart').readAsStringSync();

    for (final source in <String>[settings, onboarding]) {
      expect(source, contains("label: 'Базовый URL'"));
      expect(source, contains("label: 'API-ключ'"));
      expect(source, isNot(contains("label: 'Base URL'")));
      expect(source, isNot(contains("label: 'API Key'")));
    }
    for (final source in <String>[onboarding, voice]) {
      expect(source, contains("label: 'Ключ API DashScope'"));
      expect(source, contains("hint: 'Ключ доступа / токен'"));
      expect(source, isNot(contains("hint: 'Access Key / Token'")));
      expect(source, contains("label: 'ID приложения'"));
      expect(source, contains("label: 'Токен доступа'"));
      expect(source, contains("label: 'ID ресурса'"));
      expect(source, isNot(contains("label: 'DashScope API Key'")));
      expect(source, isNot(contains("label: 'Access Token'")));
    }
    for (final label in <String>[
      "label: 'Секрет приложения'",
      "label: 'Секрет клиента'",
      "label: 'Токен бота'",
    ]) {
      expect(robots, contains(label), reason: label);
    }
    expect(robots, isNot(contains("label: 'App Secret'")));
    expect(robots, isNot(contains("label: 'ClientSecret'")));
    expect(robots, isNot(contains("label: 'Bot Token'")));
    expect(mcp, contains("label: 'Команда (stdio)'"));
    expect(mcp, contains("label: 'URL (HTTP)'"));
    expect(mcp, isNot(contains("label: 'command（stdio）'")));
    expect(mcp, isNot(contains("label: 'url（http）'")));
  });

}), '')).join('\\n');
        for (final sink in literalUiSinks) {
          for (final match in sink.allMatches(source)) {
            final value = match.group(1) ?? '';
            if (cjk.hasMatch(value)) {
              final line = source.substring(0, match.start).split('\\n').length;
              violations.add(file.path + ':' + line.toString() + ': ' + value);
            }
          }
        }
      }
    }
    final strings = File('android/app/src/main/res/values/strings.xml');
    if (strings.existsSync()) {
      final source = strings.readAsStringSync();
      final stringElements = RegExp(r'<string\\b[^>]*>([\\s\\S]*?)</string>').allMatches(source);
      for (final match in stringElements) {
        final value = match.group(1) ?? '';
        if (cjk.hasMatch(value)) violations.add('strings.xml: ' + value);
      }
    }
    expect(violations, isEmpty, reason: 'Raw Chinese in native UI sinks/resources:\\n' + violations.join('\\n'));
  });

  test('provider test results and model catalog hints use Russian translations', () {
    setAppLocale('ru');
    expect(
      tr('上下文窗口，如 1M / 128K / 131072（默认 {placeholder}）',
          args: {'placeholder': 'Авто'}),
      'Контекстное окно, например 1M / 128K / 131072 (по умолчанию Авто)',
    );
    expect(
      tr('最大输出，如 32K / 32768（默认 {placeholder}）',
          args: {'placeholder': '16384'}),
      'Максимальный вывод, например 32K / 32768 (по умолчанию 16384)',
    );
    final providerTest = File('lib/widgets/provider_test_button.dart')
        .readAsStringSync();
    for (final sink in <String>[
      "tr('先填 Base URL 和模型名')",
      "tr('✅ 连接成功，模型回：{echo}', args: {",
      "tr('❌ API Key 不对或无权限（{status}）', args: {'status': res.statusCode})",
      "tr('❌ 路径不对（404）—— 请检查 Base URL 与协议类型')",
      "tr('❌ HTTP {status}：{snippet}', args: {'status': res.statusCode, 'snippet': FriendlyError.format(snippet).message})",
      "tr('TLS 握手被中断（若开着 VPN/代理，建议切节点或给该域名直连后重试）')",
      "tr('❌ 连不上：{hint}', args: {'hint': hint})",
    ]) {
      expect(providerTest, contains(sink), reason: sink);
    }
    final modelCatalog = File('lib/widgets/model_catalog_row.dart')
        .readAsStringSync();
    expect(modelCatalog, contains("tr('上下文窗口，如 1M / 128K / 131072（默认 {placeholder}）'"));
    expect(modelCatalog, contains("tr('最大输出，如 32K / 32768（默认 {placeholder}）'"));
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    expect(settings, contains("name: 'Qwen'"));
    expect(settings, contains("name: 'Zhipu AI'"));
    expect(settings, isNot(contains('通义千问')));
    expect(settings, isNot(contains('智谱')));
  });

  test('critical agent and background user-facing copy stays Russian', () {
    final localAgent = File('lib/services/local_agent.dart')
        .readAsStringSync()
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    final background = File('lib/background/agent_background_entry.dart')
        .readAsStringSync()
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    final forbidden = <String>[
      '请默认使用简体中文回复用户',
      '我先看看工作区里有什么',
      '工具调用预算已用',
      '模型 \$from 失败，已自动切换到',
      '后台保护未能启动',
      '这个任务上次在',
      '没有可用的模型配置（请先设置 API Key 与模型）',
    ];
    for (final phrase in forbidden) {
      expect(localAgent.contains(phrase), isFalse, reason: phrase);
      expect(background.contains(phrase), isFalse, reason: phrase);
    }
    expect(localAgent, contains('По умолчанию отвечай пользователю на русском языке'));
    expect(localAgent, contains('Сначала посмотрю, что находится в рабочей области'));
    expect(localAgent, contains('Использовано вызовов инструментов'));
    expect(background, contains('【Продолжение задачи】'));
    expect(background, contains('Нет доступной конфигурации модели'));
  });


  test('settings and decision model labels are Russian', () {
    final settings = File('lib/models/settings.dart').readAsStringSync();
    final jev = File('lib/models/jev.dart').readAsStringSync();
    final userFacingLabels = <String>[
      'Ручное подтверждение', 'Автоматически в рабочей области', 'Полный доступ',
      'Китайский', 'Английский', 'Светлая', 'Тёмная', 'Чёрно-белая',
      'Мягкая дымка', 'Северное сияние', 'Краткий', 'Стандартный',
      'Подробный', 'Отправить в очередь', 'Прервать и отправить',
      'Низкий', 'Высокий', 'Максимальный', 'Спрашивать каждый раз',
      'Всегда без подтверждения',
    ];
    for (final label in userFacingLabels) {
      expect(settings.contains(label), isTrue, reason: label);
    }
    expect(jev, contains("'Облако'"));
    expect(jev, contains("'Локальная 0,8B'"));
    expect(jev, contains("'Локальная 2B'"));
    expect(jev, contains('Обоснование из рассуждения модели решений'));
    expect(settings.contains("manual('手动审批'"), isFalse);
    expect(jev.contains("JevSource.cloud => '云端'"), isFalse);
  });

  test('user-visible local-agent summaries use Russian copy', () {
    final source = File('lib/services/local_agent.dart').readAsStringSync();
    for (final phrase in <String>[
      '任务被用户取消',
      '已用 \$tokensSpent / \$tokenLimit token',
      '连续 \$noProgressStreak 轮没有进展',
      '审批超时未决定，按拒绝处理',
      'Android 后台运行时限已到，任务已暂停。',
    ]) {
      expect(source.contains(phrase), isFalse, reason: phrase);
    }
    expect(source, contains('Задача отменена пользователем'));
    expect(source, contains('Использовано токенов: \$tokensSpent'));
    expect(source, contains('Истёк срок подтверждения; действие отклонено'));
  });


  test('attachment and automation service messages are Russian', () {
    final attachment = File('lib/services/attachment_text.dart').readAsStringSync();
    final automation = File('lib/services/automation_runner.dart').readAsStringSync();
    for (final phrase in <String>[
      '没有发送：本轮附件总量已达上限',
      '是空文件，没有发送',
      '无法直接读取内容',
      '没有可提取的文字',
      '写入任务清单失败',
      '任务不存在（可能已被删除）',
      '同一任务正在执行，本次跳过',
      '执行时异常：',
    ]) {
      expect(attachment.contains(phrase), isFalse, reason: phrase);
      expect(automation.contains(phrase), isFalse, reason: phrase);
    }
    expect(attachment, contains('достигнут лимит вложений'));
    expect(attachment, contains('Не удалось прочитать вложение'));
    expect(automation, contains('Задача отключена и не будет выполнена'));
    expect(automation, contains('Исключение во время выполнения'));
  });

  test('settings, goal, sub-agent and bot service copy stays Russian', () {
    final settings = File('lib/services/device_settings_capability.dart').readAsStringSync();
    final goals = File('lib/services/goal_service.dart').readAsStringSync();
    final subAgents = File('lib/services/sub_agent_controller.dart').readAsStringSync();
    final bots = File('lib/services/bot_service.dart').readAsStringSync();
    for (final phrase in <String>[
      '当前运行环境没有挂载实时设置控制器',
      '已将外观切换为',
      '轮次预算用尽，等你决定',
      '面向用户的解释、步骤、判据、证据和阻塞原因必须用俄语',
      '子代理服务未就绪',
      '请启用子代理并切换回原模型后恢复',
      '早上好，Heracles 在线待命中',
      '请先在 Heracles 设置中配置可用的模型与 API Key',
      '该操作需要你确认后才能继续',
    ]) {
      expect(settings.contains(phrase), isFalse, reason: phrase);
      expect(goals.contains(phrase), isFalse, reason: phrase);
      expect(subAgents.contains(phrase), isFalse, reason: phrase);
      expect(bots.contains(phrase), isFalse, reason: phrase);
    }
    expect(settings, contains('В текущем окружении не подключён контроллер настроек'));
    expect(goals, contains('Все объяснения для пользователя'));
    expect(subAgents, contains('Сервис дочерних агентов не готов'));
    expect(bots, contains('Доброе утро! Heracles на связи.'));
  });

  test('long session paging notices are localized in Russian', () {
    setAppLocale('ru');
    expect(
      tr(
        '（会话记录超过通道 1MB 上限：仅为省内存加载了最近 {count} 条；更早的消息仍在磁盘上，可继续加载。）',
        args: {'count': 200},
      ),
      'Показаны последние 200 записей истории, чтобы снизить расход памяти. Более ранние сообщения сохранены на диске и доступны для загрузки.',
    );
    expect(
      tr('（通道不支持尾部读取且记录超过 1MB：当前显示的是前 1MB 的末尾，**最新消息可能未显示**；请升级 App。）'),
      contains('последние сообщения могли не отобразиться'),
    );
    expect(
      tr('通道不支持尾部读取（旧宿主），且会话超过通道 1MB 上限：当前只拿到前 1MB，**最新消息可能未显示**。请升级 App 后重新打开会话。'),
      contains('последние сообщения могли не отобразиться'),
    );
    expect(
      tr(
        '通道不支持尾部读取（旧宿主）：仅为省内存加载了最近 {count} 条；更早的消息仍在磁盘上。',
        args: {'count': 200},
      ),
      contains('Загружены последние 200 записей'),
    );
    expect(
      tr(
        '（通道不支持尾部读取（旧宿主）：仅为省内存加载了最近 {count} 条；更早的消息仍在磁盘上。）',
        args: {'count': 200},
      ),
      contains('последние 200 записей'),
    );
  });

  test('skill installer outcomes and voice download notes stay Russian', () {
    setAppLocale('ru');
    expect(
      trUserMessage('拿不到技能目录（宿主未返回全局技能路径）'),
      'Не удалось получить каталог навыков: хост не вернул глобальный путь.',
    );
    expect(trUserMessage('一个文件都没读出来'), 'Не удалось прочитать ни одного файла.');
    expect(trUserMessage('没有可安装的技能文件'), 'Нет файлов навыка для установки.');
    expect(trUserMessage('认不出这是技能包'), 'Не удалось распознать пакет навыка.');

    final voice = File('lib/services/voice_service.dart').readAsStringSync()
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    expect(voice, contains(r"note: '${tr('正在下载')} ${f.name}',"));
    expect(voice, isNot(contains(r"note: '正在下载 ${f.name}',")));
  });

  test('terminal and file-preview user-facing messages are Russian', () {
    setAppLocale('ru');
    final terminal = File('lib/widgets/terminal_sheet.dart').readAsStringSync();
    final htmlPreview = File('lib/widgets/html_preview_view.dart').readAsStringSync();
    final filePreview = File('lib/widgets/file_preview_body.dart').readAsStringSync();

    for (final phrase in <String>[
      '内置终端命令：',
      '清屏',
      '恢复默认配色',
      '已切换配色：',
      '无效色号：',
      "name: '默认'",
      "name: '琥珀'",
      "name: '极简白'",
    ]) {
      expect(terminal.contains(phrase), isFalse, reason: phrase);
    }
    expect(terminal, contains('Встроенные команды терминала:'));
    expect(terminal, contains('Палитра изменена:'));
    expect(htmlPreview, contains("stripped.isEmpty ? tr('（空 HTML 页面）')"));
    expect(
      tr('已显示前 {shown} 页（共 {total} 页）', args: {'shown': 2, 'total': 8}),
      'Показаны первые 2 стр. из 8',
    );
    expect(tr('已保存：{name}', args: {'name': 'report.pdf'}), 'Сохранено: report.pdf');
    expect(trUserMessage('文件路径为空'), 'Путь к файлу не указан');
    expect(
      trUserMessage('复杂版式文件暂不支持原排版导出 PDF，可直接分享原文件'),
      'Экспорт PDF с сохранением сложной вёрстки пока не поддерживается. Можно поделиться исходным файлом.',
    );
    expect(trUserMessage('当前文件类型不支持按文本导出 PDF，可直接分享原文件'),
        'Этот тип файла нельзя экспортировать в PDF как текст. Можно поделиться исходным файлом.');
    expect(trUserMessage('分享失败'), 'Не удалось поделиться файлом');
    expect(trUserMessage('当前文件不支持导出 PDF'), 'Экспорт PDF для этого файла не поддерживается');
    expect(trUserMessage('生成 PDF 失败'), 'Не удалось создать PDF');
    expect(trUserMessage('保存 PDF 失败'), 'Не удалось сохранить PDF');
    expect(filePreview, contains("tr('已显示前 {shown} 页（共 {total} 页）'"));
    expect(filePreview, contains("tr('已保存：{name}'"));
  });


  test('device extension and browser capability responses are Russian', () {
    final extensions =
        File('lib/services/device_extra_capabilities.dart').readAsStringSync();
    final browser =
        File('lib/services/device_browser_capability.dart').readAsStringSync();
    for (final phrase in <String>[
      '读取剪贴板失败',
      '写入剪贴板失败',
      '当前没有已安装的技能',
      '当前没有已连接的 MCP 服务器',
      '内置浏览器尚未打开',
      '当前没有捕获到 JS 控制台错误日志',
    ]) {
      expect(extensions.contains(phrase) || browser.contains(phrase), isFalse,
          reason: phrase);
    }
    for (final phrase in <String>[
      'Не удалось прочитать буфер обмена',
      'Буфер обмена обновлён',
      'Установленные навыки отсутствуют',
      'Нет подключённых MCP-серверов',
    ]) {
      expect(extensions, contains(phrase), reason: phrase);
    }
    expect(browser, contains('Встроенный браузер не открыт'));
    expect(browser, contains('Ошибок консоли JavaScript пока нет'));
  });


  test('meeting participant failures use friendly Russian formatting', () {
    final source = File('lib/meeting/workspace.dart').readAsStringSync();
    expect(source, contains('FriendlyError.format(s["failed"][m.id].toString()).message'));
    expect(source, isNot(contains(': s["failed"][m.id] ??')));
  });

  test('meeting organization validation errors use friendly Russian formatting', () {
    final source = File('lib/meeting/organization.dart').readAsStringSync();
    expect(source, contains('FriendlyError.format(error.message.toString()).message'));
    expect(source, isNot(contains('tr(error.message)')));
  });

  test('decision and workspace file errors are formatted before display', () {
    final decision = File('lib/widgets/decision_panel.dart').readAsStringSync();
    expect(decision, contains('FriendlyError.format(jev.lastError!).message'));
    final workspace = File('lib/widgets/workspace_files_sheet.dart').readAsStringSync();
    expect(workspace, contains('FriendlyError.format(err).message'));
  });

  test('chat-plus, GitHub clone and cron errors use the shared Russian formatter', () {
    final githubConnect = File('lib/widgets/github_connect_sheet.dart').readAsStringSync();
    expect(githubConnect, contains('FriendlyError.format(r.reason).message'));
    expect(githubConnect, contains('FriendlyError.format((result as GitHubAuthFailure).reason).message'));
    expect(githubConnect, isNot(contains('_error = (result as GitHubAuthFailure).reason;')));
    expect(githubConnect, isNot(contains('_error = r.reason;')));
    final plus = File('lib/widgets/chat_plus_sheet.dart').readAsStringSync();
    expect(plus, contains('FriendlyError.format(e.toString()).message'));
    expect(plus, contains('FriendlyError.format(snap.error!).message'));
    expect(plus, isNot(contains(r"_filesError = '$e';")));
    expect(plus, isNot(contains(r"_skillsError = '$e';")));
    expect(plus, isNot(contains(r"_mcpsError = '$e';")));
    final git = File('lib/widgets/github_repo_sheet.dart').readAsStringSync();
    expect(git, contains('FriendlyError.format(r.reason).message'));
    final automation = File('lib/widgets/automation_task_sheet.dart').readAsStringSync();
    expect(automation, contains('FriendlyError.format(e.message.toString()).message'));
  });

  test('remaining dynamic preview and automation failures are localized', () {
    final preview = File('lib/widgets/file_preview_body.dart').readAsStringSync();
    expect(preview, contains('FriendlyError.format(data.error!).message'));
    final wiring = File('lib/services/automation_wiring.dart').readAsStringSync();
    expect(wiring, contains('FriendlyError.format(reason).message'));
    final search = File('lib/screens/search_settings_screen.dart').readAsStringSync();
    expect(search, contains('FriendlyError.format(e.toString()).message'));
    expect(search, isNot(contains(r"FriendlyError.format(trUserMessage('$e')).message")));
  });

  test('critical service outputs contain no executable Chinese strings', () {
    final paths = <String>[
      'lib/services/agent_background_client.dart',
      'lib/services/attachment_text.dart',
      'lib/services/automation_schedule_math.dart',
      'lib/services/automation_wiring.dart',
      'lib/services/background_protection.dart',
      'lib/services/config_backup_service.dart',
      'lib/services/custom_mode_store.dart',
      'lib/services/device_extra_capabilities.dart',
      'lib/services/foreground_ticker.dart',
      'lib/services/group_chat_store.dart',
      'lib/services/history_rows_loader.dart',
      'lib/services/image_input.dart',
      'lib/services/jev_service.dart',
      'lib/services/run_request_compose.dart',
      'lib/services/search_config_service.dart',
      'lib/services/skill_installer.dart',
      'lib/services/streaming_buffer_store.dart',
      'lib/services/usage_math.dart',
      'lib/services/voice_cloud_asr.dart',
      'lib/services/voice_input.dart',
      'lib/services/voice_tts.dart',
    ];
    for (final path in paths) {
      final source = File(path)
          .readAsStringSync()
          .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
      final executable = source
          .split('\n')
          .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
          .join('\n');
      expect(
        RegExp(r'[\u3400-\u9fff]').hasMatch(executable),
        isFalse,
        reason: '$path contains untranslated executable Chinese text',
      );
    }
  });

  test('critical widget error and status outputs stay Russian', () {
    final codeEditor = File('lib/widgets/code_editor_view.dart').readAsStringSync();
    expect(codeEditor, contains('FriendlyError.format(raw['));
    expect(codeEditor, contains('Канал записи недоступен'));
    expect(codeEditor, isNot(contains("?? '保存失败'")));

    final preview = File('lib/widgets/file_preview_body.dart').readAsStringSync();
    expect(preview, contains('FriendlyError.format(e.toString()).message'));
    expect(preview, contains('Экспорт этого файла в PDF не поддерживается'));

    final toolCard = File('lib/widgets/v04_tool_card.dart').readAsStringSync();
    expect(toolCard, contains("_row(h, 'Результат'"));
    expect(toolCard, contains('FriendlyError.format(first.isEmpty ? r : first).message'));

    final subAgent = File('lib/widgets/subagent_card.dart').readAsStringSync();
    expect(subAgent, contains('Сводка недоступна на русском языке'));
    expect(subAgent, contains('_safeSubAgentSummary(item.summary)'));
  });

  test('open-source license metadata labels are Russian', () {
    final data = File('lib/data/open_source_licenses.dart').readAsStringSync();
    final metadata = data
        .split('\n')
        .where((line) => line.trimLeft().startsWith('origin:') || line.trimLeft().startsWith('note:'))
        .join('\n');
    expect(RegExp(r'[\u3400-\u9fff]').hasMatch(metadata), isFalse);
    expect(metadata, contains('Клиентская часть'));
    expect(metadata, contains('Транзитивная зависимость'));
    final generator = File('tool/generate_oss_licenses.py').readAsStringSync();
    expect(generator, contains("tags.append('Клиентская часть')"));
    expect(generator, contains("origin[dep] = 'Транзитивная зависимость'"));
  });

  test('approval and workbench visible labels are Russian', () {
    final approval = File('lib/widgets/bw_approval.dart').readAsStringSync();
    expect(approval, contains('Удалять и перемещать любые файлы'));
    expect(approval, contains('Запрос закрыт и считается отклонённым'));
    expect(approval, isNot(contains('tr(line)')));
    expect(approval, isNot(contains('tr(descriptions[mode]!)')));
    expect(approval, isNot(contains('tr(kApprovalDismissedToast)')));
    expect(approval, isNot(contains('· 直接删除、移动任意文件')));
    final pane = File('lib/widgets/workbench_pane.dart').readAsStringSync();
    expect(pane, contains("'Файлы'"));
    expect(pane, contains("'Браузер'"));
    expect(pane, contains("'Терминал'"));
    expect(pane, contains("'Команда'"));
    final step = File('lib/widgets/stream_step.dart').readAsStringSync();
    expect(step, contains("step.title == 'Вывод текущего раунда'"));
    expect(step, contains("step.title == '本轮输出'"));
  });

  test('first-run tutorial is Russian and native route labels stay compatible', () {
    final tutorial = File('lib/screens/tutorial_screen.dart').readAsStringSync();
    expect(tutorial, contains('Поручите задачу ассистенту'));
    expect(tutorial, contains('Ассистент может управлять телефоном'));
    expect(tutorial, isNot(contains('把任务交给它')));
    expect(tutorial, isNot(contains('也能直接操作手机')));
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    expect(settings, contains("(_diag['route'] as String?) == 'Нет'"));
    expect(settings, contains("(_diag['route'] as String?) == '无'"));
  });

  test('default workspace label is Russian and legacy display names migrate', () {
    final registry = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/WorkspaceRegistry.kt',
    ).readAsStringSync();
    expect(registry, contains('APP_WORKSPACE_NAME = "Рабочая область по умолчанию"'));
    expect(registry, contains('storedName == LEGACY_APP_WORKSPACE_NAME'));
    expect(registry, contains('LEGACY_APP_WORKSPACE_NAME = "默认工作区"'));
    final model = File('lib/models/workspace.dart').readAsStringSync();
    expect(model, contains("name == 'Рабочая область по умолчанию'"));
    expect(model, contains("name == '默认工作区'"));
    final bot = File('lib/services/bot_service.dart').readAsStringSync();
    expect(bot, contains("name == 'Рабочая область по умолчанию'"));
    expect(bot, contains("name == '默认工作区'"));
  });

  test('native workspace, shell and skill bridge messages are Russian', () {
    final paths = <String>[
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceFs.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShell.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DevicePermissionChecker.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShellManager.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/SkillsBridge.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/MemoryStore.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/MeetingService.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentBuildService.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentSummaryHistory.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/McpConfigBridge.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/ShizukuManager.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceHealth.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/WirelessPairingService.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/IslandOverlay.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/FileSharePdfBridge.kt',
    ];
    for (final path in paths) {
      final source = File(path)
          .readAsStringSync()
          .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
      final executable = source
          .split('\n')
          .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
          .join('\n');
      expect(
        RegExp(r'[\u3400-\u9fff]').hasMatch(executable),
        isFalse,
        reason: '$path still contains Chinese executable text',
      );
    }
    final deviceChannel = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceChannel.kt',
    ).readAsStringSync();
    expect(deviceChannel, contains('Heracles ждёт подтверждения действия.'));
    expect(deviceChannel, contains(r'Внутренняя ошибка канала устройства (${e.javaClass.simpleName})'));
    final deviceChannelUiFailures = deviceChannel
        .split('\n')
        .where((line) => line.contains('failure(') || line.contains('reply('))
        .join('\n');
    expect(deviceChannelUiFailures, isNot(contains(r'${e.message}')));
    final deviceShellErrorSource = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShell.kt',
    ).readAsStringSync();
    expect(deviceShellErrorSource, contains(r'${e.javaClass.simpleName}'));
    expect(deviceShellErrorSource, isNot(contains(r'${e.message}')));
    expect(deviceChannel, isNot(contains('模型在等你确认一个操作')));
    final folderPicker = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/FolderPickerBridge.kt',
    ).readAsStringSync();
    expect(folderPicker, contains('Heracles может читать и записывать только в настоящую папку рабочей области.'));
    expect(folderPicker, isNot(contains('请选择「内部存储」里的一个子文件夹')));
    final camera = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/CameraBridge.kt',
    ).readAsStringSync();
    expect(camera, contains('Не удалось открыть камеру. Проверьте разрешение'));
    expect(camera, isNot(contains('无法打开相机')));
    final agentChat = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentChatService.kt',
    ).readAsStringSync();
    final agentChatCode = agentChat
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    for (final oldMessage in <String>[
      '任务执行中',
      '正在处理…',
      '全部暂停',
      '任务完成',
      '任务失败：',
      '网络中断，等待重试…',
      '有操作需要你确认',
      '任务需要屏幕操作，等你解锁后继续',
    ]) {
      expect(agentChatCode, isNot(contains(oldMessage)), reason: oldMessage);
    }
    expect(agentChatCode, contains('Выполнение задачи'));
    expect(agentChatCode, contains(r'"step" -> "Выполняется очередной шаг задачи"'));
    expect(agentChatCode, contains(r'"failed" -> "Задача завершилась с ошибкой"'));
    expect(agentChatCode, contains(r'"network_wait" -> "Соединение потеряно; ожидание повтора…"'));
    expect(agentChatCode, isNot(contains(r'"failed" -> "Ошибка задачи: $msg"')));
    expect(agentChatCode, isNot(contains(r'"network_wait" -> if (msg.isNotEmpty()) msg')));
    expect(agentChatCode, contains('Задача завершена'));
    final deviceShell = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShell.kt',
    ).readAsStringSync();
    expect(deviceShell, contains('Команда отменена до запуска'));
    expect(deviceShell, isNot(contains('命令在启动前已取消')));
  });

  test('device capabilities has no executable Chinese UI/tool-result strings', () {
    final source = File('lib/services/device_capabilities.dart')
        .readAsStringSync()
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
    final executable = source
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    expect(
      RegExp(r'[\u3400-\u9fff]').hasMatch(executable),
      isFalse,
      reason: 'Executable device capability strings must be Russian; '
          'Chinese is allowed only in comments/documentation.',
    );
  });

  test('device capability responses use Russian wording', () {
    final source =
        File('lib/services/device_capabilities.dart').readAsStringSync();
    for (final phrase in <String>[
      '无障碍观察没有返回界面 XML。',
      '动作已执行。',
      '请把这条报给开发者',
      '读取二进制失败（通道未返回 bytes）',
      '当前环境不支持二进制读取（通道缺失）',
      '命令为空。',
      'Run 已取消，设备命令未启动。',
      '沙箱拒绝了这次执行',
      '搜索服务返回空结果（没有可用条目）。',
      'URL 里没有主机名',
      '文件不存在：',
      '命令**根本没有执行**',
      '宿主没有返回全局技能目录',
      '⚠️ 输出已截断',
      '手机接管通道失败（无错误详情）。',
      '设备通道返回了失败，但没有给出原因',
      r"'文件太大（${_formatSize(size)}，上限 '",
      '已发送通知',
      '发送通知失败（原因未知）',
      '当前环境不支持本地通知（通道缺失）',
      '已记入',
    ]) {
      expect(source, isNot(contains(phrase)), reason: phrase);
    }
    for (final phrase in <String>[
      'Средство наблюдения доступности не вернуло XML интерфейса.',
      'Действие выполнено.',
      'Ответ канала exec.run имеет неверный формат: отсутствует код завершения. Сообщите об этом разработчику.',
      'Не удалось прочитать двоичные данные',
      'Текущая среда не поддерживает чтение двоичных данных',
      'Команда не должна быть пустой.',
      'Запуск отменён: команда на устройстве не выполнялась.',
      'Песочница отклонила выполнение',
      'Поисковая служба вернула пустой результат.',
      'В URL отсутствует имя хоста',
      'Файл не найден:',
      'Удалено:',
      'Команда **вообще не запускалась**.',
      'Хост не вернул общий каталог навыков',
      '⚠️ Вывод обрезан:',
      'Не удалось управлять телефоном: канал не вернул подробности ошибки.',
      'Канал устройства сообщил об ошибке',
      'Файл слишком большой (',
      'Уведомление отправлено',
      'Не удалось отправить уведомление: причина неизвестна.',
      'Текущая среда не поддерживает локальные уведомления: канал недоступен.',
      'Сохранено в памяти',
    ]) {
      expect(source, contains(phrase), reason: phrase);
    }
  });


  test('chat screen sanitizes exception messages before Russian interpolation', () {
    final source = File('lib/screens/chat_screen.dart').readAsStringSync();
    expect(source, isNot(contains("args: {'error': e}")));
    expect(
      source.split("args: {'error': FriendlyError.format(e.toString()).message}").length - 1,
      6,
      reason: 'All six error interpolations across five catch blocks must translate dynamic exception text.',
    );
    expect(source, contains('String? _localizedToolResult(String? result, bool? ok)'));
    expect(source, contains("decoded['ok'] == false"));
    expect(source, contains("result: _localizedToolResult(e.result ?? 'Ошибка выполнения инструмента', e.ok)"));
  });

  test('tutorial page titles and body copy are direct Russian copy', () {
    expect(kTutorialPages, isNotEmpty);
    final source = File('lib/screens/tutorial_screen.dart').readAsStringSync();
    expect(source, contains('page.title,'));
    expect(source, contains('page.body,'));
    expect(source, isNot(contains('tr(page.title)')));
    expect(source, isNot(contains('tr(page.body)')));
    for (final page in kTutorialPages) {
      expect(
        RegExp(r'[\u0400-\u04ff]').hasMatch(page.title),
        isTrue,
        reason: 'Tutorial title must contain Russian text: ${page.title}',
      );
      expect(
        RegExp(r'[\u0400-\u04ff]').hasMatch(page.body),
        isTrue,
        reason: 'Tutorial body must contain Russian text: ${page.body}',
      );
      expect(RegExp(r'[\u3400-\u9fff]').hasMatch(page.title), isFalse);
      expect(RegExp(r'[\u3400-\u9fff]').hasMatch(page.body), isFalse);
    }
  });


  test('JEV server diagnostic messages are sanitized before Russian UI display', () {
    setAppLocale('ru');
    final source = File('lib/screens/jev_settings_screen.dart').readAsStringSync();
    expect(source, contains("trUserMessage(d.serverMessage ?? '—')"));
    expect(source, isNot(contains(r"message：${d.serverMessage")));
    expect(
      trUserMessage('未知的服务器错误内容'),
      'Операция не выполнена',
    );
    expect(RegExp(r'[\u3400-\u9fff]').hasMatch(
      trUserMessage('未知的服务器错误内容'),
    ), isFalse);
  });


  test('screens sanitize raw exceptions before displaying dynamic errors', () {
    final expected = <String, List<String>>{
      'lib/screens/mcp_screen.dart': [
        'FriendlyError.format(trUserMessage(e.toString())).message',
      ],
      'lib/screens/onboarding_wizard.dart': [
        r"FriendlyError.format(trUserMessage('$e')).message",
      ],
      'lib/screens/robot_access_screen.dart': [
        r"FriendlyError.format(trUserMessage('$e')).message",
      ],
      'lib/screens/search_settings_screen.dart': [
        'FriendlyError.format(e.toString()).message',
      ],
      'lib/screens/settings_screen.dart': [
        r"FriendlyError.format(trUserMessage('$e')).message",
      ],
      'lib/screens/jev_settings_screen.dart': [
        r"failureMessage: FriendlyError.format(e.toString()).message",
      ],
    };
    for (final entry in expected.entries) {
      final source = File(entry.key).readAsStringSync();
      for (final expression in entry.value) {
        expect(source, contains(expression),
            reason: '${entry.key} must sanitize dynamic exception output');
      }
    }
    final mcp = File('lib/screens/mcp_screen.dart').readAsStringSync();
    final onboarding = File('lib/screens/onboarding_wizard.dart').readAsStringSync();
    final robot = File('lib/screens/robot_access_screen.dart').readAsStringSync();
    final search = File('lib/screens/search_settings_screen.dart').readAsStringSync();
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    final jev = File('lib/screens/jev_settings_screen.dart').readAsStringSync();
    final voice = File('lib/screens/voice_settings_screen.dart').readAsStringSync();
    expect(mcp, isNot(contains('_error = e.toString();')));
    expect(onboarding, isNot(contains(r"_sandboxError = '$e';")));
    expect(robot, isNot(contains(r"_qrStatus = '$e';")));
    expect(search, isNot(contains('_readError = e.toString();')));
    expect(settings, isNot(contains(r"_memoryFileError = '$e';")));
    expect(settings, isNot(contains(r"MemoryScopeSnapshot.error('$e')")));
    expect(jev, isNot(contains(r"failureMessage: '$e'")));
    expect(onboarding, contains('FriendlyError.format(trUserMessage(st.termuxError)).message'));
    expect(robot, contains('FriendlyError.format(trUserMessage(r.message)).message'));
    expect(voice, contains('FriendlyError.format(trUserMessage(state.error!)).message'));
    expect(voice, contains('FriendlyError.format(trUserMessage(_voice.prepareError!)).message'));
    expect(onboarding, contains(r"FriendlyError.format(trUserMessage('$e')).message"));
    expect(onboarding, contains("FriendlyError.format(trUserMessage(st.termuxError)).message"));
    expect(search, contains("FriendlyError.format(e.toString()).message"));
    expect(settings, contains("FriendlyError.format(trUserMessage(e.message)).message"));
    expect(settings, contains(r"FriendlyError.format(trUserMessage('$e')).message"));
    final capabilities = File('lib/services/device_capabilities.dart').readAsStringSync();
    final automationWiring = File('lib/services/automation_wiring.dart').readAsStringSync();
    expect(capabilities, contains("import '../i18n/l10n.dart';"));
    expect(capabilities, contains(r"${trUserMessage(_humanize(e))}"));
    expect(capabilities, contains(r"${trUserMessage(e.toString())}"));
    expect(capabilities, isNot(contains('Глобальная памятьпамять')));
    expect(automationWiring, contains('FriendlyError.format(reason).message'));
  });

  test('native meeting service errors never expose raw exception text', () {
    final source = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/MeetingService.kt',
    ).readAsStringSync();
    expect(
      source,
      contains('result.error("meeting_service", meetingServiceFailureMessage(), null)'),
    );
    expect(source, contains('Не удалось выполнить команду службы встречи'));
    expect(
      source,
      isNot(contains('result.error("meeting_service", e.message, null)')),
    );
  });


  test('native browser script errors do not expose exception details', () {
    final native = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/InAppBrowserFactory.kt',
    ).readAsStringSync();
    final browser = File('lib/widgets/in_app_browser_sheet.dart').readAsStringSync();
    expect(native, contains('result.success("__HERACLES_NATIVE_SCRIPT_ERROR__")'));
    expect(native, isNot(contains(r'result.success("ERR:${e.message}")')));
    expect(browser, contains("static const String _nativeScriptError = '__HERACLES_NATIVE_SCRIPT_ERROR__'"));
    expect(browser, contains('Не удалось выполнить действие в браузере'));
    expect(browser, contains('if (_isNativeScriptError(res)) return _scriptFailure();'));
    expect(browser, contains('if (_isNativeScriptError(result)) return _scriptFailure();'));
    expect(browser, contains('if (_isNativeScriptError(html)) return _scriptFailure();'));
  });


  test('native and platform error sinks do not expose raw exception messages', () {
    final mainActivity = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/MainActivity.kt',
    ).readAsStringSync();
    final camera = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/CameraBridge.kt',
    ).readAsStringSync();
    final picker = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/FilePickerBridge.kt',
    ).readAsStringSync();
    expect(mainActivity, contains('Не удалось открыть меню отправки'));
    expect(mainActivity, contains('Не удалось запустить системный установщик'));
    expect(mainActivity, contains('Не удалось открыть настройки разрешений'));
    expect(mainActivity, isNot(contains('e.message ?: "Не удалось поделиться"')));
    expect(mainActivity, isNot(contains(r'Не удалось запустить установщик: ${e.message}')));
    expect(camera, contains('error?.invoke("Не удалось обработать результат камеры")'));
    expect(picker, contains('error?.invoke("Не удалось обработать выбранные файлы")'));

    final update = File('lib/services/app_update_service.dart').readAsStringSync();
    final backup = File('lib/services/config_backup_service.dart').readAsStringSync();
    final capabilities = File('lib/services/device_capabilities.dart').readAsStringSync();
    final voice = File('lib/services/voice_service.dart').readAsStringSync();
    expect(update, contains('FriendlyError.format(nativeError).message'));
    expect(update, contains('FriendlyError.format(e.toString()).message'));
    expect(backup, contains('FriendlyError.format(e.toString()).message'));
    expect(capabilities, contains('FriendlyError.format(e.message ?? e.code).message'));
    expect(capabilities, isNot(contains(r'${e.message ?? e.code}')));
    expect(voice, contains('FriendlyError.format(e.message ?? e.type.name).message'));
    expect(voice, contains('FriendlyError.format(e.toString()).message'));
  });


  test('native voice and wireless ADB errors use safe Russian messages', () {
    final voice = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/VoiceRecorder.kt',
    ).readAsStringSync();
    final adb = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/WirelessAdbBridge.kt',
    ).readAsStringSync();
    expect(voice, contains('Не удалось открыть микрофон. Проверьте разрешение на запись звука.'));
    expect(voice, isNot(contains(r'Не удалось открыть микрофон (${e.javaClass.simpleName}:')));
    expect(adb, contains('Не удалось выполнить команду беспроводного ADB'));
    expect(adb, contains('Не удалось открыть системные настройки'));
    expect(adb, contains('ExecOut(-1, "Не удалось запустить adb", false)'));
    expect(adb, isNot(contains(r'Ошибка вызова беспроводного ADB: ${e.javaClass.simpleName}')));
  });


  test('native device health, Termux, and sandbox errors avoid raw exception text', () {
    final health = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceHealth.kt',
    ).readAsStringSync();
    final termux = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/EmbeddedTermuxRuntime.kt',
    ).readAsStringSync();
    final sandbox = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/SandboxBridge.kt',
    ).readAsStringSync();
    expect(health, contains('failure("Не удалось прочитать данные о состоянии устройства")'));
    expect(health, isNot(contains(r'e.javaClass.simpleName}: ${e.message}')));
    expect(termux, contains('Не удалось запустить Termux. Проверьте, установлен ли Termux и доступна ли среда.'));
    expect(termux, isNot(contains(r'Не удалось запустить Termux: ${e.message}')));
    expect(sandbox, contains('private fun safeSandboxError(cause: Throwable, fallback: String)'));
    expect(sandbox, contains('val code = (cause as? SandboxException)?.code'));
    expect(sandbox, isNot(contains('?.code?.takeIf { it.isNotBlank() }')));
    expect(sandbox, contains('failure(safeSandboxError(e, "Не удалось выполнить операцию песочницы"))'));
    expect(sandbox, isNot(contains('e.message ?: e.javaClass.simpleName')));
    expect(sandbox, isNot(contains(r'${e.javaClass.simpleName}: ${e.message}')));
  });


  test('native filesystem, shell, Shizuku, and renderer errors are sanitized', () {
    final fs = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceFs.kt',
    ).readAsStringSync();
    final shell = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShellManager.kt',
    ).readAsStringSync();
    final shizuku = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/ShizukuManager.kt',
    ).readAsStringSync();
    final renderer = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/HtmlToImageRenderer.kt',
    ).readAsStringSync();
    final sandbox = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/SandboxBridge.kt',
    ).readAsStringSync();
    expect(fs, contains('fail("Недопустимый параметр")'));
    expect(fs, isNot(contains('Ошибка файловой операции:')));
    expect(fs, isNot(contains('Синхронизация не удалась:')));
    expect(shell, contains('onResult(false, "Не удалось запросить разрешение Stellar")'));
    expect(shell, isNot(contains('Не удалось запросить разрешение Stellar:')));
    expect(shizuku, contains('onResult(false, "Не удалось запросить разрешение Shizuku")'));
    expect(shizuku, isNot(contains('Не удалось запросить разрешение Shizuku:')));
    expect(renderer, contains('Не удалось отрисовать или сохранить изображение'));
    expect(renderer, isNot(contains('Не удалось отрисовать или сохранить изображение:')));
    expect(sandbox, isNot(contains('failure(e.message ?: e.javaClass.simpleName)')));
    expect(sandbox, contains('safeSandboxError(e, "Не удалось выполнить операцию песочницы")'));
  });


  test('agent bridge platform and memory errors are formatted before return', () {
    final bridge = File('lib/services/agent_bridge.dart').readAsStringSync();
    expect(bridge, contains('FriendlyError.format(e.message ?? e.code).message'));
    expect(bridge, isNot(contains('throw AgentBridgeException(e.message ?? e.code)')));
    expect(bridge, isNot(contains('error: e.message);')));
    expect(bridge, isNot(contains('MemoryWriteResult.failure(e.message)')));
    expect(bridge, contains('FriendlyError.format(e.toString()).message'));
  });

  test('all native Kotlin UI sinks avoid raw Chinese literals', () {
    final root = Directory('android/app/src/main/kotlin');
    expect(root.existsSync(), isTrue);
    final files = root
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.kt'));
    final cjk = RegExp(r'[\u3400-\u9fff]');
    final literal = r'"((?:\\.|[^"\\])*)"';
    final sinks = <RegExp>[
      RegExp(r'\b(?:setTitle|setMessage|setText|setContentTitle|setContentText|setTicker|setSubText|setBigText|setAccessibilityPaneTitle|announceForAccessibility)\s*\(\s*' + literal, dotAll: true),
      RegExp(r'\bToast\s*\.\s*makeText\s*\([^,]+,\s*' + literal, dotAll: true),
      RegExp(r'\b(?:contentDescription|accessibilityPaneTitle)\s*=\s*' + literal),
      RegExp(r'\b(?:TextView|Button|TextInputLayout)\s*\([^)]*?\b(?:text|hint|contentDescription)\s*=\s*' + literal, dotAll: true),
    ];
    final violations = <String>[];
    for (final file in files) {
      final source = file.readAsStringSync()
          .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
          .split('\n')
          .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
          .join('\n');
      for (final sink in sinks) {
        for (final match in sink.allMatches(source)) {
          final value = match.group(1)!;
          if (!cjk.hasMatch(value)) continue;
          final line = source.substring(0, match.start).split('\n').length;
          violations.add(file.path + ':' + line.toString() + ': ' + value);
        }
      }
    }
    expect(
      violations,
      isEmpty,
      reason: 'Native Android UI contains untranslated Chinese literals:\n' +
          violations.take(60).join('\n'),
    );
  });
  test('Android notification UI strings are Russian and contain no missing-translation fallback', () {
    final nativeRoot = Directory('android/app/src/main/kotlin');
    expect(nativeRoot.existsSync(), isTrue,
        reason: 'Android native source directory must be present for this audit');
    final files = nativeRoot
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.kt'));
    final cjk = RegExp(r'[\u3400-\u9fff]');
    final uiCalls = RegExp(
      r'\.setContent(?:Title|Text)\s*\(\s*"((?:\\.|[^"\\])*)"',
    );
    final violations = <String>[];
    for (final file in files) {
      final source = file.readAsStringSync();
      if (source.contains('Перевод отсутствует')) {
        violations.add('${file.path}: contains missing-translation fallback');
      }
      for (final match in uiCalls.allMatches(source)) {
        final value = match.group(1)!;
        if (cjk.hasMatch(value)) {
          violations.add('${file.path}: untranslated notification text: $value');
        }
      }
    }
    expect(violations, isEmpty,
        reason: 'Native notification localization issues:\n${violations.join('\n')}');
    final bridge = File('lib/services/agent_bridge.dart').readAsStringSync();
    expect(bridge, contains("return 'Откройте Heracles, чтобы ответить на вопрос модели.';"));
    expect(bridge, contains("return 'Откройте Heracles, чтобы проверить запрос и подтвердить или отклонить действие.';"));
    expect(bridge, isNot(contains(r"return '$clipped")));

    final buildProgress = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/BuildTaskProgress.kt',
    ).readAsStringSync();
    expect(buildProgress, contains('val safeTitle = if (title.any')); 
    expect(buildProgress, contains('val safeText = if (text.any'));
    expect(buildProgress, contains('Выполняется этап сборки…'));
    expect(buildProgress, isNot(contains('AgentBuildService.progress(context, text)')));

    final backgroundChat = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentChatService.kt',
    ).readAsStringSync();
    expect(backgroundChat, contains('"step" -> "Выполняется очередной шаг задачи"'));
    expect(backgroundChat, isNot(contains(r'"step" -> "Выполняется шаг $step"')));

  });

  test('provider and integration credential field labels are Russian', () {
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    final onboarding = File('lib/screens/onboarding_wizard.dart').readAsStringSync();
    final voice = File('lib/screens/voice_settings_screen.dart').readAsStringSync();
    final robots = File('lib/screens/robot_access_screen.dart').readAsStringSync();
    final mcp = File('lib/screens/mcp_screen.dart').readAsStringSync();

    for (final source in <String>[settings, onboarding]) {
      expect(source, contains("label: 'Базовый URL'"));
      expect(source, contains("label: 'API-ключ'"));
      expect(source, isNot(contains("label: 'Base URL'")));
      expect(source, isNot(contains("label: 'API Key'")));
    }
    for (final source in <String>[onboarding, voice]) {
      expect(source, contains("label: 'Ключ API DashScope'"));
      expect(source, contains("hint: 'Ключ доступа / токен'"));
      expect(source, isNot(contains("hint: 'Access Key / Token'")));
      expect(source, contains("label: 'ID приложения'"));
      expect(source, contains("label: 'Токен доступа'"));
      expect(source, contains("label: 'ID ресурса'"));
      expect(source, isNot(contains("label: 'DashScope API Key'")));
      expect(source, isNot(contains("label: 'Access Token'")));
    }
    for (final label in <String>[
      "label: 'Секрет приложения'",
      "label: 'Секрет клиента'",
      "label: 'Токен бота'",
    ]) {
      expect(robots, contains(label), reason: label);
    }
    expect(robots, isNot(contains("label: 'App Secret'")));
    expect(robots, isNot(contains("label: 'ClientSecret'")));
    expect(robots, isNot(contains("label: 'Bot Token'")));
    expect(mcp, contains("label: 'Команда (stdio)'"));
    expect(mcp, contains("label: 'URL (HTTP)'"));
    expect(mcp, isNot(contains("label: 'command（stdio）'")));
    expect(mcp, isNot(contains("label: 'url（http）'")));
  });

}), ''))
          .join('\\n');
      for (final sink in sinks) {
        for (final match in sink.allMatches(source)) {
          final value = match.group(1)!;
          if (!cjk.hasMatch(value)) continue;
          final line = source.substring(0, match.start).split('\\n').length;
          violations.add('${file.path}:$line: $value');
        }
      }
    }
    expect(
      violations,
      isEmpty,
      reason: 'Native Android UI contains untranslated Chinese literals:\\n${violations.take(60).join('\\n')}',
    );
  });

  test('Android notification UI strings are Russian and contain no missing-translation fallback', () {
    final nativeRoot = Directory('android/app/src/main/kotlin');
    expect(nativeRoot.existsSync(), isTrue,
        reason: 'Android native source directory must be present for this audit');
    final files = nativeRoot
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.kt'));
    final cjk = RegExp(r'[\u3400-\u9fff]');
    final uiCalls = RegExp(
      r'\.setContent(?:Title|Text)\s*\(\s*"((?:\\.|[^"\\])*)"',
    );
    final violations = <String>[];
    for (final file in files) {
      final source = file.readAsStringSync();
      if (source.contains('Перевод отсутствует')) {
        violations.add('${file.path}: contains missing-translation fallback');
      }
      for (final match in uiCalls.allMatches(source)) {
        final value = match.group(1)!;
        if (cjk.hasMatch(value)) {
          violations.add('${file.path}: untranslated notification text: $value');
        }
      }
    }
    expect(violations, isEmpty,
        reason: 'Native notification localization issues:\n${violations.join('\n')}');
    final bridge = File('lib/services/agent_bridge.dart').readAsStringSync();
    expect(bridge, contains("return 'Откройте Heracles, чтобы ответить на вопрос модели.';"));
    expect(bridge, contains("return 'Откройте Heracles, чтобы проверить запрос и подтвердить или отклонить действие.';"));
    expect(bridge, isNot(contains(r"return '$clipped")));

    final buildProgress = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/BuildTaskProgress.kt',
    ).readAsStringSync();
    expect(buildProgress, contains('val safeTitle = if (title.any')); 
    expect(buildProgress, contains('val safeText = if (text.any'));
    expect(buildProgress, contains('Выполняется этап сборки…'));
    expect(buildProgress, isNot(contains('AgentBuildService.progress(context, text)')));

    final backgroundChat = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentChatService.kt',
    ).readAsStringSync();
    expect(backgroundChat, contains('"step" -> "Выполняется очередной шаг задачи"'));
    expect(backgroundChat, isNot(contains(r'"step" -> "Выполняется шаг $step"')));

  });

  test('provider and integration credential field labels are Russian', () {
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    final onboarding = File('lib/screens/onboarding_wizard.dart').readAsStringSync();
    final voice = File('lib/screens/voice_settings_screen.dart').readAsStringSync();
    final robots = File('lib/screens/robot_access_screen.dart').readAsStringSync();
    final mcp = File('lib/screens/mcp_screen.dart').readAsStringSync();

    for (final source in <String>[settings, onboarding]) {
      expect(source, contains("label: 'Базовый URL'"));
      expect(source, contains("label: 'API-ключ'"));
      expect(source, isNot(contains("label: 'Base URL'")));
      expect(source, isNot(contains("label: 'API Key'")));
    }
    for (final source in <String>[onboarding, voice]) {
      expect(source, contains("label: 'Ключ API DashScope'"));
      expect(source, contains("hint: 'Ключ доступа / токен'"));
      expect(source, isNot(contains("hint: 'Access Key / Token'")));
      expect(source, contains("label: 'ID приложения'"));
      expect(source, contains("label: 'Токен доступа'"));
      expect(source, contains("label: 'ID ресурса'"));
      expect(source, isNot(contains("label: 'DashScope API Key'")));
      expect(source, isNot(contains("label: 'Access Token'")));
    }
    for (final label in <String>[
      "label: 'Секрет приложения'",
      "label: 'Секрет клиента'",
      "label: 'Токен бота'",
    ]) {
      expect(robots, contains(label), reason: label);
    }
    expect(robots, isNot(contains("label: 'App Secret'")));
    expect(robots, isNot(contains("label: 'ClientSecret'")));
    expect(robots, isNot(contains("label: 'Bot Token'")));
    expect(mcp, contains("label: 'Команда (stdio)'"));
    expect(mcp, contains("label: 'URL (HTTP)'"));
    expect(mcp, isNot(contains("label: 'command（stdio）'")));
    expect(mcp, isNot(contains("label: 'url（http）'")));
  });

})) continue;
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

  test('dynamic service messages are translated before reaching the UI', () {
    setAppLocale('ru');
    expect(trUserMessage('没有选择任何文件'), 'Файлы не выбраны');
    expect(
      trUserMessage('金额不能小于 0'),
      'Значение не может быть меньше 0',
    );
    expect(trUserMessage('已恢复偏好设置'), 'Настройки предпочтений восстановлены');
    expect(
      trUserMessage('已恢复 3 个模型配置与偏好设置'),
      'Восстановлены настройки моделей и предпочтения: 3',
    );
    expect(
      trUserMessage('已装上「PDF export」'),
      'Навык «PDF export» установлен',
    );
    expect(
      trUserMessage('解析备份失败：invalid JSON'),
      'Не удалось разобрать резервную копию: Сообщение недоступно на русском языке',
    );
    expect(
      trUserMessage('写入技能目录失败（permission denied）'),
      'Не удалось записать в каталог навыков: Сообщение недоступно на русском языке',
    );
    expect(
      trUserMessage('Operation failed'),
      'Сообщение недоступно на русском языке',
    );
    expect(
      trUserMessage('SocketException: Connection reset'),
      'Сообщение недоступно на русском языке',
    );
    expect(
      trUserMessage('Операция завершилась успешно'),
      'Операция завершилась успешно',
    );
    expect(
      trUserMessage('Ошибка: SocketException: Connection reset'),
      'Сообщение недоступно на русском языке',
    );
    expect(
      trUserMessage('Сбой при запуске: invalid configuration'),
      'Сообщение недоступно на русском языке',
    );
  });

  test('voice and skill screens localize dynamic service errors at UI sinks', () {
    final voiceSettings = File('lib/screens/voice_settings_screen.dart')
        .readAsStringSync();
    for (final sink in <String>[
      'trUserMessage(error)',
      'trUserMessage(state.error!)',
      'trUserMessage(_voice.prepareError!)',
      'trUserMessage(result.failures.first)',
      "trUserMessage(result.message ?? tr('未知原因'))",
    ]) {
      expect(voiceSettings, contains(sink), reason: sink);
    }
    final skillsScreen = File('lib/screens/skills_screen.dart')
        .readAsStringSync();
    final settingsScreen = File('lib/screens/settings_screen.dart')
        .readAsStringSync();
    for (final sink in <String>[
      'FriendlyError.format(r.error ?? tr(\'没能打开系统授权界面\')).message',
      '_shizukuMsg = trUserMessage(r.message);',
      'trUserMessage(budget?.message ?? \'Ожидает подключения серверной части B1\')',
      'trUserMessage(snap.message ?? tr(\'暂不可用\'))',
      'trUserMessage(e.message)',
      r"trUserMessage('$e')",
      'trUserMessage(err)',
      'FriendlyError.format(r.error ?? \'Не удалось очистить\').message',
      'trUserMessage(snap.message!)',
      'FriendlyError.format(r.error ?? tr(\'保存失败\')).message',
      'FriendlyError.format(res.error ?? tr(\'分享失败\')).message',
    ]) {
      expect(settingsScreen, contains(sink), reason: sink);
    }
    for (final sink in <String>[
      'FriendlyError.format(e.toString()).message',
      'FriendlyError.format(r.error ?? tr(\'未知原因\')).message',
      'FriendlyError.format(snap.error ?? tr(\'未知原因\')).message',
      'trUserMessage(e)',
    ]) {
      expect(skillsScreen, contains(sink), reason: sink);
    }
  });

  test('feature screens localize dynamic backend errors before display', () {
    final expectedSinks = <String, List<String>>{
      'lib/screens/agent_files_screen.dart': [
        r"tr('读取失败：{error}', args: {'error': trUserMessage(error!)})",
        r"tr('出错了：{error}', args: {'error': trUserMessage(_error!)})",
      ],
      'lib/background/agent_background_entry.dart': [
        r"error: 'Ошибка фонового выполнения: ${FriendlyError.format(e.toString()).message}'",
      ],
      'lib/services/automation_runner.dart': [
        r"FriendlyError.format(out.error ?? 'Выполнение не удалось (исполнитель не указал причину)').message",
        r"FriendlyError.format(e.toString()).message",
        r"Не удалось сохранить список задач автоматизации: ${FriendlyError.format(e.toString()).message}",
      ],
      'lib/screens/automation_screen.dart': [
        r"args: {'error': FriendlyError.format(e.toString()).message}",
        r"tr('失败：{error}', args: {'error': trUserMessage(err)})",
      ],
      'lib/screens/chat_screen.dart': [
        r"FriendlyError.format(res.error ?? tr('同步失败')).message",
        r"showIosToast(context, FriendlyError.format(notice).message);",
      ],
      'lib/screens/onboarding_wizard.dart': [
        r"_voiceMsg = r.ok ? tr('语音模型已就绪') : trUserMessage(r.message ?? '语音模型初始化失败')",
        r"trUserMessage('$e')",
      ],
      'lib/screens/sandbox_screen.dart': [
        r"args: {'error': trUserMessage(st.termuxError)}",
        r"tr('失败：{error}', args: {'error': trUserMessage(r.message)})",
        r"trUserMessage(f.reason)",
        r"trUserMessage(r.message)",
      ],
      'lib/screens/jev_settings_screen.dart': [
        r"trUserMessage(reason)",
        r"trUserMessage(r.failureMessage ?? tr('本地前置检查未通过'))",
        r"trUserMessage(transport)",
        r"_modelsError = trUserMessage(e.message)",
      ],
      'lib/screens/group_chat_screen.dart': [
        r"showHToast(context, trUserMessage(m));",
      ],
      'lib/screens/robot_access_screen.dart': [
        r"r.ok ? tr('已发送') : FriendlyError.format(trUserMessage(r.message)).message",
        r"r.ok ? tr('连接成功') : FriendlyError.format(trUserMessage(r.message)).message",
      ],
      'lib/screens/wireless_adb_screen.dart': [
        r"FriendlyError.format(r.error.isEmpty ? tr('打不开系统设置页') : r.error).message",
        r"FriendlyError.format(r.error.isEmpty ? tr('没能发出配对通知') : r.error).message",
      ],
      'lib/screens/search_settings_screen.dart': [
        r"_saveMessage = r.ok ? tr('已保存') : trUserMessage(r.message)",
        r"FriendlyError.format(trUserMessage(e.toString())).message",
        r"FriendlyError.format(e.toString()).message",
      ],
      'lib/screens/mcp_screen.dart': [
        r"FriendlyError.format(r.error ?? tr('保存失败')).message",
        r"FriendlyError.format(r.error ?? tr('删除失败')).message",
      ],
    };
    for (final entry in expectedSinks.entries) {
      final source = File(entry.key).readAsStringSync();
      for (final sink in entry.value) {
        expect(source, contains(sink), reason: '${entry.key}: $sink');
      }
    }
  });

  test('visible UI sinks do not contain raw Chinese literals', () {
    // Scan every Dart source file under lib: visible strings can be rendered
    // by feature modules, dialogs, services, and shared components outside the
    // screens/widgets directories. The sink patterns below remain intentionally
    // narrow to avoid treating arbitrary Chinese data/comments as visible UI.
    final roots = <Directory>[Directory('lib')];
    final cjk = RegExp(r'[\u3400-\u9fff]');
    final literal = r"'((?:\\.|[^'\\])*)'";
    // CJK inside a Dart interpolation expression is not literal UI copy.
    // Expressions such as tr("临时团队") already resolve through the Russian
    // dictionary. Remove interpolations with a linear brace scan so nested
    // expressions cannot trigger regex backtracking.
    final sinks = <RegExp>[
      RegExp(r"\b(?:Text|SelectableText)\s*\(\s*(?:const\s*)?" + literal),
      RegExp(r"\bTextSpan\s*\([^)]*?\btext\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bTooltip\s*\([^)]*?\bmessage\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bInputDecoration\s*\([^)]*?\b(?:labelText|hintText|helperText|errorText)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      // Custom design-system fields do not pass through InputDecoration or Text.
      // Scan their string-valued labels/hints directly so future UI copy cannot
      // bypass the localization wrapper just because it uses a shared widget.
      RegExp(r"\bHTextField\s*\([^)]*?\b(?:label|hint)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bHDropdown\s*\([^)]*?\b(?:label|hint)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:_SectionLabel|SectionLabel|_groupLabel|groupLabel)\s*\(\s*(?:const\s*)?" + literal),
      RegExp(r"\b(?:CupertinoActionSheetAction|PopupMenuItem|DropdownMenuItem|MenuItemButton|MenuItem|NavigationRailDestination|FilterChip|ChoiceChip|ActionChip|InputChip)\s*\([^)]*?\b(?:label|text)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:showCupertinoModalPopup|showCupertinoDialog)\s*\([^)]*?\b(?:title|message)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:HOption|HOptionItem|HSegmentedOption|HMenuItem|HActionItem)\s*\([^)]*?\b(?:label|title|subtitle|hint)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:SnackBar|MaterialBanner|ScaffoldMessenger)\s*\([^)]*?\b(?:content|message)\s*:\s*(?:const\s*)?Text\s*\(\s*(?:const\s*)?" + literal, dotAll: true),
      // Shared settings widgets accept plain String values and render their own Text
      // internally, so the Text() sink above cannot see untranslated call-site literals.
      RegExp(r"\bSettingsSectionLabel\s*\(\s*(?:const\s*)?" + literal),
      RegExp(r"\bSettingsPill\s*\(\s*(?:const\s*)?" + literal),
      RegExp(r"\b(?:SettingsCard|SettingsRow)\s*\([^)]*?\b(?:title|subtitle)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bSettingsThemeCard\s*\([^)]*?\b(?:label|description)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      // Shared option/approval cards also own their text rendering.
      RegExp(r"\b(?:HRadioOptionCard|HCheckOptionCard|HOptionCard|BwOptionCard)\s*\([^)]*?\b(?:title|subtitle)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bBwActionCard\s*\([^)]*?\b(?:label|subtitle)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bSemantics\s*\([^)]*?\blabel\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:HButton|Button|TextButton|ElevatedButton|OutlinedButton|BottomNavigationBarItem|NavigationDestination|Tab)\s*\([^)]*?\blabel\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:AppBar|HAppBar|AlertDialog|CupertinoAlertDialog|SimpleDialog)\s*\([^)]*?\btitle\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      // Material list rows and selection controls render labels outside Text constructors.
      RegExp(r"\b(?:ListTile|ExpansionTile|CheckboxListTile|SwitchListTile|RadioListTile)\s*\([^)]*?\b(?:title|subtitle)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:PopupMenuItem|DropdownMenuItem|MenuItemButton|NavigationRailDestination)\s*\([^)]*?\b(?:child|label)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:ChoiceChip|FilterChip|InputChip|ActionChip|Chip|HChip)\s*\([^)]*?\b(?:label|tooltip|avatarLabel)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:HSectionHeader|HSectionTitle|HEmptyState|HStatusBadge)\s*\([^)]*?\b(?:title|subtitle|label|message)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:showIosToast|showHToast)\s*\([^,]+,\s*" + literal),
      // Additional Material/Cupertino presentation sinks used by dialogs and
      // transient status UI. Keep these direct-literal patterns narrow: a
      // translated `tr(...)` call must not be mistaken for a raw string.
      RegExp(r"\bSnackBar\s*\([^)]*?\bcontent\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\bMaterialBanner\s*\([^)]*?\bcontent\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:CupertinoButton|CupertinoDialogAction)\s*\([^)]*?\b(?:child|text)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:DrawerHeader|AboutListTile)\s*\([^)]*?\b(?:child|applicationName)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:TextFormField|FormField)\s*\([^)]*?\b(?:labelText|hintText|errorText|helperText)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
      RegExp(r"\b(?:HIconButton|HActionButton|HMenuItem|HListTile|HNavigationItem)\s*\([^)]*?\b(?:label|title|subtitle|tooltip|hint)\s*:\s*(?:const\s*)?" + literal, dotAll: true),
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
              bypassed.add(file.path + ':' + line.toString() + ': ' + literalText);
            }
          }
        }
      }
    }

    expect(
      bypassed,
      isEmpty,
      reason: 'Wrap raw Chinese UI literals in tr() or add a reviewed exception:\n'
          + bypassed.take(60).join('\n'),
    );
  });

  test('provider test results and model catalog hints use Russian translations', () {
    setAppLocale('ru');
    expect(
      tr('上下文窗口，如 1M / 128K / 131072（默认 {placeholder}）',
          args: {'placeholder': 'Авто'}),
      'Контекстное окно, например 1M / 128K / 131072 (по умолчанию Авто)',
    );
    expect(
      tr('最大输出，如 32K / 32768（默认 {placeholder}）',
          args: {'placeholder': '16384'}),
      'Максимальный вывод, например 32K / 32768 (по умолчанию 16384)',
    );
    final providerTest = File('lib/widgets/provider_test_button.dart')
        .readAsStringSync();
    for (final sink in <String>[
      "tr('先填 Base URL 和模型名')",
      "tr('✅ 连接成功，模型回：{echo}', args: {",
      "tr('❌ API Key 不对或无权限（{status}）', args: {'status': res.statusCode})",
      "tr('❌ 路径不对（404）—— 请检查 Base URL 与协议类型')",
      "tr('❌ HTTP {status}：{snippet}', args: {'status': res.statusCode, 'snippet': FriendlyError.format(snippet).message})",
      "tr('TLS 握手被中断（若开着 VPN/代理，建议切节点或给该域名直连后重试）')",
      "tr('❌ 连不上：{hint}', args: {'hint': hint})",
    ]) {
      expect(providerTest, contains(sink), reason: sink);
    }
    final modelCatalog = File('lib/widgets/model_catalog_row.dart')
        .readAsStringSync();
    expect(modelCatalog, contains("tr('上下文窗口，如 1M / 128K / 131072（默认 {placeholder}）'"));
    expect(modelCatalog, contains("tr('最大输出，如 32K / 32768（默认 {placeholder}）'"));
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    expect(settings, contains("name: 'Qwen'"));
    expect(settings, contains("name: 'Zhipu AI'"));
    expect(settings, isNot(contains('通义千问')));
    expect(settings, isNot(contains('智谱')));
  });

  test('critical agent and background user-facing copy stays Russian', () {
    final localAgent = File('lib/services/local_agent.dart')
        .readAsStringSync()
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    final background = File('lib/background/agent_background_entry.dart')
        .readAsStringSync()
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    final forbidden = <String>[
      '请默认使用简体中文回复用户',
      '我先看看工作区里有什么',
      '工具调用预算已用',
      '模型 \$from 失败，已自动切换到',
      '后台保护未能启动',
      '这个任务上次在',
      '没有可用的模型配置（请先设置 API Key 与模型）',
    ];
    for (final phrase in forbidden) {
      expect(localAgent.contains(phrase), isFalse, reason: phrase);
      expect(background.contains(phrase), isFalse, reason: phrase);
    }
    expect(localAgent, contains('По умолчанию отвечай пользователю на русском языке'));
    expect(localAgent, contains('Сначала посмотрю, что находится в рабочей области'));
    expect(localAgent, contains('Использовано вызовов инструментов'));
    expect(background, contains('【Продолжение задачи】'));
    expect(background, contains('Нет доступной конфигурации модели'));
  });


  test('settings and decision model labels are Russian', () {
    final settings = File('lib/models/settings.dart').readAsStringSync();
    final jev = File('lib/models/jev.dart').readAsStringSync();
    final userFacingLabels = <String>[
      'Ручное подтверждение', 'Автоматически в рабочей области', 'Полный доступ',
      'Китайский', 'Английский', 'Светлая', 'Тёмная', 'Чёрно-белая',
      'Мягкая дымка', 'Северное сияние', 'Краткий', 'Стандартный',
      'Подробный', 'Отправить в очередь', 'Прервать и отправить',
      'Низкий', 'Высокий', 'Максимальный', 'Спрашивать каждый раз',
      'Всегда без подтверждения',
    ];
    for (final label in userFacingLabels) {
      expect(settings.contains(label), isTrue, reason: label);
    }
    expect(jev, contains("'Облако'"));
    expect(jev, contains("'Локальная 0,8B'"));
    expect(jev, contains("'Локальная 2B'"));
    expect(jev, contains('Обоснование из рассуждения модели решений'));
    expect(settings.contains("manual('手动审批'"), isFalse);
    expect(jev.contains("JevSource.cloud => '云端'"), isFalse);
  });

  test('user-visible local-agent summaries use Russian copy', () {
    final source = File('lib/services/local_agent.dart').readAsStringSync();
    for (final phrase in <String>[
      '任务被用户取消',
      '已用 \$tokensSpent / \$tokenLimit token',
      '连续 \$noProgressStreak 轮没有进展',
      '审批超时未决定，按拒绝处理',
      'Android 后台运行时限已到，任务已暂停。',
    ]) {
      expect(source.contains(phrase), isFalse, reason: phrase);
    }
    expect(source, contains('Задача отменена пользователем'));
    expect(source, contains('Использовано токенов: \$tokensSpent'));
    expect(source, contains('Истёк срок подтверждения; действие отклонено'));
  });


  test('attachment and automation service messages are Russian', () {
    final attachment = File('lib/services/attachment_text.dart').readAsStringSync();
    final automation = File('lib/services/automation_runner.dart').readAsStringSync();
    for (final phrase in <String>[
      '没有发送：本轮附件总量已达上限',
      '是空文件，没有发送',
      '无法直接读取内容',
      '没有可提取的文字',
      '写入任务清单失败',
      '任务不存在（可能已被删除）',
      '同一任务正在执行，本次跳过',
      '执行时异常：',
    ]) {
      expect(attachment.contains(phrase), isFalse, reason: phrase);
      expect(automation.contains(phrase), isFalse, reason: phrase);
    }
    expect(attachment, contains('достигнут лимит вложений'));
    expect(attachment, contains('Не удалось прочитать вложение'));
    expect(automation, contains('Задача отключена и не будет выполнена'));
    expect(automation, contains('Исключение во время выполнения'));
  });

  test('settings, goal, sub-agent and bot service copy stays Russian', () {
    final settings = File('lib/services/device_settings_capability.dart').readAsStringSync();
    final goals = File('lib/services/goal_service.dart').readAsStringSync();
    final subAgents = File('lib/services/sub_agent_controller.dart').readAsStringSync();
    final bots = File('lib/services/bot_service.dart').readAsStringSync();
    for (final phrase in <String>[
      '当前运行环境没有挂载实时设置控制器',
      '已将外观切换为',
      '轮次预算用尽，等你决定',
      '面向用户的解释、步骤、判据、证据和阻塞原因必须用俄语',
      '子代理服务未就绪',
      '请启用子代理并切换回原模型后恢复',
      '早上好，Heracles 在线待命中',
      '请先在 Heracles 设置中配置可用的模型与 API Key',
      '该操作需要你确认后才能继续',
    ]) {
      expect(settings.contains(phrase), isFalse, reason: phrase);
      expect(goals.contains(phrase), isFalse, reason: phrase);
      expect(subAgents.contains(phrase), isFalse, reason: phrase);
      expect(bots.contains(phrase), isFalse, reason: phrase);
    }
    expect(settings, contains('В текущем окружении не подключён контроллер настроек'));
    expect(goals, contains('Все объяснения для пользователя'));
    expect(subAgents, contains('Сервис дочерних агентов не готов'));
    expect(bots, contains('Доброе утро! Heracles на связи.'));
  });

  test('long session paging notices are localized in Russian', () {
    setAppLocale('ru');
    expect(
      tr(
        '（会话记录超过通道 1MB 上限：仅为省内存加载了最近 {count} 条；更早的消息仍在磁盘上，可继续加载。）',
        args: {'count': 200},
      ),
      'Показаны последние 200 записей истории, чтобы снизить расход памяти. Более ранние сообщения сохранены на диске и доступны для загрузки.',
    );
    expect(
      tr('（通道不支持尾部读取且记录超过 1MB：当前显示的是前 1MB 的末尾，**最新消息可能未显示**；请升级 App。）'),
      contains('последние сообщения могли не отобразиться'),
    );
    expect(
      tr('通道不支持尾部读取（旧宿主），且会话超过通道 1MB 上限：当前只拿到前 1MB，**最新消息可能未显示**。请升级 App 后重新打开会话。'),
      contains('последние сообщения могли не отобразиться'),
    );
    expect(
      tr(
        '通道不支持尾部读取（旧宿主）：仅为省内存加载了最近 {count} 条；更早的消息仍在磁盘上。',
        args: {'count': 200},
      ),
      contains('Загружены последние 200 записей'),
    );
    expect(
      tr(
        '（通道不支持尾部读取（旧宿主）：仅为省内存加载了最近 {count} 条；更早的消息仍在磁盘上。）',
        args: {'count': 200},
      ),
      contains('последние 200 записей'),
    );
  });

  test('skill installer outcomes and voice download notes stay Russian', () {
    setAppLocale('ru');
    expect(
      trUserMessage('拿不到技能目录（宿主未返回全局技能路径）'),
      'Не удалось получить каталог навыков: хост не вернул глобальный путь.',
    );
    expect(trUserMessage('一个文件都没读出来'), 'Не удалось прочитать ни одного файла.');
    expect(trUserMessage('没有可安装的技能文件'), 'Нет файлов навыка для установки.');
    expect(trUserMessage('认不出这是技能包'), 'Не удалось распознать пакет навыка.');

    final voice = File('lib/services/voice_service.dart').readAsStringSync()
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    expect(voice, contains(r"note: '${tr('正在下载')} ${f.name}',"));
    expect(voice, isNot(contains(r"note: '正在下载 ${f.name}',")));
  });

  test('terminal and file-preview user-facing messages are Russian', () {
    setAppLocale('ru');
    final terminal = File('lib/widgets/terminal_sheet.dart').readAsStringSync();
    final htmlPreview = File('lib/widgets/html_preview_view.dart').readAsStringSync();
    final filePreview = File('lib/widgets/file_preview_body.dart').readAsStringSync();

    for (final phrase in <String>[
      '内置终端命令：',
      '清屏',
      '恢复默认配色',
      '已切换配色：',
      '无效色号：',
      "name: '默认'",
      "name: '琥珀'",
      "name: '极简白'",
    ]) {
      expect(terminal.contains(phrase), isFalse, reason: phrase);
    }
    expect(terminal, contains('Встроенные команды терминала:'));
    expect(terminal, contains('Палитра изменена:'));
    expect(htmlPreview, contains("stripped.isEmpty ? tr('（空 HTML 页面）')"));
    expect(
      tr('已显示前 {shown} 页（共 {total} 页）', args: {'shown': 2, 'total': 8}),
      'Показаны первые 2 стр. из 8',
    );
    expect(tr('已保存：{name}', args: {'name': 'report.pdf'}), 'Сохранено: report.pdf');
    expect(trUserMessage('文件路径为空'), 'Путь к файлу не указан');
    expect(
      trUserMessage('复杂版式文件暂不支持原排版导出 PDF，可直接分享原文件'),
      'Экспорт PDF с сохранением сложной вёрстки пока не поддерживается. Можно поделиться исходным файлом.',
    );
    expect(trUserMessage('当前文件类型不支持按文本导出 PDF，可直接分享原文件'),
        'Этот тип файла нельзя экспортировать в PDF как текст. Можно поделиться исходным файлом.');
    expect(trUserMessage('分享失败'), 'Не удалось поделиться файлом');
    expect(trUserMessage('当前文件不支持导出 PDF'), 'Экспорт PDF для этого файла не поддерживается');
    expect(trUserMessage('生成 PDF 失败'), 'Не удалось создать PDF');
    expect(trUserMessage('保存 PDF 失败'), 'Не удалось сохранить PDF');
    expect(filePreview, contains("tr('已显示前 {shown} 页（共 {total} 页）'"));
    expect(filePreview, contains("tr('已保存：{name}'"));
  });


  test('device extension and browser capability responses are Russian', () {
    final extensions =
        File('lib/services/device_extra_capabilities.dart').readAsStringSync();
    final browser =
        File('lib/services/device_browser_capability.dart').readAsStringSync();
    for (final phrase in <String>[
      '读取剪贴板失败',
      '写入剪贴板失败',
      '当前没有已安装的技能',
      '当前没有已连接的 MCP 服务器',
      '内置浏览器尚未打开',
      '当前没有捕获到 JS 控制台错误日志',
    ]) {
      expect(extensions.contains(phrase) || browser.contains(phrase), isFalse,
          reason: phrase);
    }
    for (final phrase in <String>[
      'Не удалось прочитать буфер обмена',
      'Буфер обмена обновлён',
      'Установленные навыки отсутствуют',
      'Нет подключённых MCP-серверов',
    ]) {
      expect(extensions, contains(phrase), reason: phrase);
    }
    expect(browser, contains('Встроенный браузер не открыт'));
    expect(browser, contains('Ошибок консоли JavaScript пока нет'));
  });


  test('meeting participant failures use friendly Russian formatting', () {
    final source = File('lib/meeting/workspace.dart').readAsStringSync();
    expect(source, contains('FriendlyError.format(s["failed"][m.id].toString()).message'));
    expect(source, isNot(contains(': s["failed"][m.id] ??')));
  });

  test('meeting organization validation errors use friendly Russian formatting', () {
    final source = File('lib/meeting/organization.dart').readAsStringSync();
    expect(source, contains('FriendlyError.format(error.message.toString()).message'));
    expect(source, isNot(contains('tr(error.message)')));
  });

  test('decision and workspace file errors are formatted before display', () {
    final decision = File('lib/widgets/decision_panel.dart').readAsStringSync();
    expect(decision, contains('FriendlyError.format(jev.lastError!).message'));
    final workspace = File('lib/widgets/workspace_files_sheet.dart').readAsStringSync();
    expect(workspace, contains('FriendlyError.format(err).message'));
  });

  test('chat-plus, GitHub clone and cron errors use the shared Russian formatter', () {
    final githubConnect = File('lib/widgets/github_connect_sheet.dart').readAsStringSync();
    expect(githubConnect, contains('FriendlyError.format(r.reason).message'));
    expect(githubConnect, contains('FriendlyError.format((result as GitHubAuthFailure).reason).message'));
    expect(githubConnect, isNot(contains('_error = (result as GitHubAuthFailure).reason;')));
    expect(githubConnect, isNot(contains('_error = r.reason;')));
    final plus = File('lib/widgets/chat_plus_sheet.dart').readAsStringSync();
    expect(plus, contains('FriendlyError.format(e.toString()).message'));
    expect(plus, contains('FriendlyError.format(snap.error!).message'));
    expect(plus, isNot(contains(r"_filesError = '$e';")));
    expect(plus, isNot(contains(r"_skillsError = '$e';")));
    expect(plus, isNot(contains(r"_mcpsError = '$e';")));
    final git = File('lib/widgets/github_repo_sheet.dart').readAsStringSync();
    expect(git, contains('FriendlyError.format(r.reason).message'));
    final automation = File('lib/widgets/automation_task_sheet.dart').readAsStringSync();
    expect(automation, contains('FriendlyError.format(e.message.toString()).message'));
  });

  test('remaining dynamic preview and automation failures are localized', () {
    final preview = File('lib/widgets/file_preview_body.dart').readAsStringSync();
    expect(preview, contains('FriendlyError.format(data.error!).message'));
    final wiring = File('lib/services/automation_wiring.dart').readAsStringSync();
    expect(wiring, contains('FriendlyError.format(reason).message'));
    final search = File('lib/screens/search_settings_screen.dart').readAsStringSync();
    expect(search, contains('FriendlyError.format(e.toString()).message'));
    expect(search, isNot(contains(r"FriendlyError.format(trUserMessage('$e')).message")));
  });

  test('critical service outputs contain no executable Chinese strings', () {
    final paths = <String>[
      'lib/services/agent_background_client.dart',
      'lib/services/attachment_text.dart',
      'lib/services/automation_schedule_math.dart',
      'lib/services/automation_wiring.dart',
      'lib/services/background_protection.dart',
      'lib/services/config_backup_service.dart',
      'lib/services/custom_mode_store.dart',
      'lib/services/device_extra_capabilities.dart',
      'lib/services/foreground_ticker.dart',
      'lib/services/group_chat_store.dart',
      'lib/services/history_rows_loader.dart',
      'lib/services/image_input.dart',
      'lib/services/jev_service.dart',
      'lib/services/run_request_compose.dart',
      'lib/services/search_config_service.dart',
      'lib/services/skill_installer.dart',
      'lib/services/streaming_buffer_store.dart',
      'lib/services/usage_math.dart',
      'lib/services/voice_cloud_asr.dart',
      'lib/services/voice_input.dart',
      'lib/services/voice_tts.dart',
    ];
    for (final path in paths) {
      final source = File(path)
          .readAsStringSync()
          .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
      final executable = source
          .split('\n')
          .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
          .join('\n');
      expect(
        RegExp(r'[\u3400-\u9fff]').hasMatch(executable),
        isFalse,
        reason: '$path contains untranslated executable Chinese text',
      );
    }
  });

  test('critical widget error and status outputs stay Russian', () {
    final codeEditor = File('lib/widgets/code_editor_view.dart').readAsStringSync();
    expect(codeEditor, contains('FriendlyError.format(raw['));
    expect(codeEditor, contains('Канал записи недоступен'));
    expect(codeEditor, isNot(contains("?? '保存失败'")));

    final preview = File('lib/widgets/file_preview_body.dart').readAsStringSync();
    expect(preview, contains('FriendlyError.format(e.toString()).message'));
    expect(preview, contains('Экспорт этого файла в PDF не поддерживается'));

    final toolCard = File('lib/widgets/v04_tool_card.dart').readAsStringSync();
    expect(toolCard, contains("_row(h, 'Результат'"));
    expect(toolCard, contains('FriendlyError.format(first.isEmpty ? r : first).message'));

    final subAgent = File('lib/widgets/subagent_card.dart').readAsStringSync();
    expect(subAgent, contains('Сводка недоступна на русском языке'));
    expect(subAgent, contains('_safeSubAgentSummary(item.summary)'));
  });

  test('open-source license metadata labels are Russian', () {
    final data = File('lib/data/open_source_licenses.dart').readAsStringSync();
    final metadata = data
        .split('\n')
        .where((line) => line.trimLeft().startsWith('origin:') || line.trimLeft().startsWith('note:'))
        .join('\n');
    expect(RegExp(r'[\u3400-\u9fff]').hasMatch(metadata), isFalse);
    expect(metadata, contains('Клиентская часть'));
    expect(metadata, contains('Транзитивная зависимость'));
    final generator = File('tool/generate_oss_licenses.py').readAsStringSync();
    expect(generator, contains("tags.append('Клиентская часть')"));
    expect(generator, contains("origin[dep] = 'Транзитивная зависимость'"));
  });

  test('approval and workbench visible labels are Russian', () {
    final approval = File('lib/widgets/bw_approval.dart').readAsStringSync();
    expect(approval, contains('Удалять и перемещать любые файлы'));
    expect(approval, contains('Запрос закрыт и считается отклонённым'));
    expect(approval, isNot(contains('tr(line)')));
    expect(approval, isNot(contains('tr(descriptions[mode]!)')));
    expect(approval, isNot(contains('tr(kApprovalDismissedToast)')));
    expect(approval, isNot(contains('· 直接删除、移动任意文件')));
    final pane = File('lib/widgets/workbench_pane.dart').readAsStringSync();
    expect(pane, contains("'Файлы'"));
    expect(pane, contains("'Браузер'"));
    expect(pane, contains("'Терминал'"));
    expect(pane, contains("'Команда'"));
    final step = File('lib/widgets/stream_step.dart').readAsStringSync();
    expect(step, contains("step.title == 'Вывод текущего раунда'"));
    expect(step, contains("step.title == '本轮输出'"));
  });

  test('first-run tutorial is Russian and native route labels stay compatible', () {
    final tutorial = File('lib/screens/tutorial_screen.dart').readAsStringSync();
    expect(tutorial, contains('Поручите задачу ассистенту'));
    expect(tutorial, contains('Ассистент может управлять телефоном'));
    expect(tutorial, isNot(contains('把任务交给它')));
    expect(tutorial, isNot(contains('也能直接操作手机')));
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    expect(settings, contains("(_diag['route'] as String?) == 'Нет'"));
    expect(settings, contains("(_diag['route'] as String?) == '无'"));
  });

  test('default workspace label is Russian and legacy display names migrate', () {
    final registry = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/WorkspaceRegistry.kt',
    ).readAsStringSync();
    expect(registry, contains('APP_WORKSPACE_NAME = "Рабочая область по умолчанию"'));
    expect(registry, contains('storedName == LEGACY_APP_WORKSPACE_NAME'));
    expect(registry, contains('LEGACY_APP_WORKSPACE_NAME = "默认工作区"'));
    final model = File('lib/models/workspace.dart').readAsStringSync();
    expect(model, contains("name == 'Рабочая область по умолчанию'"));
    expect(model, contains("name == '默认工作区'"));
    final bot = File('lib/services/bot_service.dart').readAsStringSync();
    expect(bot, contains("name == 'Рабочая область по умолчанию'"));
    expect(bot, contains("name == '默认工作区'"));
  });

  test('native workspace, shell and skill bridge messages are Russian', () {
    final paths = <String>[
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceFs.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShell.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DevicePermissionChecker.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShellManager.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/SkillsBridge.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/MemoryStore.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/MeetingService.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentBuildService.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentSummaryHistory.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/McpConfigBridge.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/ShizukuManager.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceHealth.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/WirelessPairingService.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/IslandOverlay.kt',
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/FileSharePdfBridge.kt',
    ];
    for (final path in paths) {
      final source = File(path)
          .readAsStringSync()
          .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
      final executable = source
          .split('\n')
          .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
          .join('\n');
      expect(
        RegExp(r'[\u3400-\u9fff]').hasMatch(executable),
        isFalse,
        reason: '$path still contains Chinese executable text',
      );
    }
    final deviceChannel = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceChannel.kt',
    ).readAsStringSync();
    expect(deviceChannel, contains('Heracles ждёт подтверждения действия.'));
    expect(deviceChannel, contains(r'Внутренняя ошибка канала устройства (${e.javaClass.simpleName})'));
    final deviceChannelUiFailures = deviceChannel
        .split('\n')
        .where((line) => line.contains('failure(') || line.contains('reply('))
        .join('\n');
    expect(deviceChannelUiFailures, isNot(contains(r'${e.message}')));
    final deviceShellErrorSource = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShell.kt',
    ).readAsStringSync();
    expect(deviceShellErrorSource, contains(r'${e.javaClass.simpleName}'));
    expect(deviceShellErrorSource, isNot(contains(r'${e.message}')));
    expect(deviceChannel, isNot(contains('模型在等你确认一个操作')));
    final folderPicker = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/FolderPickerBridge.kt',
    ).readAsStringSync();
    expect(folderPicker, contains('Heracles может читать и записывать только в настоящую папку рабочей области.'));
    expect(folderPicker, isNot(contains('请选择「内部存储」里的一个子文件夹')));
    final camera = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/CameraBridge.kt',
    ).readAsStringSync();
    expect(camera, contains('Не удалось открыть камеру. Проверьте разрешение'));
    expect(camera, isNot(contains('无法打开相机')));
    final agentChat = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentChatService.kt',
    ).readAsStringSync();
    final agentChatCode = agentChat
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    for (final oldMessage in <String>[
      '任务执行中',
      '正在处理…',
      '全部暂停',
      '任务完成',
      '任务失败：',
      '网络中断，等待重试…',
      '有操作需要你确认',
      '任务需要屏幕操作，等你解锁后继续',
    ]) {
      expect(agentChatCode, isNot(contains(oldMessage)), reason: oldMessage);
    }
    expect(agentChatCode, contains('Выполнение задачи'));
    expect(agentChatCode, contains(r'"step" -> "Выполняется очередной шаг задачи"'));
    expect(agentChatCode, contains(r'"failed" -> "Задача завершилась с ошибкой"'));
    expect(agentChatCode, contains(r'"network_wait" -> "Соединение потеряно; ожидание повтора…"'));
    expect(agentChatCode, isNot(contains(r'"failed" -> "Ошибка задачи: $msg"')));
    expect(agentChatCode, isNot(contains(r'"network_wait" -> if (msg.isNotEmpty()) msg')));
    expect(agentChatCode, contains('Задача завершена'));
    final deviceShell = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShell.kt',
    ).readAsStringSync();
    expect(deviceShell, contains('Команда отменена до запуска'));
    expect(deviceShell, isNot(contains('命令在启动前已取消')));
  });

  test('device capabilities has no executable Chinese UI/tool-result strings', () {
    final source = File('lib/services/device_capabilities.dart')
        .readAsStringSync()
        .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
    final executable = source
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
        .join('\n');
    expect(
      RegExp(r'[\u3400-\u9fff]').hasMatch(executable),
      isFalse,
      reason: 'Executable device capability strings must be Russian; '
          'Chinese is allowed only in comments/documentation.',
    );
  });

  test('device capability responses use Russian wording', () {
    final source =
        File('lib/services/device_capabilities.dart').readAsStringSync();
    for (final phrase in <String>[
      '无障碍观察没有返回界面 XML。',
      '动作已执行。',
      '请把这条报给开发者',
      '读取二进制失败（通道未返回 bytes）',
      '当前环境不支持二进制读取（通道缺失）',
      '命令为空。',
      'Run 已取消，设备命令未启动。',
      '沙箱拒绝了这次执行',
      '搜索服务返回空结果（没有可用条目）。',
      'URL 里没有主机名',
      '文件不存在：',
      '命令**根本没有执行**',
      '宿主没有返回全局技能目录',
      '⚠️ 输出已截断',
      '手机接管通道失败（无错误详情）。',
      '设备通道返回了失败，但没有给出原因',
      r"'文件太大（${_formatSize(size)}，上限 '",
      '已发送通知',
      '发送通知失败（原因未知）',
      '当前环境不支持本地通知（通道缺失）',
      '已记入',
    ]) {
      expect(source, isNot(contains(phrase)), reason: phrase);
    }
    for (final phrase in <String>[
      'Средство наблюдения доступности не вернуло XML интерфейса.',
      'Действие выполнено.',
      'Ответ канала exec.run имеет неверный формат: отсутствует код завершения. Сообщите об этом разработчику.',
      'Не удалось прочитать двоичные данные',
      'Текущая среда не поддерживает чтение двоичных данных',
      'Команда не должна быть пустой.',
      'Запуск отменён: команда на устройстве не выполнялась.',
      'Песочница отклонила выполнение',
      'Поисковая служба вернула пустой результат.',
      'В URL отсутствует имя хоста',
      'Файл не найден:',
      'Удалено:',
      'Команда **вообще не запускалась**.',
      'Хост не вернул общий каталог навыков',
      '⚠️ Вывод обрезан:',
      'Не удалось управлять телефоном: канал не вернул подробности ошибки.',
      'Канал устройства сообщил об ошибке',
      'Файл слишком большой (',
      'Уведомление отправлено',
      'Не удалось отправить уведомление: причина неизвестна.',
      'Текущая среда не поддерживает локальные уведомления: канал недоступен.',
      'Сохранено в памяти',
    ]) {
      expect(source, contains(phrase), reason: phrase);
    }
  });


  test('chat screen sanitizes exception messages before Russian interpolation', () {
    final source = File('lib/screens/chat_screen.dart').readAsStringSync();
    expect(source, isNot(contains("args: {'error': e}")));
    expect(
      source.split("args: {'error': FriendlyError.format(e.toString()).message}").length - 1,
      6,
      reason: 'All six error interpolations across five catch blocks must translate dynamic exception text.',
    );
    expect(source, contains('String? _localizedToolResult(String? result, bool? ok)'));
    expect(source, contains("decoded['ok'] == false"));
    expect(source, contains("result: _localizedToolResult(e.result ?? 'Ошибка выполнения инструмента', e.ok)"));
  });

  test('tutorial page titles and body copy are direct Russian copy', () {
    expect(kTutorialPages, isNotEmpty);
    final source = File('lib/screens/tutorial_screen.dart').readAsStringSync();
    expect(source, contains('page.title,'));
    expect(source, contains('page.body,'));
    expect(source, isNot(contains('tr(page.title)')));
    expect(source, isNot(contains('tr(page.body)')));
    for (final page in kTutorialPages) {
      expect(
        RegExp(r'[\u0400-\u04ff]').hasMatch(page.title),
        isTrue,
        reason: 'Tutorial title must contain Russian text: ${page.title}',
      );
      expect(
        RegExp(r'[\u0400-\u04ff]').hasMatch(page.body),
        isTrue,
        reason: 'Tutorial body must contain Russian text: ${page.body}',
      );
      expect(RegExp(r'[\u3400-\u9fff]').hasMatch(page.title), isFalse);
      expect(RegExp(r'[\u3400-\u9fff]').hasMatch(page.body), isFalse);
    }
  });


  test('JEV server diagnostic messages are sanitized before Russian UI display', () {
    setAppLocale('ru');
    final source = File('lib/screens/jev_settings_screen.dart').readAsStringSync();
    expect(source, contains("trUserMessage(d.serverMessage ?? '—')"));
    expect(source, isNot(contains(r"message：${d.serverMessage")));
    expect(
      trUserMessage('未知的服务器错误内容'),
      'Операция не выполнена',
    );
    expect(RegExp(r'[\u3400-\u9fff]').hasMatch(
      trUserMessage('未知的服务器错误内容'),
    ), isFalse);
  });


  test('screens sanitize raw exceptions before displaying dynamic errors', () {
    final expected = <String, List<String>>{
      'lib/screens/mcp_screen.dart': [
        'FriendlyError.format(trUserMessage(e.toString())).message',
      ],
      'lib/screens/onboarding_wizard.dart': [
        r"FriendlyError.format(trUserMessage('$e')).message",
      ],
      'lib/screens/robot_access_screen.dart': [
        r"FriendlyError.format(trUserMessage('$e')).message",
      ],
      'lib/screens/search_settings_screen.dart': [
        'FriendlyError.format(e.toString()).message',
      ],
      'lib/screens/settings_screen.dart': [
        r"FriendlyError.format(trUserMessage('$e')).message",
      ],
      'lib/screens/jev_settings_screen.dart': [
        r"failureMessage: FriendlyError.format(e.toString()).message",
      ],
    };
    for (final entry in expected.entries) {
      final source = File(entry.key).readAsStringSync();
      for (final expression in entry.value) {
        expect(source, contains(expression),
            reason: '${entry.key} must sanitize dynamic exception output');
      }
    }
    final mcp = File('lib/screens/mcp_screen.dart').readAsStringSync();
    final onboarding = File('lib/screens/onboarding_wizard.dart').readAsStringSync();
    final robot = File('lib/screens/robot_access_screen.dart').readAsStringSync();
    final search = File('lib/screens/search_settings_screen.dart').readAsStringSync();
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    final jev = File('lib/screens/jev_settings_screen.dart').readAsStringSync();
    final voice = File('lib/screens/voice_settings_screen.dart').readAsStringSync();
    expect(mcp, isNot(contains('_error = e.toString();')));
    expect(onboarding, isNot(contains(r"_sandboxError = '$e';")));
    expect(robot, isNot(contains(r"_qrStatus = '$e';")));
    expect(search, isNot(contains('_readError = e.toString();')));
    expect(settings, isNot(contains(r"_memoryFileError = '$e';")));
    expect(settings, isNot(contains(r"MemoryScopeSnapshot.error('$e')")));
    expect(jev, isNot(contains(r"failureMessage: '$e'")));
    expect(onboarding, contains('FriendlyError.format(trUserMessage(st.termuxError)).message'));
    expect(robot, contains('FriendlyError.format(trUserMessage(r.message)).message'));
    expect(voice, contains('FriendlyError.format(trUserMessage(state.error!)).message'));
    expect(voice, contains('FriendlyError.format(trUserMessage(_voice.prepareError!)).message'));
    expect(onboarding, contains(r"FriendlyError.format(trUserMessage('$e')).message"));
    expect(onboarding, contains("FriendlyError.format(trUserMessage(st.termuxError)).message"));
    expect(search, contains("FriendlyError.format(e.toString()).message"));
    expect(settings, contains("FriendlyError.format(trUserMessage(e.message)).message"));
    expect(settings, contains(r"FriendlyError.format(trUserMessage('$e')).message"));
    final capabilities = File('lib/services/device_capabilities.dart').readAsStringSync();
    final automationWiring = File('lib/services/automation_wiring.dart').readAsStringSync();
    expect(capabilities, contains("import '../i18n/l10n.dart';"));
    expect(capabilities, contains(r"${trUserMessage(_humanize(e))}"));
    expect(capabilities, contains(r"${trUserMessage(e.toString())}"));
    expect(capabilities, isNot(contains('Глобальная памятьпамять')));
    expect(automationWiring, contains('FriendlyError.format(reason).message'));
  });

  test('native meeting service errors never expose raw exception text', () {
    final source = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/MeetingService.kt',
    ).readAsStringSync();
    expect(
      source,
      contains('result.error("meeting_service", meetingServiceFailureMessage(), null)'),
    );
    expect(source, contains('Не удалось выполнить команду службы встречи'));
    expect(
      source,
      isNot(contains('result.error("meeting_service", e.message, null)')),
    );
  });


  test('native browser script errors do not expose exception details', () {
    final native = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/InAppBrowserFactory.kt',
    ).readAsStringSync();
    final browser = File('lib/widgets/in_app_browser_sheet.dart').readAsStringSync();
    expect(native, contains('result.success("__HERACLES_NATIVE_SCRIPT_ERROR__")'));
    expect(native, isNot(contains(r'result.success("ERR:${e.message}")')));
    expect(browser, contains("static const String _nativeScriptError = '__HERACLES_NATIVE_SCRIPT_ERROR__'"));
    expect(browser, contains('Не удалось выполнить действие в браузере'));
    expect(browser, contains('if (_isNativeScriptError(res)) return _scriptFailure();'));
    expect(browser, contains('if (_isNativeScriptError(result)) return _scriptFailure();'));
    expect(browser, contains('if (_isNativeScriptError(html)) return _scriptFailure();'));
  });


  test('native and platform error sinks do not expose raw exception messages', () {
    final mainActivity = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/MainActivity.kt',
    ).readAsStringSync();
    final camera = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/CameraBridge.kt',
    ).readAsStringSync();
    final picker = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/FilePickerBridge.kt',
    ).readAsStringSync();
    expect(mainActivity, contains('Не удалось открыть меню отправки'));
    expect(mainActivity, contains('Не удалось запустить системный установщик'));
    expect(mainActivity, contains('Не удалось открыть настройки разрешений'));
    expect(mainActivity, isNot(contains('e.message ?: "Не удалось поделиться"')));
    expect(mainActivity, isNot(contains(r'Не удалось запустить установщик: ${e.message}')));
    expect(camera, contains('error?.invoke("Не удалось обработать результат камеры")'));
    expect(picker, contains('error?.invoke("Не удалось обработать выбранные файлы")'));

    final update = File('lib/services/app_update_service.dart').readAsStringSync();
    final backup = File('lib/services/config_backup_service.dart').readAsStringSync();
    final capabilities = File('lib/services/device_capabilities.dart').readAsStringSync();
    final voice = File('lib/services/voice_service.dart').readAsStringSync();
    expect(update, contains('FriendlyError.format(nativeError).message'));
    expect(update, contains('FriendlyError.format(e.toString()).message'));
    expect(backup, contains('FriendlyError.format(e.toString()).message'));
    expect(capabilities, contains('FriendlyError.format(e.message ?? e.code).message'));
    expect(capabilities, isNot(contains(r'${e.message ?? e.code}')));
    expect(voice, contains('FriendlyError.format(e.message ?? e.type.name).message'));
    expect(voice, contains('FriendlyError.format(e.toString()).message'));
  });


  test('native voice and wireless ADB errors use safe Russian messages', () {
    final voice = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/VoiceRecorder.kt',
    ).readAsStringSync();
    final adb = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/WirelessAdbBridge.kt',
    ).readAsStringSync();
    expect(voice, contains('Не удалось открыть микрофон. Проверьте разрешение на запись звука.'));
    expect(voice, isNot(contains(r'Не удалось открыть микрофон (${e.javaClass.simpleName}:')));
    expect(adb, contains('Не удалось выполнить команду беспроводного ADB'));
    expect(adb, contains('Не удалось открыть системные настройки'));
    expect(adb, contains('ExecOut(-1, "Не удалось запустить adb", false)'));
    expect(adb, isNot(contains(r'Ошибка вызова беспроводного ADB: ${e.javaClass.simpleName}')));
  });


  test('native device health, Termux, and sandbox errors avoid raw exception text', () {
    final health = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceHealth.kt',
    ).readAsStringSync();
    final termux = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/EmbeddedTermuxRuntime.kt',
    ).readAsStringSync();
    final sandbox = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/SandboxBridge.kt',
    ).readAsStringSync();
    expect(health, contains('failure("Не удалось прочитать данные о состоянии устройства")'));
    expect(health, isNot(contains(r'e.javaClass.simpleName}: ${e.message}')));
    expect(termux, contains('Не удалось запустить Termux. Проверьте, установлен ли Termux и доступна ли среда.'));
    expect(termux, isNot(contains(r'Не удалось запустить Termux: ${e.message}')));
    expect(sandbox, contains('private fun safeSandboxError(cause: Throwable, fallback: String)'));
    expect(sandbox, contains('val code = (cause as? SandboxException)?.code'));
    expect(sandbox, isNot(contains('?.code?.takeIf { it.isNotBlank() }')));
    expect(sandbox, contains('failure(safeSandboxError(e, "Не удалось выполнить операцию песочницы"))'));
    expect(sandbox, isNot(contains('e.message ?: e.javaClass.simpleName')));
    expect(sandbox, isNot(contains(r'${e.javaClass.simpleName}: ${e.message}')));
  });


  test('native filesystem, shell, Shizuku, and renderer errors are sanitized', () {
    final fs = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceFs.kt',
    ).readAsStringSync();
    final shell = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/DeviceShellManager.kt',
    ).readAsStringSync();
    final shizuku = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/ShizukuManager.kt',
    ).readAsStringSync();
    final renderer = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/HtmlToImageRenderer.kt',
    ).readAsStringSync();
    final sandbox = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/SandboxBridge.kt',
    ).readAsStringSync();
    expect(fs, contains('fail("Недопустимый параметр")'));
    expect(fs, isNot(contains('Ошибка файловой операции:')));
    expect(fs, isNot(contains('Синхронизация не удалась:')));
    expect(shell, contains('onResult(false, "Не удалось запросить разрешение Stellar")'));
    expect(shell, isNot(contains('Не удалось запросить разрешение Stellar:')));
    expect(shizuku, contains('onResult(false, "Не удалось запросить разрешение Shizuku")'));
    expect(shizuku, isNot(contains('Не удалось запросить разрешение Shizuku:')));
    expect(renderer, contains('Не удалось отрисовать или сохранить изображение'));
    expect(renderer, isNot(contains('Не удалось отрисовать или сохранить изображение:')));
    expect(sandbox, isNot(contains('failure(e.message ?: e.javaClass.simpleName)')));
    expect(sandbox, contains('safeSandboxError(e, "Не удалось выполнить операцию песочницы")'));
  });


  test('agent bridge platform and memory errors are formatted before return', () {
    final bridge = File('lib/services/agent_bridge.dart').readAsStringSync();
    expect(bridge, contains('FriendlyError.format(e.message ?? e.code).message'));
    expect(bridge, isNot(contains('throw AgentBridgeException(e.message ?? e.code)')));
    expect(bridge, isNot(contains('error: e.message);')));
    expect(bridge, isNot(contains('MemoryWriteResult.failure(e.message)')));
    expect(bridge, contains('FriendlyError.format(e.toString()).message'));
  });

  test('Android notification UI strings are Russian and contain no missing-translation fallback', () {
    final nativeRoot = Directory('android/app/src/main/kotlin');
    expect(nativeRoot.existsSync(), isTrue,
        reason: 'Android native source directory must be present for this audit');
    final files = nativeRoot
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.kt'));
    final cjk = RegExp(r'[\u3400-\u9fff]');
    final uiCalls = RegExp(
      r'\.setContent(?:Title|Text)\s*\(\s*"((?:\\.|[^"\\])*)"',
    );
    final violations = <String>[];
    for (final file in files) {
      final source = file.readAsStringSync();
      if (source.contains('Перевод отсутствует')) {
        violations.add('${file.path}: contains missing-translation fallback');
      }
      for (final match in uiCalls.allMatches(source)) {
        final value = match.group(1)!;
        if (cjk.hasMatch(value)) {
          violations.add('${file.path}: untranslated notification text: $value');
        }
      }
    }
    expect(violations, isEmpty,
        reason: 'Native notification localization issues:\n${violations.join('\n')}');
    final bridge = File('lib/services/agent_bridge.dart').readAsStringSync();
    expect(bridge, contains("return 'Откройте Heracles, чтобы ответить на вопрос модели.';"));
    expect(bridge, contains("return 'Откройте Heracles, чтобы проверить запрос и подтвердить или отклонить действие.';"));
    expect(bridge, isNot(contains(r"return '$clipped")));

    final buildProgress = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/BuildTaskProgress.kt',
    ).readAsStringSync();
    expect(buildProgress, contains('val safeTitle = if (title.any')); 
    expect(buildProgress, contains('val safeText = if (text.any'));
    expect(buildProgress, contains('Выполняется этап сборки…'));
    expect(buildProgress, isNot(contains('AgentBuildService.progress(context, text)')));

    final backgroundChat = File(
      'android/app/src/main/kotlin/com/theohowie/heracles/bridge/AgentChatService.kt',
    ).readAsStringSync();
    expect(backgroundChat, contains('"step" -> "Выполняется очередной шаг задачи"'));
    expect(backgroundChat, isNot(contains(r'"step" -> "Выполняется шаг $step"')));

  });

  test('provider and integration credential field labels are Russian', () {
    final settings = File('lib/screens/settings_screen.dart').readAsStringSync();
    final onboarding = File('lib/screens/onboarding_wizard.dart').readAsStringSync();
    final voice = File('lib/screens/voice_settings_screen.dart').readAsStringSync();
    final robots = File('lib/screens/robot_access_screen.dart').readAsStringSync();
    final mcp = File('lib/screens/mcp_screen.dart').readAsStringSync();

    for (final source in <String>[settings, onboarding]) {
      expect(source, contains("label: 'Базовый URL'"));
      expect(source, contains("label: 'API-ключ'"));
      expect(source, isNot(contains("label: 'Base URL'")));
      expect(source, isNot(contains("label: 'API Key'")));
    }
    for (final source in <String>[onboarding, voice]) {
      expect(source, contains("label: 'Ключ API DashScope'"));
      expect(source, contains("hint: 'Ключ доступа / токен'"));
      expect(source, isNot(contains("hint: 'Access Key / Token'")));
      expect(source, contains("label: 'ID приложения'"));
      expect(source, contains("label: 'Токен доступа'"));
      expect(source, contains("label: 'ID ресурса'"));
      expect(source, isNot(contains("label: 'DashScope API Key'")));
      expect(source, isNot(contains("label: 'Access Token'")));
    }
    for (final label in <String>[
      "label: 'Секрет приложения'",
      "label: 'Секрет клиента'",
      "label: 'Токен бота'",
    ]) {
      expect(robots, contains(label), reason: label);
    }
    expect(robots, isNot(contains("label: 'App Secret'")));
    expect(robots, isNot(contains("label: 'ClientSecret'")));
    expect(robots, isNot(contains("label: 'Bot Token'")));
    expect(mcp, contains("label: 'Команда (stdio)'"));
    expect(mcp, contains("label: 'URL (HTTP)'"));
    expect(mcp, isNot(contains("label: 'command（stdio）'")));
    expect(mcp, isNot(contains("label: 'url（http）'")));
  });

}