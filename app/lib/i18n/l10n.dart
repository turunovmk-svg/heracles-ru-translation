/// Основа локализации Heracles RU.
///
/// Исходные ключи исторически совпадают с китайскими строками проекта, но
/// интерфейс приложения принудительно запускается на русском языке. Все новые
/// видимые подписи следует оборачивать в tr() и добавлять в русские словари.
///
/// Пример:
/// `Text(tr('新建会话'))` — отображает русскую запись из словаря.
/// `Text(tr('共 {n} 条', args: {'n': n}))` — сохраняет подстановки параметров.
///
/// Если неизвестный ключ всё же попал в интерфейс, показывается нейтральный
/// русский fallback. Статические тесты не допускают неизвестные литеральные ключи.
/// а статические тесты проверяют ключи tr() и прямые китайские литералы в UI.
///
/// Словари объединяются в порядке common → screens → widgets → meeting.
/// При совпадении ключей используется первое значение; тесты проверяют согласованность
/// повторяющихся записей. Английские словари сохранены для тестов/совместимости,
/// но не включены в список поддерживаемых локалей приложения.
library;

import 'package:flutter/widgets.dart';

import 'en_common.dart';
import 'en_screens.dart';
import 'en_widgets.dart';
import 'en_meeting.dart';

import 'ru_common.dart';
import 'ru_screens.dart';
import 'ru_widgets.dart';
import 'ru_meeting.dart';

/// Текущая локаль приложения. Русский выбран уже при создании notifier, поэтому
/// первый кадр и экраны, открытые до завершения асинхронной инициализации, не
/// могут показать исходные китайские строки из-за неинициализированной локали.
final ValueNotifier<Locale> appLocale = ValueNotifier(const Locale('ru'));

/// 支持的语言；顺序即设置页展示顺序。
const List<Locale> kSupportedLocales = <Locale>[Locale('ru')];

/// 中文（默认语言）的显示名 —— 用各自语言的写法，切换列表里更好认。
const Map<String, String> kLanguageNames = <String, String>{
  'ru': 'Русский',
};

/// Current language is English?
bool get isEnglish => appLocale.value.languageCode == 'en';

/// Current language is Russian?
bool get isRussian => appLocale.value.languageCode == 'ru';

/// Устанавливает локаль для текущего процесса. В production `main()` всегда
/// передаёт `ru` и не читает старый сохранённый язык, поэтому прежние zh/en
/// настройки не могут вернуть китайский интерфейс после обновления.
/// Поддержка zh/en здесь нужна тестам и диагностике словарей.
void setAppLocale(String? languageCode) {
  final code = languageCode;
  if (code == null || !const {'ru', 'en', 'zh'}.contains(code)) return;
  if (appLocale.value.languageCode != code) {
    appLocale.value = Locale(code);
  }
}

Map<String, String>? _mergedEn;
Map<String, String>? _mergedRu;

/// Комбинированный английский словарь (ленивая загрузка, однажды).
Map<String, String> get _dictEn {
  final cached = _mergedEn;
  if (cached != null) return cached;
  final merged = <String, String>{};
  for (final part in <Map<String, String>>[enCommon, enScreens, enWidgets, enMeeting]) {
    for (final entry in part.entries) {
      merged.putIfAbsent(entry.key, () => entry.value);
    }
  }
  _mergedEn = merged;
  return merged;
}

/// Комбинированный русский словарь (ленивая загрузка, однажды).
Map<String, String> get _dictRu {
  final cached = _mergedRu;
  if (cached != null) return cached;
  final merged = <String, String>{};
  for (final part in <Map<String, String>>[ruCommon, ruScreens, ruWidgets, ruMeeting]) {
    for (final entry in part.entries) {
      merged.putIfAbsent(entry.key, () => entry.value);
    }
  }
  _mergedRu = merged;
  return merged;
}

/// Количество зарегистрированных английских записей (для диагностики/тестов).
int get englishEntryCount => _dictEn.length;

/// Количество зарегистрированных русских записей (для диагностики/тестов).
int get russianEntryCount => _dictRu.length;

/// Переводит исходный текст на текущий язык.
///
/// В русской сборке отсутствие словарной записи не должно возвращать китайский
/// исходник в интерфейс: показывается нейтральная русская заглушка, а статический
/// regression-тест отдельно выявляет отсутствующий перевод по словарю.
///
/// - Китайский режим: возвращает исходник.
/// - Русский режим: возвращает перевод или русскую заглушку.
/// - Английский режим: использует английский словарь с прежним fallback.
/// - `args` заменяет заполнители вида {name}.
@visibleForTesting
bool hasRussianTranslation(String source) => _dictRu.containsKey(source);

String tr(String zh, {Map<String, Object>? args}) {
  var s = zh;
  final code = appLocale.value.languageCode;
  if (code == 'ru') {
    s = _dictRu[zh] ?? 'Недоступный текст';
  } else if (code != 'zh') {
    s = _dictEn[zh] ?? zh;
  }
  if (args != null && args.isNotEmpty) {
    for (final entry in args.entries) {
      s = s.replaceAll('{${entry.key}}', '${entry.value}');
    }
  }
  return s;
}

/// Локализует UI-строку, если ей передали исходный ключ словаря, но не переводит
/// повторно уже русские/технические строки. Общие компоненты используют этот
/// адаптер, потому что их вызывающие стороны исторически передают как исходные
/// китайские ключи, так и уже переведённый результат tr().
String trIfNeeded(String text) {
  if (_dictRu.containsKey(text)) return tr(text);
  final hasCjk = RegExp(r'[\\u3400-\\u9fff]').hasMatch(text);
  final hasCyrillic = RegExp(r'[\\u0400-\\u04ff]').hasMatch(text);
  if (hasCjk && !hasCyrillic) return tr(text);
  return text;
}

/// Переводит пользовательские сообщения, которые приходят из сервисов как строки.
///
/// Сервисные результаты могут содержать динамические значения, поэтому простого
/// tr(source) недостаточно: шаблон нужно сопоставить отдельно и передать параметры.
/// Неизвестные китайские сообщения не должны утекать в русский интерфейс.
String trUserMessage(String source) {
  final hasCjk = RegExp(r'[\u3400-\u9fff]').hasMatch(source);
  if (!hasCjk) {
    // This helper is used at UI boundaries for service results and exceptions.
    // In a Russian-only build, unknown English-only messages must not leak into
    // the UI. Keep already localized Russian text; use a neutral fallback for
    // foreign text so an unknown status is not mislabeled as a failure.
    final hasCyrillic = RegExp(r'[\u0400-\u04ff]').hasMatch(source);
    final hasLatin = RegExp(r'[A-Za-z]').hasMatch(source);
    // Mixed Russian/English exception text is still untranslated UI output.
    // Prefer a safe fallback over leaking fragments such as "Ошибка: SocketException".
    if (hasCyrillic && hasLatin) {
      return 'Сообщение недоступно на русском языке';
    }
    if (hasCyrillic) return source;
    if (hasLatin) return 'Сообщение недоступно на русском языке';
    return source;
  }
  final exact = _dictRu[source];
  if (exact != null) return exact;

  final minimumMatch =
      RegExp(r'不能小于\s*([0-9]+(?:\.[0-9]+)?)').firstMatch(source);
  if (minimumMatch != null) {
    return tr('不能小于 {min}', args: {'min': minimumMatch.group(1)!});
  }
  final maximumMatch =
      RegExp(r'不能大于\s*([0-9]+(?:\.[0-9]+)?)').firstMatch(source);
  if (maximumMatch != null) {
    return tr('不能大于 {max}', args: {'max': maximumMatch.group(1)!});
  }
  const installedPrefix = '已装上「';
  if (source.startsWith(installedPrefix) && source.endsWith('」')) {
    return tr('已装上「{name}」', args: {
      'name': source.substring(installedPrefix.length, source.length - 1),
    });
  }
  const writeFailurePrefix = '写入技能目录失败（';
  if (source.startsWith(writeFailurePrefix) && source.endsWith('）')) {
    return tr('写入技能目录失败：{error}', args: {
      'error': _localizedDynamicError(
        source.substring(writeFailurePrefix.length, source.length - 1),
      ),
    });
  }
  const backupFailurePrefix = '解析备份失败：';
  if (source.startsWith(backupFailurePrefix)) {
    return tr('解析备份失败：{error}', args: {
      'error': _localizedDynamicError(source.substring(backupFailurePrefix.length),),
    });
  }
  const protectedPrefix = '系统核心入口「';
  const protectedSuffix = '」受保护，不可隐藏';
  if (source.startsWith(protectedPrefix) && source.endsWith(protectedSuffix)) {
    return tr('系统核心入口「{target}」受保护，不可隐藏', args: {
      'target': source.substring(protectedPrefix.length, source.length - protectedSuffix.length),
    });
  }
  const protectedEntrySuffix = '」不可隐藏';
  if (source.startsWith(protectedPrefix) && source.endsWith(protectedEntrySuffix)) {
    return tr('系统核心入口「{target}」不可隐藏', args: {
      'target': source.substring(protectedPrefix.length, source.length - protectedEntrySuffix.length),
    });
  }
  const restoredPrefix = '已恢复 ';
  const restoredSuffix = ' 个模型配置与偏好设置';
  if (source.startsWith(restoredPrefix) && source.endsWith(restoredSuffix)) {
    return tr('已恢复 {count} 个模型配置与偏好设置', args: {
      'count': source.substring(restoredPrefix.length, source.length - restoredSuffix.length),
    });
  }
  const versionPrefix = '目标功能版本已变化（当前 v';
  const versionSuffix = '），请重新预览';
  if (source.startsWith(versionPrefix) && source.endsWith(versionSuffix)) {
    return tr('目标功能版本已变化（当前 v{version}），请重新预览', args: {
      'version': source.substring(versionPrefix.length, source.length - versionSuffix.length),
    });
  }
  const dynamicMessages = <(String, String)>[
    ('隐藏功能入口：', '隐藏功能入口：{name}'),
    ('隐藏界面入口：', '隐藏界面入口：{name}'),
    ('回退功能：', '回退功能：{name}'),
    ('卸载功能：', '卸载功能：{name}'),
    ('安装失败：', '安装失败：{error}'),
  ];
  for (final entry in dynamicMessages) {
    if (source.startsWith(entry.$1)) {
      final isError = entry.$2.contains('{error}');
      final value = source.substring(entry.$1.length);
      return tr(entry.$2, args: {
        isError ? 'error' : 'name':
            isError ? _localizedDynamicError(value) : value,
      });
    }
  }
  return tr('操作失败');
}

/// Prevent provider/install error details from leaking untranslated English or
/// Chinese into the Russian UI. The original error remains available to
/// diagnostic logging; only the user-facing detail is normalized.
String _localizedDynamicError(String raw) {
  final value = raw.trim();
  if (value.isEmpty) return tr('未知原因');

  final localized = trUserMessage(value);
  final hasCjk = RegExp(r'[\u3400-\u9fff]').hasMatch(localized);
  final hasLatin = RegExp(r'[A-Za-z]').hasMatch(localized);
  return hasCjk || hasLatin ? tr('未知原因') : localized;
}

/// Только для тестов: очищает кэш комбинированных словарей.
@visibleForTesting
void resetTranslationCache() {
  _mergedEn = null;
  _mergedRu = null;
}
