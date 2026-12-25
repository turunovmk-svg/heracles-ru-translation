import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heracles/i18n/l10n.dart';
import 'package:heracles/models/settings.dart';
import 'package:heracles/screens/settings_screen.dart';
import 'package:heracles/services/app_update_service.dart';
import 'package:heracles/theme/app_theme.dart';
import 'package:heracles/widgets/h_ui/h_button.dart';
import 'package:heracles/widgets/tool_call_card.dart' show MarkdownLite;
import 'package:url_launcher/url_launcher.dart';

void main() {
  group('AppUpdateService', () {
    test('known APK download failures are localized in Russian', () {
      setAppLocale('ru');
      expect(
        AppUpdateService.describeDownloadError(
          const FileSystemException('安装包校验失败（可能返回了网页而非 APK）'),
        ),
        'Не удалось проверить установочный файл: вместо APK, возможно, получена веб-страница.',
      );
      expect(
        AppUpdateService.describeDownloadError(
          const FileSystemException('安装包下载失败'),
        ),
        'Не удалось скачать установочный файл.',
      );
      final unknown = AppUpdateService.describeDownloadError(
        const FileSystemException('未知中文下载错误'),
      );
      expect(RegExp(r'[\u3400-\u9fff]').hasMatch(unknown), isFalse,
          reason: 'Неизвестная китайская ошибка не должна попадать в русское UI.');
      expect(unknown, 'Не удалось выполнить операцию.');
    });
    test('isNewerVersion compares semver numerically', () {
      expect(AppUpdateService.isNewerVersion('v1.0.10', '1.0.9'), isTrue);
      expect(AppUpdateService.isNewerVersion('1.0.11', '1.0.10+50'), isTrue);
      expect(AppUpdateService.isNewerVersion('v2.0.0', '1.9.9'), isTrue);
      expect(AppUpdateService.isNewerVersion('v1.0.10', '1.0.10'), isFalse);
      expect(AppUpdateService.isNewerVersion('v1.0.9', '1.0.10'), isFalse);
    });

    test('parseReleaseJson prefers APK asset URL from Gitee payload', () {
      final info = AppUpdateService.parseReleaseJson(
        {
          'tag_name': 'v1.0.11',
          'name': 'Heracles v1.0.11',
          'body': '新增自动更新弹窗与官网直链',
          'assets': [
            {
              'name': 'Heracles-v1.0.11-arm64.apk',
              'browser_download_url':
                  'https://gitee.com/theohowie/heracles/releases/download/v1.0.11/Heracles-v1.0.11-arm64.apk',
            },
          ],
        },
        source: 'Gitee',
        fallbackPageUrl: AppUpdateService.kGiteeReleasesPage,
      );

      expect(info, isNotNull);
      expect(info!.version, '1.0.11');
      expect(info.tagName, 'v1.0.11');
      expect(info.notes, 'Описание изменений доступно только на исходном языке.');

      final englishNotes = AppUpdateService.parseReleaseJson(
        {
          'tag_name': 'v1.0.12',
          'body': 'Includes stability improvements.',
        },
        source: 'GitHub',
        fallbackPageUrl: AppUpdateService.kGithubReleasesPage,
      );
      expect(englishNotes?.notes, 'Includes stability improvements.');
      expect(info.downloadUrl, endsWith('Heracles-v1.0.11-arm64.apk'));
      expect(info.source, 'Gitee');
    });
  });

  group('AboutPage website link & update check', () {
    testWidgets('tapping translated project website opens official website URL', (tester) async {
      setAppLocale('ru');
      Uri? openedUri;
      LaunchMode? openedMode;

      await tester.pumpWidget(
        MaterialApp(
          home: HueScope(
            hue: Hue.forTheme(AppThemeStyle.bw, false),
            child: AboutPage(
              urlOpener: (uri, mode) async {
                openedUri = uri;
                openedMode = mode;
                return true;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final websiteLabel = tr('项目官网');
      await tester.scrollUntilVisible(find.text(websiteLabel), 200);
      await tester.tap(find.text(websiteLabel));
      await tester.pumpAndSettle();

      expect(openedUri, Uri.parse(AppUpdateService.kWebsiteUrl));
      expect(openedMode, LaunchMode.externalApplication);
    });

    testWidgets('showAppUpdateDialog renders localized title and update button, and installs APK in-app', (
      tester,
    ) async {
      setAppLocale('ru');
      String? downloadedUrl;
      String? installedPath;

      await tester.pumpWidget(
        MaterialApp(
          home: HueScope(
            hue: Hue.forTheme(AppThemeStyle.bw, false),
            child: Builder(
              builder: (ctx) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => showAppUpdateDialog(
                      ctx,
                      const AppUpdateInfo(
                        version: '1.0.12',
                        tagName: 'v1.0.12',
                        title: 'Heracles v1.0.12',
                        notes: '## 更新亮点\n- **PPTX 视觉预览**\n- 微信主动关怀',
                        downloadUrl:
                            'https://gitee.com/theohowie/heracles/releases/download/v1.0.12/Heracles-v1.0.12-arm64.apk',
                        source: 'Gitee',
                      ),
                      apkDownloader: (url, tag, onProgress, cancelToken) async {
                        downloadedUrl = url;
                        onProgress(50, 100);
                        onProgress(100, 100);
                        return '/cache/updates/Heracles-$tag-arm64.apk';
                      },
                      apkInstaller: (path) async {
                        installedPath = path;
                        return (ok: true, needsPermission: false, error: null);
                      },
                    ),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('${tr('发现新版本')} v1.0.12'), findsOneWidget);
      expect(find.byType(MarkdownLite), findsOneWidget);
      expect(find.byType(HButton), findsNWidgets(2));
      expect(find.text(tr('现在更新')), findsOneWidget);

      await tester.tap(find.text(tr('现在更新')));
      await tester.pumpAndSettle();

      expect(
        downloadedUrl,
        'https://gitee.com/theohowie/heracles/releases/download/v1.0.12/Heracles-v1.0.12-arm64.apk',
      );
      expect(installedPath, '/cache/updates/Heracles-v1.0.12-arm64.apk');
    });
  });
}
