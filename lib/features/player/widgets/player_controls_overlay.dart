import 'package:flutter/material.dart';

import '../../../core/strings.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/tally_dot.dart';
import '../../../data/channel.dart';
import 'player_control_bar.dart';

class PlayerControlsOverlay extends StatelessWidget {
  const PlayerControlsOverlay({
    super.key,
    required this.visible,
    required this.channel,
    required this.isPlaying,
    required this.volume,
    required this.isMuted,
    required this.isFullscreen,
    required this.isDesktop,
    required this.subtitlesEnabled,
    required this.onBack,
    required this.onPrevious,
    required this.onPlayPause,
    required this.onNext,
    required this.onToggleMute,
    required this.onVolumeChanged,
    required this.onToggleFullscreen,
    required this.onOpenSubtitles,
    required this.onOpenQualitySettings,
    required this.onOpenChannels,
  });

  final bool visible;
  final Channel channel;
  final bool isPlaying;
  final double volume;
  final bool isMuted;
  final bool isFullscreen;
  final bool isDesktop;
  final bool subtitlesEnabled;
  final VoidCallback onBack;
  final VoidCallback onPrevious;
  final VoidCallback onPlayPause;
  final VoidCallback onNext;
  final VoidCallback onToggleMute;
  final ValueChanged<double> onVolumeChanged;
  final VoidCallback onToggleFullscreen;
  final VoidCallback onOpenSubtitles;
  final VoidCallback onOpenQualitySettings;
  final VoidCallback onOpenChannels;

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final duration = disableAnimations
        ? Duration.zero
        : (visible ? Motion.controlsIn : Motion.controlsOut);

    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedOpacity(
        opacity: visible ? 1.0 : 0.0,
        duration: duration,
        curve: Motion.curve,
        child: Stack(
          children: [
            const Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: 120,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      InkColors.playerScrim,
                      InkColors.playerTransparent,
                    ],
                  ),
                ),
              ),
            ),
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 120,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      InkColors.playerScrim,
                      InkColors.playerTransparent,
                    ],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: SafeArea(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _TopBar(channel: channel, onBack: onBack),
                    PlayerBottomBar(
                      isPlaying: isPlaying,
                      volume: volume,
                      isMuted: isMuted,
                      isFullscreen: isFullscreen,
                      isDesktop: isDesktop,
                      subtitlesEnabled: subtitlesEnabled,
                      onPrevious: onPrevious,
                      onPlayPause: onPlayPause,
                      onNext: onNext,
                      onToggleMute: onToggleMute,
                      onVolumeChanged: onVolumeChanged,
                      onToggleFullscreen: onToggleFullscreen,
                      onOpenSubtitles: onOpenSubtitles,
                      onOpenQualitySettings: onOpenQualitySettings,
                      onOpenChannels: onOpenChannels,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.channel, required this.onBack});

  final Channel channel;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Spacing.lg,
        vertical: Spacing.md,
      ),
      child: Row(
        children: [
          CircleControlButton(
            icon: Icons.arrow_back,
            tooltip: AppStrings.back,
            onPressed: onBack,
          ),
          const SizedBox(width: Spacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(
                      AppStrings.channelNumberLabel(channel.number),
                      style: t.labelMedium?.copyWith(
                        color: InkColors.playerOnOverlayMuted,
                      ),
                    ),
                    const SizedBox(width: Spacing.sm),
                    Flexible(
                      child: Text(
                        channel.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.titleMedium?.copyWith(
                          color: InkColors.playerOnOverlay,
                        ),
                      ),
                    ),
                    const SizedBox(width: Spacing.sm),
                    const TallyDot(onOverlay: true),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  channel.group,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.bodySmall?.copyWith(
                    color: InkColors.playerOnOverlayMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
