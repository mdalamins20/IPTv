import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iptv/core/strings.dart';
import 'package:iptv/core/theme/app_theme.dart';
import 'package:iptv/core/theme/tokens.dart';
import 'package:iptv/data/channel.dart';
import 'package:iptv/data/playlist_repository.dart';
import 'package:iptv/data/prefs_repository.dart';
import 'package:iptv/features/player/player_controller.dart';
import 'package:iptv/features/player/player_screen.dart';
import 'package:media_kit/media_kit.dart' hide PlayerState;
import 'package:media_kit_video/media_kit_video.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakePlayerEngine implements PlayerEngine {
  final playingController = StreamController<bool>.broadcast();
  final bufferingController = StreamController<bool>.broadcast();
  final volumeController = StreamController<double>.broadcast();
  final errorController = StreamController<String>.broadcast();
  final tracksController = StreamController<Tracks>.broadcast();
  final trackController = StreamController<Track>.broadcast();

  final List<({String url, Map<String, String> headers})> opened = [];
  bool isPlaying = false;
  double volume = 100.0;
  int stopCalls = 0;
  VideoTrack? selectedVideoTrack;
  SubtitleTrack? selectedSubtitleTrack;
  AudioTrack? selectedAudioTrack;

  @override
  VideoController? get videoController => null;

  @override
  Stream<bool> get playingStream => playingController.stream;

  @override
  Stream<bool> get bufferingStream => bufferingController.stream;

  @override
  Stream<double> get volumeStream => volumeController.stream;

  @override
  Stream<String> get errorStream => errorController.stream;

  @override
  Stream<Tracks> get tracksStream => tracksController.stream;

  @override
  Stream<Track> get trackStream => trackController.stream;

  @override
  Future<void> open(
    String url, {
    Map<String, String> httpHeaders = const {},
  }) async {
    opened.add((url: url, headers: Map<String, String>.from(httpHeaders)));
  }

  @override
  Future<void> playOrPause() async {
    isPlaying = !isPlaying;
    playingController.add(isPlaying);
  }

  @override
  Future<void> pause() async {
    isPlaying = false;
    playingController.add(false);
  }

  @override
  Future<void> stop() async {
    stopCalls++;
    isPlaying = false;
    playingController.add(false);
  }

  @override
  Future<void> setVolume(double value) async {
    volume = value;
    volumeController.add(value);
  }

  @override
  Future<void> setVideoTrack(VideoTrack track) async {
    selectedVideoTrack = track;
  }

  @override
  Future<void> setSubtitleTrack(SubtitleTrack track) async {
    selectedSubtitleTrack = track;
  }

  @override
  Future<void> setAudioTrack(AudioTrack track) async {
    selectedAudioTrack = track;
  }

  @override
  Future<void> dispose() async {
    await playingController.close();
    await bufferingController.close();
    await volumeController.close();
    await errorController.close();
    await tracksController.close();
    await trackController.close();
  }
}

class _FixedPlaylistRepository extends PlaylistRepository {
  _FixedPlaylistRepository(this.channels);

  final List<Channel> channels;

  @override
  Future<PlaylistData> load() async => PlaylistData.fromChannels(channels);
}

const _testChannels = [
  Channel(
    id: 'ch-1',
    number: 1,
    name: 'News One',
    url: 'https://example.com/1.m3u8',
    group: 'News',
    headers: {'User-Agent': 'CustomUA', 'Referer': 'https://ref.test/'},
  ),
  Channel(
    id: 'ch-2',
    number: 2,
    name: 'Sports Two',
    url: 'https://example.com/2.m3u8',
    group: 'Sports',
  ),
];

void main() {
  group('PlayerControllerNotifier', () {
    test('reuses single engine, passes EXTVLCOPT headers, records recent only on playback start', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final engine = _FakePlayerEngine();

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          playerEngineProvider.overrideWithValue(engine),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(playerControllerProvider.notifier);
      await notifier.playChannel(_testChannels[0]);

      expect(engine.opened, hasLength(1));
      expect(engine.opened.first.url, 'https://example.com/1.m3u8');
      expect(engine.opened.first.headers, {
        'User-Agent': 'CustomUA',
        'Referer': 'https://ref.test/',
      });
      // Not recorded until playback actually starts.
      expect(container.read(recentsProvider), isEmpty);

      engine.playingController.add(true);
      await Future<void>.delayed(Duration.zero);
      expect(container.read(recentsProvider), ['ch-1']);

      // Switching channels reuses the same engine.
      await notifier.playChannel(_testChannels[1]);
      expect(engine.opened, hasLength(2));
      expect(engine.opened.last.url, 'https://example.com/2.m3u8');
    });

    test('shows buffering bar only after 400 ms stall', () async {
      final engine = _FakePlayerEngine();
      final container = ProviderContainer(
        overrides: [playerEngineProvider.overrideWithValue(engine)],
      );
      addTearDown(container.dispose);

      await container
          .read(playerControllerProvider.notifier)
          .playChannel(_testChannels[0]);
      expect(
        container.read(playerControllerProvider).showBufferingBar,
        isFalse,
      );

      // Brief stall (< 400 ms) clears without ever flickering.
      await Future<void>.delayed(const Duration(milliseconds: 150));
      engine.bufferingController.add(false);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(
        container.read(playerControllerProvider).showBufferingBar,
        isFalse,
      );

      // Sustained stall (> 400 ms) shows buffering bar.
      engine.bufferingController.add(true);
      await Future<void>.delayed(const Duration(milliseconds: 450));
      expect(container.read(playerControllerProvider).showBufferingBar, isTrue);
    });

    test('retries 3 times with backoff before surfacing error', () async {
      final engine = _FakePlayerEngine();
      final container = ProviderContainer(
        overrides: [playerEngineProvider.overrideWithValue(engine)],
      );
      addTearDown(container.dispose);

      await container
          .read(playerControllerProvider.notifier)
          .playChannel(_testChannels[0]);

      // 3 transient errors trigger auto-retries without showing error state.
      engine.errorController.add('timeout 1');
      await Future<void>.delayed(Duration.zero);
      expect(container.read(playerControllerProvider).retryAttempt, 1);
      expect(container.read(playerControllerProvider).errorMessage, isNull);

      engine.errorController.add('timeout 2');
      await Future<void>.delayed(Duration.zero);
      expect(container.read(playerControllerProvider).retryAttempt, 2);
      expect(container.read(playerControllerProvider).errorMessage, isNull);

      engine.errorController.add('timeout 3');
      await Future<void>.delayed(Duration.zero);
      expect(container.read(playerControllerProvider).retryAttempt, 3);
      expect(container.read(playerControllerProvider).errorMessage, isNull);

      // 4th error exhausts retries and surfaces error message.
      engine.errorController.add('stream unreachable');
      await Future<void>.delayed(Duration.zero);
      expect(
        container.read(playerControllerProvider).errorMessage,
        'stream unreachable',
      );
    });
  });

  group('PlayerScreen keyboard shortcuts', () {
    testWidgets('handles Space, M, arrows, and digit jump', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final engine = _FakePlayerEngine();

      tester.view.physicalSize = const Size(1200, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            playlistRepositoryProvider.overrideWithValue(
              _FixedPlaylistRepository(_testChannels),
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

      expect(find.text('News One'), findsOneWidget);

      // Space toggles play/pause.
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(engine.isPlaying, isTrue);

      // M toggles mute.
      await tester.sendKeyEvent(LogicalKeyboardKey.keyM);
      await tester.pump();
      expect(engine.volume, 0);

      // Digit jump '2' shows overlay then tunes to Sports Two after 1.5 s.
      await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
      await tester.pump();
      expect(find.text('002'), findsWidgets);

      await tester.pump(const Duration(milliseconds: 1600));
      expect(find.text('Sports Two'), findsOneWidget);
      expect(engine.opened.last.url, 'https://example.com/2.m3u8');

      // ArrowUp returns to News One.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();
      expect(find.text('News One'), findsOneWidget);

      // Channel panel opens on wide screen.
      await tester.tap(find.text(AppStrings.channelsPanel));
      await tester.pump();
      expect(find.text('Sports Two'), findsOneWidget);
    });

    testWidgets('selects video quality, subtitles, and adjusts brightness', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final engine = _FakePlayerEngine();

      tester.view.physicalSize = const Size(1200, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            playlistRepositoryProvider.overrideWithValue(
              _FixedPlaylistRepository(_testChannels),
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

      // Emit available video quality and subtitle tracks.
      engine.tracksController.add(
        const Tracks(
          video: [
            VideoTrack('v1', null, null, w: 1920, h: 1080, bitrate: 3500000),
            VideoTrack('v2', null, null, w: 1280, h: 720, bitrate: 1500000),
          ],
          subtitle: [
            SubtitleTrack('s1', 'English', 'en'),
            SubtitleTrack('s2', 'Bengali', 'bn'),
          ],
        ),
      );
      await tester.pump();

      // Open Subtitles sheet and select Bengali.
      await tester.tap(find.byTooltip(AppStrings.subtitles));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Bengali (bn)'), findsOneWidget);
      await tester.tap(find.text('Bengali (bn)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(engine.selectedSubtitleTrack?.id, 's2');

      // Open Quality & display sheet and select 720p.
      await tester.tap(find.byTooltip(AppStrings.playerSettings));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('1080p'), findsOneWidget);
      expect(find.text('720p'), findsOneWidget);
      expect(find.text(AppStrings.brightness), findsOneWidget);
      await tester.tap(find.text('720p'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(engine.selectedVideoTrack?.id, 'v2');
    });

    testWidgets(
      'supports aspect contain cycle, channel remote, shortcuts, fullscreen button, and swipe-down PiP',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final engine = _FakePlayerEngine();
        var pipCalls = 0;

        const platformChannel = MethodChannel('com.example.iptv/platform');
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(platformChannel, (call) async {
              if (call.method == 'enterPip') {
                pipCalls++;
                return true;
              }
              return null;
            });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(platformChannel, null);
        });

        tester.view.physicalSize = const Size(1200, 760);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              playlistRepositoryProvider.overrideWithValue(
                _FixedPlaylistRepository(_testChannels),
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

        final container = ProviderScope.containerOf(
          tester.element(find.byType(PlayerScreen)),
        );
        expect(
          container.read(playerControllerProvider).aspectMode,
          VideoAspectMode.contain,
        );
        expect(
          container.read(playerControllerProvider).aspectMode.boxFit,
          BoxFit.contain,
        );

        // Fullscreen button is visible even on Android (defaultTargetPlatform).
        expect(find.byTooltip(AppStrings.exitFullscreen), findsOneWidget);

        // Press A to cycle aspect ratio -> Fill (cover).
        await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
        await tester.pump();
        expect(
          container.read(playerControllerProvider).aspectMode,
          VideoAspectMode.cover,
        );
        expect(find.text(AppStrings.aspectCover), findsOneWidget);

        // Press R to open Channel Remote and tune channel 2.
        await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text(AppStrings.remoteControl), findsOneWidget);
        await tester.tap(find.text('2'));
        await tester.pump();
        expect(find.text('Sports Two'), findsOneWidget);
        await tester.tap(find.text(AppStrings.remoteTune));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(engine.opened.last.url, 'https://example.com/2.m3u8');

        // Press H to open Keyboard Shortcuts dialog.
        await tester.sendKeyEvent(LogicalKeyboardKey.keyH);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text(AppStrings.keyboardShortcuts), findsOneWidget);
        await tester.tap(find.text(AppStrings.close));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Swipe down in center of player activates PiP.
        await tester.dragFrom(const Offset(600, 220), const Offset(0, 140));
        await tester.pump();
        expect(pipCalls, 1);
      },
    );
  });
}
