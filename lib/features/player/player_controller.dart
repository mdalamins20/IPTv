import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit/media_kit.dart' hide PlayerState;
import 'package:media_kit_video/media_kit_video.dart';

import '../../data/channel.dart';
import '../../data/platform_bridge.dart';
import '../../data/prefs_repository.dart';
import '../channels/channels_providers.dart';
import 'player_engine.dart';
import 'player_state.dart';

export 'player_engine.dart';
export 'player_state.dart';

const int kMaxAutoRetries = 3;
const Duration kBufferingIndicatorDelay = Duration(milliseconds: 400);

class PlayerControllerNotifier extends Notifier<PlayerState> {
  late PlayerEngine _engine;
  final List<StreamSubscription<Object>> _subscriptions = [];
  Timer? _bufferingTimer;
  Timer? _retryTimer;
  double _lastNonZeroVolume = 100.0;
  bool _recordedRecent = false;
  int _tuneGeneration = 0;

  VideoController? get videoController => _engine.videoController;

  @override
  PlayerState build() {
    _engine = ref.watch(playerEngineProvider);
    _subscriptions
      ..clear()
      ..add(_engine.playingStream.listen(_onPlaying))
      ..add(_engine.bufferingStream.listen(_onBuffering))
      ..add(_engine.volumeStream.listen(_onVolume))
      ..add(_engine.errorStream.listen(_onError))
      ..add(_engine.tracksStream.listen(_onTracks))
      ..add(_engine.trackStream.listen(_onActiveTrack));

    ref.onDispose(() {
      _bufferingTimer?.cancel();
      _retryTimer?.cancel();
      for (final sub in _subscriptions) {
        sub.cancel();
      }
      _subscriptions.clear();
    });

    return const PlayerState();
  }

  Future<void> playChannel(Channel channel) async {
    _cancelTimers();
    _tuneGeneration++;
    _recordedRecent = false;

    state = state.copyWith(
      channel: channel,
      isBuffering: true,
      showBufferingBar: false,
      clearError: true,
      retryAttempt: 0,
      videoTracks: const [],
      subtitleTracks: const [],
      audioTracks: const [],
      activeVideoTrack: VideoTrack.auto(),
      activeSubtitleTrack: SubtitleTrack.no(),
      activeAudioTrack: AudioTrack.auto(),
    );
    ref.read(activeChannelIdProvider.notifier).setChannelId(channel.id);

    _startBufferingDelay();
    await _openCurrent(channel, _tuneGeneration);
  }

  Future<void> retry() async {
    final current = state.channel;
    if (current == null) return;
    await playChannel(current);
  }

  Future<void> togglePlayPause() => _engine.playOrPause();

  Future<void> setVolume(double value) async {
    final clamped = value.clamp(0.0, 100.0);
    if (clamped > 0) _lastNonZeroVolume = clamped;
    state = state.copyWith(volume: clamped, isMuted: clamped == 0);
    await _engine.setVolume(clamped);
  }

  Future<void> adjustVolume(double delta) {
    final base = state.isMuted ? 0.0 : state.volume;
    return setVolume(base + delta);
  }

  Future<void> toggleMute() {
    if (state.isMuted || state.volume == 0) {
      return setVolume(_lastNonZeroVolume > 0 ? _lastNonZeroVolume : 50.0);
    }
    _lastNonZeroVolume = state.volume;
    state = state.copyWith(isMuted: true, volume: 0);
    return _engine.setVolume(0);
  }

  Future<void> setBrightness(double value) async {
    final clamped = value.clamp(0.1, 1.0);
    state = state.copyWith(brightness: clamped);
    await setNativeScreenBrightness(clamped);
  }

  VideoAspectMode cycleAspectMode() {
    final next = state.aspectMode.next;
    state = state.copyWith(aspectMode: next);
    return next;
  }

  Future<void> selectVideoTrack(VideoTrack track) async {
    state = state.copyWith(activeVideoTrack: track);
    await _engine.setVideoTrack(track);
  }

  Future<void> selectSubtitleTrack(SubtitleTrack track) async {
    state = state.copyWith(activeSubtitleTrack: track);
    await _engine.setSubtitleTrack(track);
  }

  Future<void> selectAudioTrack(AudioTrack track) async {
    state = state.copyWith(activeAudioTrack: track);
    await _engine.setAudioTrack(track);
  }

  Future<void> leavePlayer() async {
    _cancelTimers();
    _tuneGeneration++;
    await _engine.stop();
    await setNativeScreenBrightness(null);
    ref.read(activeChannelIdProvider.notifier).setChannelId(null);
    state = state.copyWith(
      clearChannel: true,
      isPlaying: false,
      isBuffering: false,
      showBufferingBar: false,
      clearError: true,
      retryAttempt: 0,
    );
  }

  Future<void> _openCurrent(Channel channel, int generation) async {
    try {
      await _engine.open(channel.url, httpHeaders: channel.headers);
    } catch (error) {
      if (generation == _tuneGeneration) _onError(error.toString());
    }
  }

  void _onPlaying(bool playing) {
    final current = state.channel;
    if (playing && current != null) {
      if (!_recordedRecent) {
        _recordedRecent = true;
        ref.read(recentsProvider.notifier).record(current.id);
      }
      _retryTimer?.cancel();
      if (state.errorMessage != null || state.retryAttempt != 0) {
        state = state.copyWith(
          isPlaying: true,
          clearError: true,
          retryAttempt: 0,
        );
        return;
      }
    }
    state = state.copyWith(isPlaying: playing);
  }

  void _onBuffering(bool buffering) {
    if (buffering) {
      state = state.copyWith(isBuffering: true);
      _startBufferingDelay();
    } else {
      _bufferingTimer?.cancel();
      state = state.copyWith(isBuffering: false, showBufferingBar: false);
    }
  }

  void _onTracks(Tracks tracks) {
    final videos =
        tracks.video.where((t) => t.id != 'auto' && t.id != 'no').toList()
          ..sort((a, b) => (b.h ?? 0).compareTo(a.h ?? 0));
    final subs = tracks.subtitle
        .where((t) => t.id != 'auto' && t.id != 'no')
        .toList();
    final audios = tracks.audio
        .where((t) => t.id != 'auto' && t.id != 'no')
        .toList();
    state = state.copyWith(
      videoTracks: List<VideoTrack>.unmodifiable(videos),
      subtitleTracks: List<SubtitleTrack>.unmodifiable(subs),
      audioTracks: List<AudioTrack>.unmodifiable(audios),
    );
  }

  void _onActiveTrack(Track track) {
    state = state.copyWith(
      activeVideoTrack: track.video,
      activeSubtitleTrack: track.subtitle,
      activeAudioTrack: track.audio,
    );
  }

  void _startBufferingDelay() {
    if (_bufferingTimer?.isActive ?? false) return;
    _bufferingTimer = Timer(kBufferingIndicatorDelay, () {
      if (state.isBuffering && state.errorMessage == null) {
        state = state.copyWith(showBufferingBar: true);
      }
    });
  }

  void _onVolume(double volume) {
    final clamped = volume.clamp(0.0, 100.0);
    if (clamped > 0) _lastNonZeroVolume = clamped;
    state = state.copyWith(volume: clamped, isMuted: clamped == 0);
  }

  void _onError(String message) {
    final trimmed = message.trim();
    if (trimmed.isEmpty) return;
    final current = state.channel;
    if (current == null) return;

    if (kDebugMode) debugPrint('Player error (${current.name}): $trimmed');

    final nextAttempt = state.retryAttempt + 1;
    if (nextAttempt <= kMaxAutoRetries) {
      final delaySeconds = 1 << (nextAttempt - 1);
      final generation = _tuneGeneration;
      state = state.copyWith(
        retryAttempt: nextAttempt,
        isBuffering: true,
        clearError: true,
      );
      _startBufferingDelay();
      _retryTimer?.cancel();
      _retryTimer = Timer(Duration(seconds: delaySeconds), () {
        if (generation == _tuneGeneration && state.channel?.id == current.id) {
          _openCurrent(current, generation);
        }
      });
      return;
    }

    _bufferingTimer?.cancel();
    state = state.copyWith(
      isPlaying: false,
      isBuffering: false,
      showBufferingBar: false,
      errorMessage: trimmed,
    );
  }

  void _cancelTimers() {
    _bufferingTimer?.cancel();
    _retryTimer?.cancel();
  }
}

final playerControllerProvider =
    NotifierProvider<PlayerControllerNotifier, PlayerState>(
      PlayerControllerNotifier.new,
    );
