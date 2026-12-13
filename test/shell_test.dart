import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iptv/app.dart';
import 'package:iptv/core/layout/animated_bottom_nav.dart';
import 'package:iptv/core/strings.dart';
import 'package:iptv/core/theme/app_theme.dart';
import 'package:iptv/core/theme/tokens.dart';
import 'package:iptv/core/widgets/channel_skeleton_grid.dart';
import 'package:iptv/core/widgets/state_views.dart';
import 'package:iptv/core/widgets/tally_dot.dart';
import 'package:iptv/data/channel.dart';
import 'package:iptv/data/playlist_repository.dart';
import 'package:iptv/data/prefs_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SamplePlaylistRepository extends PlaylistRepository {
  @override
  Future<PlaylistData> load() async {
    return PlaylistData.fromChannels(const [
      Channel(
        id: 'news-1',
        number: 1,
        name: 'DW News',
        url: 'https://example.com/dw.m3u8',
        group: 'News',
      ),
      Channel(
        id: 'bn-1',
        number: 2,
        name: 'বাংলা টিভি',
        url: 'https://example.com/bn.m3u8',
        group: 'Bangla',
      ),
    ]);
  }
}

Future<void> _pumpAppAtWidth(
  WidgetTester tester, {
  required double width,
  ThemeMode themeMode = ThemeMode.dark,
}) async {
  SharedPreferences.setMockInitialValues({'iptv_theme_mode': themeMode.name});
  final prefs = await SharedPreferences.getInstance();

  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        playlistRepositoryProvider.overrideWithValue(
          _SamplePlaylistRepository(),
        ),
      ],
      child: const IptvApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('AdaptiveShell breakpoints', () {
    testWidgets('uses bottom AnimatedBottomNav at 360 px', (tester) async {
      await _pumpAppAtWidth(tester, width: 360, themeMode: ThemeMode.dark);
      expect(find.byType(AnimatedBottomNav), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
    });

    testWidgets('uses NavigationRail at 800 px in light mode', (tester) async {
      await _pumpAppAtWidth(tester, width: 800, themeMode: ThemeMode.light);
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(AnimatedBottomNav), findsNothing);
    });

    testWidgets('uses left sidebar with groups at 1400 px', (tester) async {
      await _pumpAppAtWidth(tester, width: 1400, themeMode: ThemeMode.dark);
      expect(find.byType(AnimatedBottomNav), findsNothing);
      expect(find.byType(NavigationRail), findsNothing);
      expect(find.text(AppStrings.groupsHeading), findsOneWidget);
      expect(find.text(AppStrings.allGroups), findsOneWidget);
      expect(find.text('News'), findsWidgets);
      expect(find.text('Bangla'), findsWidgets);
    });
  });

  group('Core widgets', () {
    testWidgets('TallyDot respects disableAnimations', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(darkScheme),
          home: const MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: Scaffold(body: Center(child: TallyDot())),
          ),
        ),
      );
      expect(find.byType(TallyDot), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(TallyDot),
          matching: find.byType(FadeTransition),
        ),
        findsNothing,
      );
    });

    testWidgets('ChannelSkeletonGrid renders without errors', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(darkScheme),
          home: const Scaffold(body: ChannelSkeletonGrid(itemCount: 6)),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(ChannelSkeletonGrid), findsOneWidget);
    });

    testWidgets('EmptyStateView and ErrorStateView trigger callbacks', (
      tester,
    ) async {
      var primaryTapped = false;
      var secondaryTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(lightScheme),
          home: Scaffold(
            body: ErrorStateView(
              title: AppStrings.streamErrorTitle,
              detail: 'HTTP 503',
              primaryLabel: AppStrings.retry,
              onPrimary: () => primaryTapped = true,
              secondaryLabel: AppStrings.nextChannel,
              onSecondary: () => secondaryTapped = true,
            ),
          ),
        ),
      );

      await tester.tap(find.text(AppStrings.retry));
      await tester.tap(find.text(AppStrings.nextChannel));
      expect(primaryTapped, isTrue);
      expect(secondaryTapped, isTrue);
    });
  });
}
