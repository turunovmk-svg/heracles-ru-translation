import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heracles/i18n/l10n.dart';
import 'package:heracles/models/settings.dart';
import 'package:heracles/screens/onboarding_wizard.dart';
import 'package:heracles/services/settings_controller.dart';
import 'package:heracles/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/secure_storage_mock.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('first-run onboarding renders Russian text on all six steps',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    installSecureStorageMock();
    setAppLocale('ru');
    addTearDown(() => setAppLocale('ru'));

    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(const MethodChannel('heracles/sandbox'),
        (call) async {
      switch (call.method) {
        case 'status':
          return <String, Object?>{
            'ok': true,
            'installed': true,
            'termuxInstalled': true,
            'rootfsSummary': 'bundled-minimal',
            'prootReady': true,
            'channels': <Object?>[],
          };
        case 'activate':
          return <String, Object?>{'ok': true};
        default:
          return <String, Object?>{'ok': true};
      }
    });
    messenger.setMockMethodCallHandler(const MethodChannel('heracles/command'),
        (call) async {
      switch (call.method) {
        case 'devicePermissions':
          return <String, Object?>{};
        case 'keepaliveStatus':
          return <String, Object?>{
            'foregroundServiceRunning': false,
            'batteryIgnored': false,
          };
        case 'requestPermission':
          return <String, Object?>{'ok': true, 'granted': false};
        case 'autostartGuide':
          return <String, Object?>{'brand': 'Xiaomi', 'path': 'Настройки'};
        default:
          return null;
      }
    });
    messenger.setMockMethodCallHandler(const MethodChannel('heracles/device'),
        (call) async => <String, Object?>{'ok': true, 'exempt': false});
    addTearDown(() {
      messenger.setMockMethodCallHandler(
          const MethodChannel('heracles/sandbox'), null);
      messenger.setMockMethodCallHandler(
          const MethodChannel('heracles/command'), null);
      messenger.setMockMethodCallHandler(
          const MethodChannel('heracles/device'), null);
    });

    final settings = await SettingsController.load();
    final seed = settings.value.providers.first;
    await settings.updateProvider(seed.copyWith(apiKey: 'sk-test', enabled: true));
    await settings.setActiveProvider(seed.id);

    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => HueScope(
        hue: Hue.lightHue,
        child: child ?? const SizedBox.shrink(),
      ),
      home: OnboardingWizard(settings: settings, onDone: () {}),
    ));
    for (var i = 0; i < 16; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    const expectedByStep = <String, List<String>>{
      'Шаг 1 · Активация песочницы': <String>[
        'Песочница',
        'PRoot Alpine + встроенный Termux (совместная активация одним нажатием)',
      ],
      'Шаг 2 · Выбор оформления': <String>[
        'Светлая / тёмная',
        'Тема',
      ],
      'Шаг 3 · Подключение модели': <String>[
        'Добавить стороннего поставщика моделей',
      ],
      'Шаг 4 · Способ подтверждения управления телефоном': <String>[
        'Разрешения',
        'Способ подтверждения',
      ],
      'Шаг 5 · Включение разрешений': <String>[
        'Доступ к файлам',
        'Работа в фоне',
        'Служба специальных возможностей',
        'Плавающее окно',
        'Автозапуск',
        'Без ограничений батареи',
      ],
      'Шаг 6 · Распознавание речи': <String>[
        'Поставщик распознавания',
        'Голосовые модели',
      ],
    };

    final cjk = RegExp(r'[\u3400-\u9fff]');
    for (var step = 0; step < expectedByStep.length; step++) {
      final title = expectedByStep.keys.elementAt(step);
      expect(find.text(title), findsOneWidget,
          reason: 'The title for onboarding step ${step + 1} must be Russian');
      for (final label in expectedByStep[title]!) {
        await tester.ensureVisible(find.text(label));
        expect(find.text(label), findsWidgets,
            reason: 'Missing Russian onboarding label on step ${step + 1}: $label');
      }

      final renderedTexts = tester.widgetList<Text>(find.byType(Text));
      final untranslated = renderedTexts
          .map((widget) => widget.data ?? widget.textSpan?.toPlainText() ?? '')
          .where((text) => cjk.hasMatch(text) ||
              text.contains('Недоступный текст') ||
              text.contains('Перевод отсутствует'))
          .toList();
      expect(untranslated, isEmpty,
          reason: 'Untranslated visible text on step ${step + 1}: ${untranslated.join(' | ')}');

      if (step < expectedByStep.length - 1) {
        final next = find.byKey(const Key('onboarding-next'));
        await tester.ensureVisible(next);
        await tester.tap(next);
        await tester.pumpAndSettle();
      }
    }
  });
}
