import 'package:media_kit/media_kit.dart';

import '../../data/channel.dart';

class PlayerState {
  const PlayerState({
    this.channel,
    this.isPlaying = false,
    this.isBuffering = false,
    this.showBufferingBar = false,
    this.volume = 100.0,
    this.isMuted = false,
    this.brightness = 1.0,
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
