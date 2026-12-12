import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../../data/channel.dart';
import '../../data/prefs_repository.dart';
import '../channels/channels_providers.dart';
import 'player_engine.dart';

export 'player_engine.dart';

const int kMaxAutoRetries = 3;
const Duration kBufferingIndicatorDelay = Duration(milliseconds: 400);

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
