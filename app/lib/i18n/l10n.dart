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
/// Text(tr('新建会话'))              // → en: "New chat"
/// Text(tr('共 {n} 条', args: {'n': n}))
/// ```
///
/// **缺词条时原样返回中文** —— 所以「只翻了一半」不会渲染出乱码或空串，
/// 而是在 некитайском режиме отображается китайский. Это безопасный откат: лучше часть на китайском, чем пусто.
///
/// ## 词条归属（各区域各自维护，互不冲突）
///
/// | 文件 | 归属 | 内容 |
/// |---|---|---|
/// | `en_common.dart` | 通用 | 按钮、状态、单位、跨模块文案 |
/// | `en_screens.dart` | 前端界面线 | `app/lib/screens/**` 的文案 |
/// | `en_widgets.dart` | 前端组件线 | `app/lib/widgets/**` 的文案 |
/// | `en_meeting.dart` | 会议线 | `app/lib/meeting/**` 的文案 |
/// | `ru_common.dart` | 通用 (RU) | перевод на русский |
/// | `ru_screens.dart` | 前端界面线 (RU) | перевод на русский |
/// | `ru_widgets.dart` | 前端组件线 (RU) | перевод на русский |
/// | `ru_meeting.dart` | 会议线 (RU) | перевод на русский |
///
/// key **必须与代码里的中文字面量逐字一致**（含全角标点）。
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

/// 当前语言（默认中文）。改动后 App 根会整体重建。
final ValueNotifier<Locale> appLocale = ValueNotifier(const Locale('zh'));

/// 支持的语言；顺序即设置页展示顺序。
const List<Locale> kSupportedLocales = <Locale>[Locale('zh'), Locale('en'), Locale('ru')];

/// 中文（默认语言）的显示名 —— 用各自语言的写法，切换列表里更好认。
const Map<String, String> kLanguageNames = <String, String>{
  'zh': '中文',
  'en': 'English',
  'ru': 'Русский',
};

/// Current language is English?
bool get isEnglish => appLocale.value.languageCode == 'en';

/// Current language is Russian?
bool get isRussian => appLocale.value.languageCode == 'ru';

/// 切换 язык. Поддерживает 'zh', 'en', 'ru'.空值/未知值 игнорируются, не бросает исключений.
void setAppLocale(String? languageCode) {
  final code = (languageCode ?? '').trim().toLowerCase();
  if (code.isEmpty) return;
  if (code != 'zh' && code != 'en' && code != 'ru') return;
  if (appLocale.value.languageCode == code) return;
  appLocale.value = Locale(code);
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

/// Выбирает словарь переводов в зависимости от текущего языка.
Map<String, String> get _dict {
  final code = appLocale.value.languageCode;
  if (code == 'ru') return _dictRu;
  return _dictEn; // по умолчанию для 'zh' (original Chinese) и 'en'
}

/// Количество зарегистрированных английских записей (для диагностики/тестов).
int get englishEntryCount => _dictEn.length;

/// Количество зарегистрированных русских записей (для диагностики/тестов).
int get russianEntryCount => _dictRu.length;

/// Переводит китайский исходный текст на текущий язык.
///
/// - Китайский режим: возвращает как есть (без конкатенации строк, нулевые накладные расходы).
/// - Английский/русский режим: ищет в словаре; если не найдено, возвращает китайский исходник.
/// - `args` использует заполнители {name}, обе языки заменяют их.
String tr(String zh, {Map<String, Object>? args}) {
  var s = zh;
  final code = appLocale.value.languageCode;
  if (code != 'zh') {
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
  _mergedEn = null;
  _mergedRu = null;
}
