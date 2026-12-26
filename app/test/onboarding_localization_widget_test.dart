import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heracles/i18n/l10n.dart';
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
        'PRoot Alpine и встроенный Termux полностью готовы',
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

      // The model step contains a nested provider editor; checking only the
      // six top-level pages misses untranslated labels inside this real modal.
      if (step == 2) {
        await tester.ensureVisible(find.byKey(const Key('onboarding-add-provider-btn')));
        await tester.tap(find.byKey(const Key('onboarding-add-provider-btn')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('onboarding-provider-name')), findsOneWidget);
        final sheetTexts = tester.widgetList<Text>(find.byType(Text));
        final sheetUntranslated = sheetTexts
            .map((widget) => widget.data ?? widget.textSpan?.toPlainText() ?? '')
            .where((text) => cjk.hasMatch(text) ||
                text.contains('Недоступный текст') ||
                text.contains('Перевод отсутствует'))
            .toList();
        expect(
          sheetUntranslated,
          isEmpty,
          reason: 'Untranslated visible text in provider editor: ${sheetUntranslated.join(' | ')}',
        );
        final fieldDecorations = tester.widgetList<InputDecorator>(
          find.byType(InputDecorator),
        );
        final untranslatedFieldText = fieldDecorations
            .expand((field) => <String>[
                  field.decoration.labelText ?? '',
                  field.decoration.hintText ?? '',
                  field.decoration.helperText ?? '',
                  field.decoration.errorText ?? '',
                ])
            .where((text) => cjk.hasMatch(text) ||
                text.contains('Недоступный текст') ||
                text.contains('Перевод отсутствует'))
            .toList();
        expect(
          untranslatedFieldText,
          isEmpty,
          reason: 'Untranslated field decoration in provider editor: ${untranslatedFieldText.join(' | ')}',
        );
        Navigator.of(tester.element(find.byKey(const Key('onboarding-provider-name')))).pop();
        await tester.pumpAndSettle();
      }

      if (step == 2) {
        // Exercise the actual provider editor and model picker, not just the
        // step-3 landing card. These were previously unverified UI surfaces.
        await tester.tap(find.byKey(const Key('onboarding-add-provider-btn')));
        await tester.pumpAndSettle();

        for (final label in <String>[
          'Название',
          'Базовый URL',
          'Модель',
          'API-ключ',
          'Сохранить',
        ]) {
          expect(find.text(label), findsWidgets,
              reason: 'Provider editor must show Russian label: $label');
        }

        var sheetTexts = tester
            .widgetList<Text>(find.byType(Text))
            .map((widget) => widget.data ?? widget.textSpan?.toPlainText() ?? '')
            .toList();
        expect(
          sheetTexts.where((text) =>
              cjk.hasMatch(text) ||
              text.contains('Недоступный текст') ||
              text.contains('Перевод отсутствует')),
          isEmpty,
          reason: 'Provider editor contains untranslated text',
        );

        await tester.ensureVisible(find.byKey(const Key('onboarding-model-pick')));
        await tester.tap(find.byKey(const Key('onboarding-model-pick')));
        await tester.pumpAndSettle();
        expect(find.text('Выбрать модель'), findsOneWidget);
        expect(find.text('Поиск модели'), findsOneWidget);
        expect(find.text('Нет доступных моделей'), findsOneWidget);

        sheetTexts = tester
            .widgetList<Text>(find.byType(Text))
            .map((widget) => widget.data ?? widget.textSpan?.toPlainText() ?? '')
            .toList();
        expect(
          sheetTexts.where((text) =>
              cjk.hasMatch(text) ||
              text.contains('Недоступный текст') ||
              text.contains('Перевод отсутствует')),
          isEmpty,
          reason: 'Model picker contains untranslated text',
        );

        Navigator.of(tester.element(find.byKey(const Key('onboarding-model-search')))).pop();
        await tester.pumpAndSettle();
        Navigator.of(tester.element(find.byKey(const Key('onboarding-provider-name')))).pop();
        await tester.pumpAndSettle();
      }

      if (step < expectedByStep.length - 1) {
        final next = find.byKey(const Key('onboarding-next'));
        await tester.ensureVisible(next);
        await tester.tap(next);
        await tester.pumpAndSettle();
      }
    }
  });

  testWidgets('fresh-install onboarding shows Russian sandbox activation copy',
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
            'installed': false,
            'termuxInstalled': false,
            'rootfsSummary': 'bundled-minimal',
            'prootReady': false,
            'channels': <Object?>[],
          };
        case 'activate':
          return <String, Object?>{
            'ok': true,
            'installed': true,
            'termuxInstalled': true,
            'prootReady': true,
          };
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

    expect(find.text('Шаг 1 · Активация песочницы'), findsOneWidget);
    expect(find.text('Не активировано'), findsOneWidget);
    expect(
      find.text(
        'PRoot Alpine + встроенный Termux (совместная активация одним нажатием)',
      ),
      findsOneWidget,
    );
    expect(
      find.text('Активировать PRoot + Termux одним нажатием'),
      findsOneWidget,
    );

    final cjk = RegExp(r'[\\u3400-\\u9fff]');
    final visibleTexts = tester
        .widgetList<Text>(find.byType(Text))
        .map((widget) => widget.data ?? widget.textSpan?.toPlainText() ?? '')
        .toList();
    expect(
      visibleTexts.where((text) =>
          cjk.hasMatch(text) ||
          text.contains('Недоступный текст') ||
          text.contains('Перевод отсутствует')),
      isEmpty,
      reason: 'Fresh-install sandbox step contains untranslated copy',
    );
  });

}
