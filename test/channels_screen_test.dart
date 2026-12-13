import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iptv/app.dart';
import 'package:iptv/core/strings.dart';
import 'package:iptv/core/theme/app_theme.dart';
import 'package:iptv/core/theme/tokens.dart';
import 'package:iptv/data/channel.dart';
import 'package:iptv/data/playlist_repository.dart';
import 'package:iptv/data/prefs_repository.dart';
import 'package:iptv/features/channels/widgets/channel_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ListPlaylistRepository extends PlaylistRepository {
  _ListPlaylistRepository(this.channels);

  final List<Channel> channels;
  int liveRefreshCalls = 0;

  @override
  Future<PlaylistData> load() async => PlaylistData.fromChannels(channels);

  @override
  Future<PlaylistData?> fetchLiveUpdate() async {
    liveRefreshCalls++;
    return PlaylistData.fromChannels(channels);
  }
}

List<Channel> _sampleChannels() => const [
  Channel(
    id: 'ch-1',
    number: 1,
    name: 'DW News',
    url: 'https://example.com/1.m3u8',
    group: 'News',
  ),
  Channel(
    id: 'ch-2',
    number: 2,
    name: 'বাংলা টিভি',
    url: 'https://example.com/2.m3u8',
    group: 'Bangla',
  ),
  Channel(
    id: 'ch-3',
    number: 3,
    name: 'Red Bull TV',
    url: 'https://example.com/3.m3u8',
    group: 'Sports',
  ),
];

void main() {
  group('ChannelsScreen and FavoritesScreen', () {
    testWidgets('filters by group chip and debounced search', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      tester.view.physicalSize = const Size(420, 840);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            playlistRepositoryProvider.overrideWithValue(
              _ListPlaylistRepository(_sampleChannels()),
            ),
          ],
          child: const IptvApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('DW News'), findsOneWidget);
      expect(find.text('বাংলা টিভি'), findsOneWidget);
      expect(find.text('Red Bull TV'), findsOneWidget);

      // Select Sports group chip.
      await tester.tap(find.text('Sports').first);
      await tester.pumpAndSettle();
      expect(find.text('Red Bull TV'), findsOneWidget);
      expect(find.text('DW News'), findsNothing);

      // Return to All and search with 200 ms debounce.
      await tester.tap(find.text(AppStrings.allGroups));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'বাংলা');
      await tester.pump(const Duration(milliseconds: 100));
      // Not yet debounced.
      expect(find.text('DW News'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 150));
      expect(find.text('বাংলা টিভি'), findsOneWidget);
      expect(find.text('DW News'), findsNothing);

      // Non-matching search shows exact copy.
      await tester.enterText(find.byType(TextField), 'zzzz');
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text(AppStrings.noSearchMatches('zzzz')), findsOneWidget);
    });

    testWidgets(
      'shows Continue watching when recents exist and hides on search',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'iptv_recents': ['ch-2'],
        });
        final prefs = await SharedPreferences.getInstance();

        tester.view.physicalSize = const Size(420, 840);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              playlistRepositoryProvider.overrideWithValue(
                _ListPlaylistRepository(_sampleChannels()),
              ),
            ],
            child: const IptvApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(AppStrings.continueWatching), findsOneWidget);

        await tester.enterText(find.byType(TextField), 'DW');
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text(AppStrings.continueWatching), findsNothing);
      },
    );

    testWidgets('toggling favorite rebuilds only the targeted card', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final builds = <String, int>{'ch-1': 0, 'ch-2': 0};
      final channels = _sampleChannels().take(2).toList();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: buildTheme(darkScheme),
            home: Scaffold(
              body: Row(
                children: [
                  for (final ch in channels)
                    Expanded(
                      child: _BuildCountingTile(
                        channel: ch,
                        onBuild: () => builds[ch.id] = (builds[ch.id] ?? 0) + 1,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(builds, {'ch-1': 1, 'ch-2': 1});

      final container = ProviderScope.containerOf(
        tester.element(find.byType(Scaffold)),
      );
      container.read(favoritesProvider.notifier).toggle('ch-1');
      await tester.pump();

      expect(builds['ch-1'], 2);
      expect(builds['ch-2'], 1);
    });

    testWidgets('renders 10,000 channels and survives 1.5x text scale', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final huge = List<Channel>.generate(
        10000,
        (i) => Channel(
          id: 'ch-$i',
          number: i + 1,
          name: 'Channel ${i + 1}',
          url: 'https://example.com/$i.m3u8',
          group: 'Group ${i % 10}',
        ),
      );

      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            playlistRepositoryProvider.overrideWithValue(
              _ListPlaylistRepository(huge),
            ),
          ],
          child: const MediaQuery(
            data: MediaQueryData(
              size: Size(360, 800),
              textScaler: TextScaler.linear(1.5),
            ),
            child: IptvApp(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Channel 1'), findsOneWidget);
      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, -1500),
        2000,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('supports swipe-down pull-to-refresh on channels grid', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = _ListPlaylistRepository(_sampleChannels());

      tester.view.physicalSize = const Size(420, 840);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            playlistRepositoryProvider.overrideWithValue(repo),
          ],
          child: const IptvApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(RefreshIndicator), findsOneWidget);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 320));
      await tester.pumpAndSettle();

      expect(repo.liveRefreshCalls, 1);
      expect(find.text(AppStrings.playlistUpdated), findsOneWidget);
    });
  });
}

class _BuildCountingTile extends ConsumerWidget {
  const _BuildCountingTile({required this.channel, required this.onBuild});

  final Channel channel;
  final VoidCallback onBuild;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFavorite = ref.watch(
      favoritesProvider.select((favs) => favs.contains(channel.id)),
    );
    onBuild();
    return ChannelCard(
      channel: channel,
      isPlaying: false,
      isFavorite: isFavorite,
      onTap: () {},
      onToggleFavorite: () =>
          ref.read(favoritesProvider.notifier).toggle(channel.id),
    );
  }
}
