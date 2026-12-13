import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:iptv/core/strings.dart';
import 'package:iptv/core/theme/app_theme.dart';
import 'package:iptv/core/theme/tokens.dart';
import 'package:iptv/core/widgets/update_banner.dart';
import 'package:iptv/data/app_version.dart';
import 'package:iptv/data/update_repository.dart';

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
      'detects newer GitHub release and picks matching platform asset',
      () async {
        final client = MockClient((request) async {
          return http.Response(
            jsonEncode({
              'tag_name': 'v2026.12.13+2',
              'html_url': 'https://github.com/mdalamins20/IPTv/releases/tag/v2026.12.13+2',
              'body': 'Improved player controls.',
              'assets': [
                {
                  'name': 'iptv-2026.12.13.2-android-64bit-arm64-v8a.apk',
                  'browser_download_url':
                      'https://example.com/android-arm64.apk',
                },
                {
                  'name': 'iptv-2026.12.13.2-android-32bit-armeabi-v7a.apk',
                  'browser_download_url': 'https://example.com/android-v7a.apk',
                },
                {
                  'name': 'iptv-2026.12.13.2-ios-unsigned.ipa',
                  'browser_download_url':
                      'https://example.com/ios-unsigned.ipa',
                },
                {
                  'name': 'iptv-2026.12.13.2-windows-x64.zip',
                  'browser_download_url': 'https://example.com/windows-x64.zip',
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

        final androidUpdate = await repo.checkForUpdate(
          platform: TargetPlatform.android,
        );
        expect(androidUpdate, isNotNull);
        expect(androidUpdate!.version.raw, '2026.12.13+2');
        expect(
          androidUpdate.downloadUrl,
          'https://example.com/android-arm64.apk',
        );

        final iosUpdate = await repo.checkForUpdate(
          platform: TargetPlatform.iOS,
        );
        expect(iosUpdate!.downloadUrl, 'https://example.com/ios-unsigned.ipa');

        final windowsUpdate = await repo.checkForUpdate(
          platform: TargetPlatform.windows,
        );
        expect(
          windowsUpdate!.downloadUrl,
          'https://example.com/windows-x64.zip',
        );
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
          platform: TargetPlatform.linux,
        );
        expect(update, isNotNull);
        expect(update!.version.raw, '2026.12.13+3');
      },
    );

    test('returns null when already on latest version', () async {
      final client = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'tag_name': 'v2026.12.13+2',
            'html_url': 'https://github.com/mdalamins20/IPTv/releases/tag/v2026.12.13+2',
            'assets': [],
          }),
          200,
        );
      });

      final repo = UpdateRepository(
        httpClient: client,
        currentVersion: '2026.12.13+2',
      );
      expect(await repo.checkForUpdate(), isNull);
    });
  });

  group('UpdateBanner', () {
    testWidgets('shows update available banner and dismisses cleanly', (
      tester,
    ) async {
      final client = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'tag_name': 'v2026.12.13+2',
            'html_url': 'https://github.com/mdalamins20/IPTv/releases/tag/v2026.12.13+2',
            'assets': [],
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
          ],
          child: MaterialApp(
            theme: buildTheme(darkScheme),
            home: const Scaffold(body: UpdateBanner()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(AppStrings.updateAvailableTitle('2026.12.13+2')),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip(AppStrings.close));
      await tester.pump();
      expect(
        find.text(AppStrings.updateAvailableTitle('2026.12.13+2')),
        findsNothing,
      );
    });
  });
}
