/// Heracles 的国际化底座（v0.5.1 第一版）。
///
/// ## 为什么不用 `gen_l10n` / ARB / 代码生成
///
/// 这个 App 的中文文案是**直接写在控件里**的（`Text('新建会话')`），
/// 全量改造成 `AppLocalizations.of(context).newChat` 要动两千多处调用点，
/// 而且每改一次文案就得重新生成代码。
///
/// 第一版取「**按中文原文查表**」的做法：
///
/// ```dart
/// Text(tr('新建会话'))              // → ru: "Перевод отсутствует"
/// Text(tr('共 {n} 条', args: {'n': n}))
/// ```
///
/// **缺词条时原样返回中文** —— 所以「只翻了一半」不会渲染出乱码或空串，
/// 而是 в русском режиме отображается русский. Это безопасный откат: лучше часть на русском, чем пусто.
///
/// ## 词条归属（各区域各自维护，互不冲突）
///
/// | 文件 | 归属 | 内容 |
/// |---|---|---|
/// | `ru_common.dart` |通用 |按钮、状态、单位、跨模块文案 |
/// | `ru_screens.dart` | 前端界面线 | `app/lib/screens/**` 的文案 |
/// | `ru_widgets.dart` | 前端组件线 | `app/lib/widgets/**` 的文案 |
/// | `ru_meeting.dart` | 会议线 | `app/lib/meeting/**` 的文案 |
///
/// key **必须与代码里的中文字面量逐字一致**（含全角标点）。
library;

import 'package:flutter/widgets.dart';

import 'ru_common.dart';
import 'ru_screens.dart';
import 'ru_widgets.dart';
import 'ru_meeting.dart';

/// 当前语言（默认 Russian）。改动后 App 根会整体重建.
final ValueNotifier<Locale> appLocale = ValueNotifier(const Locale('ru'));

/// поддерживаемые языки; порядок определяет порядок отображения в настройках.
const List<Locale> kSupportedLocales = <Locale>[Locale('ru')];

/// Названия языков на своих языках.
const Map<String, String> kLanguageNames = <String, String>{
  'ru': 'Русский',
};

/// Helper for language code conversion
/// Maps display names to language codes
Map<String, String> _languageCodeMap = {
  'русский': 'ru',
  'Русский': 'ru',
  'русский': 'ru',
  'Русский': 'ru',
  'english': 'en',
  'english': 'en',
  'chinese': 'zh',
  'chinese': 'zh',
  '中文': 'zh',
  '中文': 'zh',
};

/// Current language is Russian?
bool get isRussian => appLocale.value.languageCode == 'ru';

/// Current language is English?
bool get isEnglish => appLocale.value.languageCode == 'en';

/// Current language is Chinese?
bool get isChinese => appLocale.value.languageCode == 'zh';

/// Switch language. Supports 'ru', 'en', 'zh' by code or display name.
/// Empty/unknown values are ignored, doesn't throw.
void setAppLocale(String? languageCode) {
  final code = (languageCode ?? '').trim().toLowerCase();
  if (code.isEmpty) return;
  // Map display names to language codes
  final codeFromMap = _languageCodeMap[code];
  final effectiveCode = codeFromMap ?? code;
  if (code != 'ru' && code != 'en' && code != 'zh') return;
  if (appLocale.value.languageCode == effectiveCode) return;
  appLocale.value = Locale(effectiveCode);
}

Map<String, String>? _mergedRu;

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

/// Выбирает словарь переводов в зависимости от текущего языка.
Map<String, String> get _dict {
  final code = appLocale.value.languageCode;
  if (code == 'ru') return _dictRu;
  if (code == 'en') return _dictEn; // fallback to English if somehow selected
  return _dictRu; // default to Russian
}

/// Количество зарегистрированных русских записей (для диагностики/тестов).
int get russianEntryCount => _dictRu.length;

/// Переводит китайский исходный текст на текущий язык.

/// - Русский режим: ищет в словаре; если не найдено, возвращает русский原版。
/// - Другие режимы: ищет в словаре; если не найдено, возвращает китайский原版。
/// - `args` использует заполнители {name}, обе языки заменяют их.
String tr(String zh, {Map<String, Object>? args}) {
  var s = zh;
  final code = appLocale.value.languageCode;
  if (code == 'ru') {
    s = _dict[zh] ?? zh;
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
  _mergedRu = null;
}