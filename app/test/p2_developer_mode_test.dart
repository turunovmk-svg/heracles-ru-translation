import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:heracles/screens/settings_screen.dart';
import 'package:heracles/services/settings_controller.dart';
import 'package:heracles/theme/app_theme.dart';

import 'support/secure_storage_mock.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    installSecureStorageMock();
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  tearDown(removeSecureStorageMock);

  testWidgets('P2：开发者模式默认关闭隐藏高级入口，打开后立即显示', (tester) async {
    tester.view.physicalSize = const Size(600, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final settings = await SettingsController.load();
    expect(settings.value.developerMode, isFalse);

    await tester.pumpWidget(
      HueScope(
        hue: Hue.lightHue,
        child: MaterialApp(
          theme: buildHeraclesTheme(),
          home: SettingsScreen(controller: settings),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 默认关闭：隐藏 Agent 档案 / 沙箱 / 搜索服务
    expect(find.text('Профиль агента'), findsNothing);
    expect(find.text('Песочница'), findsNothing);
    expect(find.text('Поисковый сервис'), findsNothing);

    // Перейти в «Общие настройки»: переключатель находится на этой странице,
    // а не в списке разделов настроек.
    await tester.tap(find.text('Общие настройки').first);
    await tester.pumpAndSettle();
    final devSwitch = find.byKey(const Key('settings-developer-mode-switch'));
    await tester.scrollUntilVisible(
      devSwitch,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(devSwitch);
    await tester.pumpAndSettle();

    expect(settings.value.developerMode, isTrue);
    // На узком экране после возврата виден список разделов.
    // Проверяем, что расширенные пункты появились после включения режима.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Профиль агента'), findsOneWidget);
    expect(find.text('Песочница'), findsOneWidget);
    expect(find.text('Поисковый сервис'), findsOneWidget);
  });
}
