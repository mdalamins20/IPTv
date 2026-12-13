import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iptv/app.dart';
import 'package:iptv/core/strings.dart';
import 'package:iptv/core/theme/app_theme.dart';
import 'package:iptv/core/theme/tokens.dart';
import 'package:iptv/data/channel.dart';
import 'package:iptv/data/playlist_repository.dart';
import 'package:iptv/data/prefs_repository.dart';
import 'package:iptv/features/channels/channels_providers.dart';
import 'package:iptv/features/favorites/favorites_screen.dart';
import 'package:iptv/features/player/player_controller.dart';
import 'package:iptv/features/player/player_screen.dart';
import 'package:iptv/features/settings/settings_screen.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StubPlaylistRepository extends PlaylistRepository {
  _StubPlaylistRepository(this.channels);

  final List<Channel> channels;

  @override
  Future<PlaylistData> load() async => PlaylistData.fromChannels(channels);
}

class _SilentPlayerEngine implements PlayerEngine {
  final _playing = StreamController<bool>.broadcast();
  final _buffering = StreamController<bool>.broadcast();
  final _volume = StreamController<double>.broadcast();
  final _error = StreamController<String>.broadcast();
  final _tracks = StreamController<Tracks>.broadcast();
  final _track = StreamController<Track>.broadcast();
  double volume = 100;

  @override
  VideoController? get videoController => null;

  @override
  Stream<bool> get playingStream => _playing.stream;

  @override
  Stream<bool> get bufferingStream => _buffering.stream;

  @override
  Stream<double> get volumeStream => _volume.stream;

  @override
  Stream<String> get errorStream => _error.stream;

  @override
  Stream<Tracks> get tracksStream => _tracks.stream;

  @override
  Stream<Track> get trackStream => _track.stream;

  @override
  Future<void> open(
    String url, {
    Map<String, String> httpHeaders = const {},
  }) async {}

  @override
  Future<void> playOrPause() async {}

  @override
  Future<void> pause() async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> setVolume(double value) async {
    volume = value;
    _volume.add(value);
  }

  @override
  Future<void> setVideoTrack(VideoTrack track) async {}

  @override
  Future<void> setSubtitleTrack(SubtitleTrack track) async {}

  @override
  Future<void> setAudioTrack(AudioTrack track) async {}

  @override
  Future<void> dispose() async {
    await _playing.close();
    await _buffering.close();
    await _volume.close();
    await _error.close();
    await _tracks.close();
    await _track.close();
  }
}

void main() {
  group('Performance & Accessibility audit', () {
    test(
      'filtering 10,000 channels completes within one 16 ms frame budget',
      () async {
        final huge = List<Channel>.generate(
          10000,
          (i) => Channel(
            id: 'ch-$i',
            number: i + 1,
            name: i == 9876 ? 'Bangladesh News Special' : 'Channel $i Live',
            url: 'https://example.com/$i.m3u8',
            group: 'Group ${i % 25}',
          ),
        );
        final container = ProviderContainer(
          overrides: [
            playlistRepositoryProvider.overrideWithValue(
              _StubPlaylistRepository(huge),
            ),
          ],
        );
        addTearDown(container.dispose);

        await container.read(playlistProvider.future);
        // Warm up JIT before measuring frame-budget filtering.
        for (var i = 0; i < 5; i++) {
          container.read(searchQueryProvider.notifier).setQuery('channel $i');
          container.read(filteredChannelsProvider);
        }

        final sw = Stopwatch()..start();
        container.read(searchQueryProvider.notifier).setQuery('bangladesh');
        final matches = container.read(filteredChannelsProvider);
        sw.stop();

        expect(matches, hasLength(1));
        expect(matches.first.id, 'ch-9876');
        expect(sw.elapsedMilliseconds, lessThan(16));
      },
    );

    testWidgets(
      'Ctrl+K focuses search and favorite toggle shows exact confirmation copy',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();

        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              playlistRepositoryProvider.overrideWithValue(
                _StubPlaylistRepository(const [
                  Channel(
                    id: 'ch-1',
                    number: 1,
                    name: 'DW News',
                    url: 'https://example.com/1.m3u8',
                    group: 'News',
                  ),
                ]),
              ),
            ],
            child: const IptvApp(),
          ),
        );
        await tester.pumpAndSettle();

        // Ctrl+K focuses the search field.
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pump();
        final editable = tester.widget<TextField>(find.byType(TextField));
        expect(editable.focusNode?.hasFocus, isTrue);

        // Favorite toggle shows exact copy from SKILL.md.
        await tester.tap(find.byTooltip(AppStrings.addToFavorites));
        await tester.pump();
        expect(find.text(AppStrings.addedToFavorites), findsOneWidget);

        await tester.tap(find.byTooltip(AppStrings.removeFromFavorites));
        await tester.pump();
        expect(find.text(AppStrings.removedFromFavorites), findsOneWidget);
      },
    );

    testWidgets(
      'Favorites, Settings, and Player survive 1.5x text scale at 360 px',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'iptv_favorites': ['ch-1'],
        });
        final prefs = await SharedPreferences.getInstance();
        final engine = _SilentPlayerEngine();
        const channels = [
          Channel(
            id: 'ch-1',
            number: 12,
            name: 'বাংলাদেশ টেলিভিশন HD',
            url: 'https://example.com/1.m3u8',
            group: 'বাংলা',
          ),
        ];

        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        Widget wrap(Widget child) => ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            playlistRepositoryProvider.overrideWithValue(
              _StubPlaylistRepository(channels),
            ),
            playerEngineProvider.overrideWithValue(engine),
          ],
          child: MaterialApp(
            theme: buildTheme(darkScheme),
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(360, 740),
                textScaler: TextScaler.linear(1.5),
              ),
              child: Scaffold(body: child),
            ),
          ),
        );

        await tester.pumpWidget(wrap(const FavoritesScreen()));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(wrap(const SettingsScreen()));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(wrap(const PlayerScreen(channelId: 'ch-1')));
        await tester.pump();
        await tester.pump();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Mobile vertical swipe on right half adjusts player volume',
      variant: TargetPlatformVariant.only(TargetPlatform.android),
      (tester) async {
        final engine = _SilentPlayerEngine();
        tester.view.physicalSize = const Size(800, 400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              playlistRepositoryProvider.overrideWithValue(
                _StubPlaylistRepository(const [
                  Channel(
                    id: 'ch-1',
                    number: 1,
                    name: 'News One',
                    url: 'https://example.com/1.m3u8',
                    group: 'News',
                  ),
                ]),
              ),
              playerEngineProvider.overrideWithValue(engine),
            ],
            child: MaterialApp(
              theme: buildTheme(darkScheme),
              home: const PlayerScreen(channelId: 'ch-1'),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();

        // Swipe down on right half lowers volume.
        await tester.dragFrom(const Offset(650, 150), const Offset(0, 100));
        await tester.pump();
        expect(engine.volume, lessThan(100));
      },
    );
  });
}
