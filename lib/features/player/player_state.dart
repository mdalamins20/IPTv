import 'package:flutter/widgets.dart';
import 'package:media_kit/media_kit.dart';

import '../../core/strings.dart';
import '../../data/channel.dart';

enum VideoAspectMode {
  contain,
  cover,
  ratio16x9,
  ratio4x3,
  stretch;

  VideoAspectMode get next =>
      VideoAspectMode.values[(index + 1) % VideoAspectMode.values.length];

  BoxFit get boxFit => switch (this) {
    VideoAspectMode.contain => BoxFit.contain,
    VideoAspectMode.cover => BoxFit.cover,
    VideoAspectMode.ratio16x9 => BoxFit.contain,
    VideoAspectMode.ratio4x3 => BoxFit.contain,
    VideoAspectMode.stretch => BoxFit.fill,
  };

  double? get aspectRatio => switch (this) {
    VideoAspectMode.ratio16x9 => 16 / 9,
    VideoAspectMode.ratio4x3 => 4 / 3,
    _ => null,
  };

  String get label => switch (this) {
    VideoAspectMode.contain => AppStrings.aspectContain,
    VideoAspectMode.cover => AppStrings.aspectCover,
    VideoAspectMode.ratio16x9 => AppStrings.aspect16x9,
    VideoAspectMode.ratio4x3 => AppStrings.aspect4x3,
    VideoAspectMode.stretch => AppStrings.aspectStretch,
  };
}

class PlayerState {
  const PlayerState({
    this.channel,
    this.isPlaying = false,
    this.isBuffering = false,
    this.showBufferingBar = false,
    this.volume = 100.0,
    this.isMuted = false,
    this.brightness = 1.0,
    this.aspectMode = VideoAspectMode.contain,
    this.errorMessage,
    this.retryAttempt = 0,
    this.videoTracks = const [],
    this.subtitleTracks = const [],
    this.audioTracks = const [],
    this.activeVideoTrack = const VideoTrack('auto', null, null),
    this.activeSubtitleTrack = const SubtitleTrack('no', null, null),
    this.activeAudioTrack = const AudioTrack('auto', null, null),
  });

  final Channel? channel;
  final bool isPlaying;
  final bool isBuffering;
  final bool showBufferingBar;
  final double volume;
  final bool isMuted;
  final double brightness;
  final VideoAspectMode aspectMode;
  final String? errorMessage;
  final int retryAttempt;
  final List<VideoTrack> videoTracks;
  final List<SubtitleTrack> subtitleTracks;
  final List<AudioTrack> audioTracks;
  final VideoTrack activeVideoTrack;
  final SubtitleTrack activeSubtitleTrack;
  final AudioTrack activeAudioTrack;

  bool get hasSubtitlesEnabled =>
      activeSubtitleTrack.id != 'no' && activeSubtitleTrack.id != 'auto';

  PlayerState copyWith({
    Channel? channel,
    bool clearChannel = false,
    bool? isPlaying,
    bool? isBuffering,
    bool? showBufferingBar,
    double? volume,
    bool? isMuted,
    double? brightness,
    VideoAspectMode? aspectMode,
    String? errorMessage,
    bool clearError = false,
    int? retryAttempt,
    List<VideoTrack>? videoTracks,
    List<SubtitleTrack>? subtitleTracks,
    List<AudioTrack>? audioTracks,
    VideoTrack? activeVideoTrack,
    SubtitleTrack? activeSubtitleTrack,
    AudioTrack? activeAudioTrack,
  }) {
    return PlayerState(
      channel: clearChannel ? null : (channel ?? this.channel),
      isPlaying: isPlaying ?? this.isPlaying,
      isBuffering: isBuffering ?? this.isBuffering,
      showBufferingBar: showBufferingBar ?? this.showBufferingBar,
      volume: volume ?? this.volume,
      isMuted: isMuted ?? this.isMuted,
      brightness: brightness ?? this.brightness,
      aspectMode: aspectMode ?? this.aspectMode,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      retryAttempt: retryAttempt ?? this.retryAttempt,
      videoTracks: videoTracks ?? this.videoTracks,
      subtitleTracks: subtitleTracks ?? this.subtitleTracks,
      audioTracks: audioTracks ?? this.audioTracks,
      activeVideoTrack: activeVideoTrack ?? this.activeVideoTrack,
      activeSubtitleTrack: activeSubtitleTrack ?? this.activeSubtitleTrack,
      activeAudioTrack: activeAudioTrack ?? this.activeAudioTrack,
    );
  }
}
