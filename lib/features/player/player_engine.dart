import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../../core/strings.dart';

/// Abstraction over media_kit so playback state, retries, tracks, and shortcuts
/// are testable without initializing native libmpv in headless widget tests.
abstract class PlayerEngine {
  VideoController? get videoController;
  Stream<bool> get playingStream;
  Stream<bool> get bufferingStream;
  Stream<double> get volumeStream;
  Stream<String> get errorStream;
  Stream<Tracks> get tracksStream;
  Stream<Track> get trackStream;

  Future<void> open(String url, {Map<String, String> httpHeaders = const {}});
  Future<void> playOrPause();
  Future<void> pause();
  Future<void> stop();
  Future<void> setVolume(double volume);
  Future<void> setVideoTrack(VideoTrack track);
  Future<void> setSubtitleTrack(SubtitleTrack track);
  Future<void> setAudioTrack(AudioTrack track);
  Future<void> dispose();
}

class MediaKitPlayerEngine implements PlayerEngine {
  MediaKitPlayerEngine()
    : _player = Player(
        configuration: const PlayerConfiguration(title: AppStrings.appName),
      ) {
    _videoController = VideoController(_player);
  }

  final Player _player;
  late final VideoController _videoController;

  @override
  VideoController get videoController => _videoController;

  @override
  Stream<bool> get playingStream => _player.stream.playing;

  @override
  Stream<bool> get bufferingStream => _player.stream.buffering;

  @override
  Stream<double> get volumeStream => _player.stream.volume;

  @override
  Stream<String> get errorStream => _player.stream.error;

  @override
  Stream<Tracks> get tracksStream => _player.stream.tracks;

  @override
  Stream<Track> get trackStream => _player.stream.track;

  @override
  Future<void> open(String url, {Map<String, String> httpHeaders = const {}}) {
    return _player.open(
      Media(url, httpHeaders: httpHeaders.isEmpty ? null : httpHeaders),
    );
  }

  @override
  Future<void> playOrPause() => _player.playOrPause();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> setVolume(double volume) => _player.setVolume(volume);

  @override
  Future<void> setVideoTrack(VideoTrack track) => _player.setVideoTrack(track);

  @override
  Future<void> setSubtitleTrack(SubtitleTrack track) =>
      _player.setSubtitleTrack(track);

  @override
  Future<void> setAudioTrack(AudioTrack track) => _player.setAudioTrack(track);

  @override
  Future<void> dispose() => _player.dispose();
}

final playerEngineProvider = Provider<PlayerEngine>((ref) {
  final engine = MediaKitPlayerEngine();
  ref.onDispose(engine.dispose);
  return engine;
});
