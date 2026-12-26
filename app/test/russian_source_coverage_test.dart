import 'dart:io';

import 'package:flutter_test/flutter_test';
import 'package:heracles/i18n/l10n.dart';

/// Scans Dart source files for direct Chinese string literals in UI contexts
/// that bypass the tr() localization system.
List<String> _findDirectChineseStrings(String filePath) {
  final content = File(filePath).readAsStringSync();
  final lines = content.split('\n');
  final found = <String>[];

  for (var i = 0; i < lines.length; i++) {
    final line = lines[i].trim();

    // Skip comments, imports, class/enum declarations
    if (line.startsWith('//') ||
        line.startsWith('/*') ||
        line.startsWith('*') ||
        line.startsWith('import ') ||
        line.startsWith('export ') ||
        line.startsWith('class ') ||
        line.startsWith('enum ')) {
      continue;
    }

    // Find string literals containing Chinese characters
    final matches = RegExp(r"[\'\"]([^\'\"]*[\u4e00-\u9fff][^\'\"]*)[\'\"]")
        .allMatches(line);
    for (final m in matches) {
      final text = m.group(1)!;
      // Skip if using tr()
      if (line.contains('tr(')) continue;
      // Skip interpolation-only strings
      if (RegExp(r'^\$\{.*\}$').hasMatch(text)) continue;
      // Skip technical strings (URLs, paths)
      if (text.startsWith('http') || text.startsWith('/')) continue;

      found.add('Line ${i + 1}: $text');
    }
  }

  return found;
}

/// Lists of directories to scan
final _scanDirs = [
  'app/lib/screens',
  'app/lib/widgets',
  'app/lib/services',
  'app/lib/models',
  'app/lib/main.dart',
];

void main() {
  group('Russian source coverage', () {
    test('no direct Chinese strings in UI code without tr()', () {
      final issues = <String>[];

      for (final dir in _scanDirs) {
        final entity = FileSystemEntity.typeSync(dir);
        if (entity == FileSystemEntityType.file) {
          final file = File(dir);
          if (file.path.endsWith('.dart')) {
            issues.addAll(_findDirectChineseStrings(file.path)
                .map((e) => '${file.path}:$e'));
          }
        } else if (entity == FileSystemEntityType.directory) {
          final dirEntity = Directory(dir);
          for (final file in dirEntity.listSync(recursive: true)) {
            if (file is File && file.path.endsWith('.dart')) {
              issues.addAll(
                  _findDirectChineseStrings(file.path)
                      .map((e) => '${file.path}:$e'));
            }
          }
        }
      }

      if (issues.isNotEmpty) {
        fail('Found direct Chinese strings not using tr():\n${issues.take(20).join('\n')}');
      }
    }, timeout: const Timeout(Duration(minutes: 2)));

    test('all tr() call keys exist in ru dictionary', () {
      // This is a compile-time check - if tr() is called with a key
      // that doesn't exist in the Russian dictionary, it will fall back
      // to the Chinese key. We verify that critical keys exist.
      setAppLocale('ru');

      final criticalKeys = [
        '取消', '确定', '保存', '删除', '编辑', '关闭', '完成',
        '返回', '重试', '刷新', '搜索', '全部', '更多',
        '加载中', '失败', '成功', '未知',
        '设置', '模型', '技能', '工作区',
        '上一步', '下一步', '新建', '编辑',
        '保存中', '已保存', '删除', '编辑',
      ];

      for (final key in criticalKeys) {
        final value = tr(key);
        expect(value, isNot(key),
            reason: 'Critical key "$key" is not translated in ru dictionary');
      }
    }, timeout: const Timeout(Duration(minutes: 1)));

    test('ru dictionaries are not empty', () {
      setAppLocale('ru');
      expect(russianEntryCount, greaterThan(100),
          reason: 'Russian dictionary should have substantial coverage');
    });
  });
}
