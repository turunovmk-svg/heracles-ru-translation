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
/// Если русская запись отсутствует, интерфейс показывает «Перевод отсутствует»,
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
    s = _dictRu[zh] ?? 'Перевод отсутствует';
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

/// Только для тестов: очищает кэш комбинированных словарей.
@visibleForTesting
void resetTranslationCache() {
  _mergedEn = null;
  _mergedRu = null;
}
