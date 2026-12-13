import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:iptv/core/strings.dart';
import 'package:iptv/core/theme/app_theme.dart';
import 'package:iptv/core/theme/tokens.dart';
import 'package:iptv/core/widgets/forced_update_dialog.dart';
import 'package:iptv/data/app_version.dart';
import 'package:iptv/data/update_repository.dart';

class _FakeUpdateInstaller extends UpdateInstaller {
  _FakeUpdateInstaller();

  bool downloaded = false;
  bool installed = false;

  @override
  Future<File> downloadRelease(
    UpdateRelease release, {
    required ValueChanged<UpdateDownloadProgress> onProgress,
  }) async {
    onProgress(
      const UpdateDownloadProgress(
        receivedBytes: 512 * 1024,
        totalBytes: 1024 * 1024,
      ),
    );
    onProgress(
      const UpdateDownloadProgress(
        receivedBytes: 1024 * 1024,
        totalBytes: 1024 * 1024,
      ),
    );
    downloaded = true;
    final temp = File('${Directory.systemTemp.path}/iptv_test_update.apk');
    temp.writeAsBytesSync(const [1, 2, 3, 4]);
    return temp;
  }

  @override
  Future<UpdateInstallOutcome> installFile(
    File file,
    UpdateRelease release,
  ) async {
    installed = true;
    return UpdateInstallOutcome.started;
  }
}

void main() {
  group('AppVersion', () {
    test('parses and compares dated YYYY.MM.DD+N versions accurately', () {
      final v1 = AppVersion.tryParse('2026.12.13+1')!;
      final v2 = AppVersion.tryParse('v2026.12.13+2')!;
      final v3 = AppVersion.tryParse('2026.12.14+1')!;
      final legacy = AppVersion.tryParse('1.0.0')!;

      expect(v2.isNewerThan(v1), isTrue);
      expect(v1.isNewerThan(v2), isFalse);
      expect(v3.isNewerThan(v2), isTrue);
      expect(v1.isNewerThan(legacy), isTrue);
      expect(v1, AppVersion.tryParse('v2026.12.13+1'));
    });
  });

  group('UpdateRepository', () {
    test(
      'picks 64-bit, 32-bit Android, iOS, and Windows assets accurately',
      () async {
        final client = MockClient((request) async {
          return http.Response(
            jsonEncode({
              'tag_name': 'v2026.12.13+3',
              'html_url': 'https://github.com/mdalamins20/IPTv/releases/tag/v2026.12.13+3',
              'body': '- Added brightness & subtitle controls',
              'assets': [
                {
                  'name': 'iptv-2026.12.13.3-android-64bit-arm64-v8a.apk',
                  'browser_download_url': 'https://example.com/android-64.apk',
                },
                {
                  'name': 'iptv-2026.12.13.3-android-32bit-armeabi-v7a.apk',
                  'browser_download_url': 'https://example.com/android-32.apk',
                },
                {
                  'name': 'iptv-2026.12.13.3-ios-unsigned.ipa',
                  'browser_download_url':
                      'https://example.com/ios-unsigned.ipa',
                },
                {
                  'name': 'iptv-2026.12.13.3-windows-x64-setup.exe',
                  'browser_download_url':
                      'https://example.com/windows-x64-setup.exe',
                },
                {
                  'name': 'iptv-2026.12.13.3-linux-x64.deb',
                  'browser_download_url': 'https://example.com/linux-x64.deb',
                },
                {
                  'name': 'iptv-2026.12.13.3-macos.dmg',
                  'browser_download_url': 'https://example.com/macos.dmg',
                },
              ],
            }),
            200,
          );
        });

        final repo = UpdateRepository(
          httpClient: client,
          currentVersion: '2026.12.13+1',
        );

        final arm64 = await repo.checkForUpdate(
          platform: TargetPlatform.android,
          androidAbi: 'arm64-v8a',
        );
        expect(arm64!.downloadUrl, 'https://example.com/android-64.apk');

        final arm32 = await repo.checkForUpdate(
          platform: TargetPlatform.android,
          androidAbi: 'armeabi-v7a',
        );
        expect(arm32!.downloadUrl, 'https://example.com/android-32.apk');

        final ios = await repo.checkForUpdate(platform: TargetPlatform.iOS);
        expect(ios!.downloadUrl, 'https://example.com/ios-unsigned.ipa');

        final win = await repo.checkForUpdate(platform: TargetPlatform.windows);
        expect(win!.downloadUrl, 'https://example.com/windows-x64-setup.exe');

        final linux = await repo.checkForUpdate(platform: TargetPlatform.linux);
        expect(linux!.downloadUrl, 'https://example.com/linux-x64.deb');

        final macos = await repo.checkForUpdate(platform: TargetPlatform.macOS);
        expect(macos!.downloadUrl, 'https://example.com/macos.dmg');
      },
    );

    test(
      'falls back to releases/latest redirect when GitHub API is rate limited',
      () async {
        final client = MockClient((request) async {
          if (request.url.host == 'api.github.com') {
            return http.Response('{"message":"API rate limit exceeded"}', 403);
          }
          return http.Response(
            '',
            302,
            headers: {
              'location': 'https://github.com/mdalamins20/IPTv/releases/tag/v2026.12.13%2B3',
            },
          );
        });

        final repo = UpdateRepository(
          httpClient: client,
          currentVersion: '2026.12.13+1',
        );

        final update = await repo.checkForUpdate(
          platform: TargetPlatform.android,
          androidAbi: 'armeabi-v7a',
        );
        expect(update, isNotNull);
        expect(update!.version.raw, '2026.12.13+3');
        expect(update.downloadUrl, contains('android-32bit-armeabi-v7a.apk'));
      },
    );
  });

  group('ForcedUpdateGate', () {
    testWidgets(
      'blocks app with What\'s new popup, Close exits app, Update now downloads and installs',
      (tester) async {
        var closedApp = false;
        var tappedUnderlying = false;
        final installer = _FakeUpdateInstaller();
        final client = MockClient((_) async {
          return http.Response(
            jsonEncode({
              'tag_name': 'v2026.12.13+3',
              'html_url': 'https://github.com/mdalamins20/IPTv/releases/tag/v2026.12.13+3',
              'body': '- feat: add brightness, subtitles, and quality control',
              'assets': [
                {
                  'name': 'iptv-2026.12.13.3-android-64bit-arm64-v8a.apk',
                  'browser_download_url': 'https://example.com/update.apk',
                },
              ],
            }),
            200,
          );
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              updateRepositoryProvider.overrideWithValue(
                UpdateRepository(
                  httpClient: client,
                  currentVersion: '2026.12.13+1',
                  enableAutoCheck: true,
                ),
              ),
              updateInstallerProvider.overrideWithValue(installer),
            ],
            child: MaterialApp(
              theme: buildTheme(darkScheme),
              home: ForcedUpdateGate(
                onCloseApp: () => closedApp = true,
                child: Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () => tappedUnderlying = true,
                      child: const Text('Underlying App'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();

        expect(
          find.text(AppStrings.updateRequiredTitle('2026.12.13+3')),
          findsOneWidget,
        );
        expect(find.text(AppStrings.whatsNew), findsOneWidget);
        expect(
          find.text('- feat: add brightness, subtitles, and quality control'),
          findsOneWidget,
        );

        // Underlying app is blocked behind the modal barrier.
        await tester.tap(find.text('Underlying App'), warnIfMissed: false);
        expect(tappedUnderlying, isFalse);

        // Close exits the app.
        await tester.tap(find.text(AppStrings.close));
        await tester.pump();
        expect(closedApp, isTrue);

        // Update now downloads in-app and triggers installer.
        await tester.tap(find.text(AppStrings.updateNow));
        await tester.pump();
        await tester.pump();
        expect(installer.downloaded, isTrue);
        expect(installer.installed, isTrue);
      },
    );
  });
}
