// **后台任务中心**（2026-12-03）—— 状态人话 + 列表行为
//
// 任务跑在后台 Engine 里，用户从抽屉打开这个面板看快照并停/继续。
// 这里钉住：
//  · 状态 → 人话（未知状态**原样显示**，不编）；
//  · 面板真的渲染出任务行（标题/状态/步数）；
//  · 「停止」真的调用 `agentBg.cancel`（不是假按钮）。

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heracles/theme/app_theme.dart';
import 'package:heracles/i18n/l10n.dart';
import 'package:heracles/widgets/background_tasks_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    resetTranslationCache();
    setAppLocale('ru');
  });

  group('状态人话（纯函数）', () {
    test('已知状态都有中文文案', () {
      expect(backgroundTaskStatusLabel('running'), 'Выполняется');
      expect(backgroundTaskStatusLabel('paused'), 'Приостановлено');
      expect(backgroundTaskStatusLabel('completed'), 'Завершено');
      expect(backgroundTaskStatusLabel('failed'), 'Ошибка');
      expect(backgroundTaskStatusLabel('cancelled'), 'Отменено');
      expect(backgroundTaskStatusLabel('waiting_for_network'), 'Ожидание сети');
      expect(backgroundTaskStatusLabel('waiting_for_unlock'), 'Ожидание разблокировки');
      // 等待解锁也算"活动"（用户可以停止它），但它不是可点「继续」的状态
      expect(backgroundTaskIsActive('waiting_for_unlock'), isTrue);
      expect(backgroundTaskStatusLabel('needs_review'), 'Требуется подтверждение');
    });

    test('未知状态也使用俄语文案，不泄漏后端原始值', () {
      expect(backgroundTaskStatusLabel('weird_state'), 'Неизвестный статус');
      expect(backgroundTaskStatusLabel('未知状态'), 'Неизвестный статус');
      expect(backgroundTaskStatusLabel(''), 'Неизвестный статус');
      expect(backgroundTaskStatusLabel('weird_state'), isNot(contains(RegExp(r'[\\u3400-\\u9fff]'))));
    });

    test('只有活动状态才显示操作按钮', () {
      expect(backgroundTaskIsActive('running'), isTrue);
      expect(backgroundTaskIsActive('paused'), isTrue);
      expect(backgroundTaskIsActive('needs_review'), isTrue);
      expect(backgroundTaskIsActive('completed'), isFalse);
      expect(backgroundTaskIsActive('cancelled'), isFalse);
      expect(backgroundTaskIsActive('failed'), isFalse);
    });
  });

  group('подписи фоновых задач остаются на русском', () {
    test('системные ошибки и названия инструментов локализуются, результаты модели сохраняются', () {
      final error = backgroundTaskDetailLabel(
        result: '',
        error: '上次中断前的操作可能已经生效',
        message: '',
      );
      expect(error, isNotEmpty);
      expect(error, isNot(contains('上次中断前的操作可能已经生效')));
      expect(error, isNot(contains(RegExp(r'[\u3400-\u9fff]'))));
      expect(backgroundTaskDetailLabel(result: '', error: '', message: 'write_file'), 'Изменение кода файла');
      expect(backgroundTaskDetailLabel(result: 'Task completed', error: '', message: ''), 'Task completed');
    });
  });

  group('面板渲染与操作', () {
    const channel = MethodChannel('heracles/command');
    late List<String> calls;

    Widget wrap(Widget child) => MaterialApp(
          theme: buildHeraclesTheme(),
          builder: (context, inner) => HueScope(
            hue: Hue.darkHue,
            child: inner ?? const SizedBox.shrink(),
          ),
          home: Scaffold(body: child),
        );

    setUp(() {
      calls = [];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        switch (call.method) {
          case 'agentBg.status':
            return <String, dynamic>{
              'serviceRunning': true,
              'engineReady': true,
              'tasks': <Map<String, dynamic>>[
                {
                  'id': 't1',
                  'status': 'running',
                  'step': 3,
                  'message': 'write_file',
                  'instruction': '写一个网页',
                  'updatedAt': 100,
                },
                {
                  'id': 't2',
                  'status': 'needs_review',
                  'step': 2,
                  'instruction': '发消息给客户',
                  'error': '上次中断前的操作可能已经生效',
                  'updatedAt': 80,
                },
                {
                  'id': 't3',
                  'status': 'completed',
                  'step': 2,
                  'instruction': '整理文件',
                  'result': '完成',
                  'updatedAt': 50,
                },
              ],
            };
          case 'agentBg.cancel':
            return <String, dynamic>{'ok': true};
          case 'agentBg.resumeTask':
            return <String, dynamic>{'ok': true};
          default:
            return <String, dynamic>{'ok': true};
        }
      });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    testWidgets('渲染任务行：标题/状态/步数；已完成的行没有操作按钮', (tester) async {
      await tester.pumpWidget(wrap(Builder(
        builder: (context) => TextButton(
          onPressed: () => showBackgroundTasksSheet(context),
          child: const Text('open'),
        ),
      )));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('Фоновые задачи'), findsOneWidget);
      expect(find.text('写一个网页'), findsOneWidget);
      expect(find.textContaining('Выполняется'), findsWidgets);
      expect(find.textContaining('Шаг 3'), findsWidgets);
      expect(find.text('整理文件'), findsOneWidget);
      expect(find.textContaining('Завершено'), findsWidgets);
      // 只有 running 那行有「停止」；completed 行没有
      expect(find.byKey(const Key('bg-task-stop')), findsOneWidget);
    });

    testWidgets('待确认任务显示「继续」，点了调用 agentBg.resumeTask(id)', (tester) async {
      await tester.pumpWidget(wrap(Builder(
        builder: (context) => TextButton(
          onPressed: () => showBackgroundTasksSheet(context),
          child: const Text('open'),
        ),
      )));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      final confirm = find.byKey(const Key('bg-task-confirm'));
      expect(confirm, findsOneWidget, reason: '待确认任务必须有确认入口');
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(calls, contains('agentBg.resumeTask'), reason: '必须真的下发继续');
    });

    testWidgets('点「停止」真的调用 agentBg.cancel', (tester) async {
      await tester.pumpWidget(wrap(Builder(
        builder: (context) => TextButton(
          onPressed: () => showBackgroundTasksSheet(context),
          child: const Text('open'),
        ),
      )));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('bg-task-stop')));
      await tester.pumpAndSettle();

      expect(calls, contains('agentBg.cancel'), reason: '不许是假按钮');
    });
  });
}
