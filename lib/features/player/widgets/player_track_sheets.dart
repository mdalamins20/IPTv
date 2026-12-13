import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart' hide PlayerState;

import '../../../core/strings.dart';
import '../../../core/theme/tokens.dart';
import '../player_controller.dart';
import 'player_track_tile.dart';

Future<void> openPlayerSubtitlesSheet(
  BuildContext context,
  PlayerState state,
  PlayerControllerNotifier controller,
) => showSubtitleSheet(
  context: context,
  tracks: state.subtitleTracks,
  activeTrack: state.activeSubtitleTrack,
  onSelect: controller.selectSubtitleTrack,
);

Future<void> openPlayerQualitySheet(
  BuildContext context,
  PlayerState state,
  PlayerControllerNotifier controller,
) => showQualityAndDisplaySheet(
  context: context,
  brightness: state.brightness,
  videoTracks: state.videoTracks,
  activeVideoTrack: state.activeVideoTrack,
  audioTracks: state.audioTracks,
  activeAudioTrack: state.activeAudioTrack,
  onBrightnessChanged: controller.setBrightness,
  onSelectVideo: controller.selectVideoTrack,
  onSelectAudio: controller.selectAudioTrack,
);

Future<void> showSubtitleSheet({
  required BuildContext context,
  required List<SubtitleTrack> tracks,
  required SubtitleTrack activeTrack,
  required ValueChanged<SubtitleTrack> onSelect,
}) {
  return showModalBottomSheet<void>(
    context: context,
    builder: (sheetContext) {
      final s = Theme.of(sheetContext).colorScheme;
      final t = Theme.of(sheetContext).textTheme;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: Spacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TrackSheetHeader(
                title: AppStrings.subtitles,
                onClose: () => Navigator.of(sheetContext).pop(),
              ),
              const Divider(),
              TrackOptionTile(
                label: AppStrings.subtitlesOff,
                selected: activeTrack.id == 'no' || activeTrack.id == 'auto',
                onTap: () {
                  onSelect(SubtitleTrack.no());
                  Navigator.of(sheetContext).pop();
                },
              ),
              if (tracks.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(Spacing.lg),
                  child: Text(
                    AppStrings.noSubtitlesAvailable,
                    style: t.bodySmall?.copyWith(color: s.onSurfaceVariant),
                  ),
                )
              else
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: tracks.length,
                    itemBuilder: (context, index) {
                      final track = tracks[index];
                      return TrackOptionTile(
                        label: subtitleTrackLabel(track, index),
                        selected: activeTrack.id == track.id,
                        onTap: () {
                          onSelect(track);
                          Navigator.of(sheetContext).pop();
                        },
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}

Future<void> showQualityAndDisplaySheet({
  required BuildContext context,
  required double brightness,
  required List<VideoTrack> videoTracks,
  required VideoTrack activeVideoTrack,
  required List<AudioTrack> audioTracks,
  required AudioTrack activeAudioTrack,
  required ValueChanged<double> onBrightnessChanged,
  required ValueChanged<VideoTrack> onSelectVideo,
  required ValueChanged<AudioTrack> onSelectAudio,
}) {
  var currentBrightness = brightness;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          final s = Theme.of(context).colorScheme;
          final t = Theme.of(context).textTheme;

          return SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.78,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TrackSheetHeader(
                    title: AppStrings.playerSettings,
                    onClose: () => Navigator.of(context).pop(),
                  ),
                  const Divider(),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      padding: const EdgeInsets.only(bottom: Spacing.lg),
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            Spacing.lg,
                            Spacing.md,
                            Spacing.lg,
                            Spacing.xs,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.brightness_6_outlined,
                                size: 18,
                                color: s.onSurfaceVariant,
                              ),
                              const SizedBox(width: Spacing.sm),
                              Expanded(
                                child: Text(
                                  AppStrings.brightness,
                                  style: t.bodyMedium,
                                ),
                              ),
                              Text(
                                '${(currentBrightness * 100).round()}%',
                                style: t.labelMedium,
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Spacing.md,
                          ),
                          child: Slider(
                            value: currentBrightness.clamp(0.1, 1.0),
                            min: 0.1,
                            max: 1.0,
                            label: AppStrings.brightness,
                            onChanged: (value) {
                              setModalState(() => currentBrightness = value);
                              onBrightnessChanged(value);
                            },
                          ),
                        ),
                        const Divider(),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            Spacing.lg,
                            Spacing.md,
                            Spacing.lg,
                            Spacing.xs,
                          ),
                          child: Text(
                            AppStrings.videoQuality,
                            style: t.bodySmall,
                          ),
                        ),
                        TrackOptionTile(
                          label: AppStrings.qualityAuto,
                          selected: activeVideoTrack.id == 'auto',
                          onTap: () {
                            onSelectVideo(VideoTrack.auto());
                            Navigator.of(context).pop();
                          },
                        ),
                        for (final track in videoTracks)
                          TrackOptionTile(
                            label: videoTrackLabel(track),
                            trailing: videoBitrateLabel(track.bitrate),
                            selected: activeVideoTrack.id == track.id,
                            onTap: () {
                              onSelectVideo(track);
                              Navigator.of(context).pop();
                            },
                          ),
                        if (audioTracks.length > 1) ...[
                          const Divider(),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              Spacing.lg,
                              Spacing.md,
                              Spacing.lg,
                              Spacing.xs,
                            ),
                            child: Text(
                              AppStrings.audioTrack,
                              style: t.bodySmall,
                            ),
                          ),
                          for (var i = 0; i < audioTracks.length; i++)
                            TrackOptionTile(
                              label: audioTrackLabel(audioTracks[i], i),
                              selected:
                                  activeAudioTrack.id == audioTracks[i].id,
                              onTap: () {
                                onSelectAudio(audioTracks[i]);
                                Navigator.of(context).pop();
                              },
                            ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}
