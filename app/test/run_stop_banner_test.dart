// **中断卡：上限 0 不编数 + 不支持续跑时给「重试」**（2026-12-02 真机实验后修）
//
// 真机现象（写网页任务被中断那张卡）：
//   「已用 127969 / 上限 0」  ← 上限没读到却写成 0
//   「该中断不支持续跑」+ 继续按钮置灰 ← 用户只能干看着
//
// 修法：tokensLimit<=0 视为没读到；canContinue=false 时给「重试」入口。

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heracles/theme/app_theme.dart';
import 'package:heracles/widgets/run_stop_banner.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget wrap(Widget child) => MaterialApp(
        theme: buildHeraclesTheme(dark: false),
        builder: (context, inner) => HueScope(
          hue: Hue.forDark(false, 0xFFFF7A45),
          child: inner ?? const SizedBox.shrink(),
        ),
        home: Scaffold(body: child),
      );

  RunStopInfo info({
    int? spent = 127969,
    int? limit = 0,
    bool? canContinue = false,
    String reason = 'network',
  }) =>
      RunStopInfo(
        reason: reason,
        round: 1,
        maxRounds: 3,
        tokensSpent: spent,
        tokensLimit: limit,
        canContinue: canContinue,
      );

  test('unknown run failure summaries never leak foreign-language text', () {
    for (final raw in ['RuntimeError: obscure failure', '未知异常错误']) {
      final summary = humanizeRunFailure(raw);
      expect(RegExp(r'[\u3400-\u9fff]').hasMatch(summary), isFalse);
      expect(RegExp(r'[\u0400-\u04ff]').hasMatch(summary), isTrue);
      expect(summary.toLowerCase(), isNot(contains('backend')));
    }
  });

  test('stop banner fallback reasons are fully Russian', () {
    expect(humanizeRunFailure(''), 'Запуск завершился ошибкой: причина не указана');
    expect(
      info(canContinue: null).continueDisabledReason,
      'Система не сообщила, можно ли продолжить',
    );
  });

  testWidgets('上限 0 ⇒ 只写「已用 N tokens」，不写「上限 0」', (tester) async {
    await tester.pumpWidget(wrap(RunStopBanner(
      info: info(limit: 0),
      onContinue: () {},
      onDismiss: () {},
    )));

    expect(find.textContaining('Использовано токенов: 127969'), findsOneWidget);
    expect(find.textContaining('лимит 0'), findsNothing,
        reason: '上限没读到就是没读到，不许写成 0');
  });

  testWidgets('真实上限 ⇒ 正常显示「已用 / 上限」', (tester) async {
    await tester.pumpWidget(wrap(RunStopBanner(
      info: info(limit: 500000, canContinue: true),
      onContinue: () {},
      onDismiss: () {},
    )));
    expect(find.textContaining('Использовано 127969 / лимит 500000'), findsOneWidget);
  });

  testWidgets('不支持续跑 + 提供重试 ⇒ 出现「重试」按钮，点了回调', (tester) async {
    var retried = 0;
    await tester.pumpWidget(wrap(RunStopBanner(
      info: info(canContinue: false),
      onContinue: () {},
      onDismiss: () {},
      onRetry: () => retried++,
    )));

    expect(find.byKey(const Key('run-stop-retry')), findsOneWidget);
    await tester.tap(find.byKey(const Key('run-stop-retry')));
    await tester.pump();
    expect(retried, 1);
  });

  testWidgets('可续跑时不显示重试（避免两个按钮语义打架）', (tester) async {
    await tester.pumpWidget(wrap(RunStopBanner(
      info: info(canContinue: true),
      onContinue: () {},
      onDismiss: () {},
      onRetry: () {},
    )));
    expect(find.byKey(const Key('run-stop-retry')), findsNothing);
  });
}