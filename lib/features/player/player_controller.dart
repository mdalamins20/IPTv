import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../../data/channel.dart';
import '../../data/prefs_repository.dart';
import '../channels/channels_providers.dart';

const int kMaxAutoRetries = 3;
const Duration kBufferingIndicatorDelay = Duration(milliseconds: 400);

/// Abstraction over media_kit so playback state, retries, and shortcuts are
/// testable without initializing native libmpv in headless widget tests.
abstract class PlayerEngine {
  VideoController? get videoController;
  Stream<bool> get playingStream;
  Stream<bool> get bufferingStream;
  Stream<double> get volumeStream;
  Stream<String> get errorStream;

  Future<void> open(String url, {Map<String, String> httpHeaders = const {}});
  Future<void> playOrPause();
  Future<void> pause();
  Future<void> stop();
  Future<void> setVolume(double volume);
  Future<void> dispose();
}

class MediaKitPlayerEngine implements PlayerEngine {
  MediaKitPlayerEngine()
    : _player = Player(
        configuration: const PlayerConfiguration(title: 'iptv'),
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
  Future<void> dispose() => _player.dispose();
}

class PlayerState {
  const PlayerState({
    this.channel,
    this.isPlaying = false,
    this.isBuffering = false,
    this.showBufferingBar = false,
    this.volume = 100.0,
    this.isMuted = false,
    this.errorMessage,
    this.retryAttempt = 0,
  });

  final Channel? channel;
  final bool isPlaying;
  final bool isBuffering;
  final bool showBufferingBar;
  final double volume;
  final bool isMuted;
  final String? errorMessage;
  final int retryAttempt;

  PlayerState copyWith({
    Channel? channel,
    bool clearChannel = false,
    bool? isPlaying,
    bool? isBuffering,
    bool? showBufferingBar,
    double? volume,
    bool? isMuted,
    String? errorMessage,
    bool clearError = false,
    int? retryAttempt,
  }) {
    return PlayerState(
      channel: clearChannel ? null : (channel ?? this.channel),
      isPlaying: isPlaying ?? this.isPlaying,
      isBuffering: isBuffering ?? this.isBuffering,
      showBufferingBar: showBufferingBar ?? this.showBufferingBar,
      volume: volume ?? this.volume,
      isMuted: isMuted ?? this.isMuted,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      retryAttempt: retryAttempt ?? this.retryAttempt,
    );
  }
}

final playerEngineProvider = Provider<PlayerEngine>((ref) {
  final engine = MediaKitPlayerEngine();
  ref.onDispose(engine.dispose);
  return engine;
});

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
      ..add(_engine.errorStream.listen(_onError));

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
    if (clamped > 0) {
      _lastNonZeroVolume = clamped;
    }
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

  Future<void> leavePlayer() async {
    _cancelTimers();
    _tuneGeneration++;
    await _engine.stop();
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
      if (generation == _tuneGeneration) {
        _onError(error.toString());
      }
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
    if (clamped > 0) {
      _lastNonZeroVolume = clamped;
    }
    state = state.copyWith(volume: clamped, isMuted: clamped == 0);
  }

  void _onError(String message) {
    final trimmed = message.trim();
    if (trimmed.isEmpty) return;
    final current = state.channel;
    if (current == null) return;

    if (kDebugMode) {
      debugPrint('Player error (${current.name}): $trimmed');
    }

    final nextAttempt = state.retryAttempt + 1;
    if (nextAttempt <= kMaxAutoRetries) {
      // Backoff: 1 s, 2 s, 4 s before showing the error state.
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
