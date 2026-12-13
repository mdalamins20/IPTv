import 'package:flutter/material.dart';

import '../../../core/strings.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/tally_dot.dart';
import '../../../data/channel.dart';
import '../player_state.dart';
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
    required this.aspectMode,
    required this.onBack,
    required this.onOpenRemote,
    required this.onCycleAspect,
    required this.onTogglePip,
    required this.onShowShortcuts,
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
  final VideoAspectMode aspectMode;
  final VoidCallback onBack;
  final VoidCallback onOpenRemote;
  final VoidCallback onCycleAspect;
  final VoidCallback onTogglePip;
  final VoidCallback onShowShortcuts;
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
                    _TopBar(
                      channel: channel,
                      aspectMode: aspectMode,
                      isDesktop: isDesktop,
                      onBack: onBack,
                      onOpenRemote: onOpenRemote,
                      onCycleAspect: onCycleAspect,
                      onTogglePip: onTogglePip,
                      onShowShortcuts: onShowShortcuts,
                    ),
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
  const _TopBar({
    required this.channel,
    required this.aspectMode,
    required this.isDesktop,
    required this.onBack,
    required this.onOpenRemote,
    required this.onCycleAspect,
    required this.onTogglePip,
    required this.onShowShortcuts,
  });

  final Channel channel;
  final VideoAspectMode aspectMode;
  final bool isDesktop;
  final VoidCallback onBack;
  final VoidCallback onOpenRemote;
  final VoidCallback onCycleAspect;
  final VoidCallback onTogglePip;
  final VoidCallback onShowShortcuts;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final compact = MediaQuery.sizeOf(context).width < 420;
    final btnSize = compact ? 38.0 : 48.0;
    final gap = compact ? Spacing.xs : Spacing.sm;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? Spacing.sm : Spacing.lg,
        vertical: Spacing.md,
      ),
      child: Row(
        children: [
          CircleControlButton(
            icon: Icons.arrow_back,
            tooltip: AppStrings.back,
            onPressed: onBack,
            size: btnSize,
          ),
          SizedBox(width: compact ? Spacing.sm : Spacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 24,
                        minHeight: 22,
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: InkColors.playerButtonSurface,
                          borderRadius: BorderRadius.circular(Radii.chip),
                          border: Border.all(
                            color: InkColors.playerOnOverlay.withValues(
                              alpha: 0.24,
                            ),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Spacing.xs + 3,
                            vertical: 1,
                          ),
                          child: Center(
                            widthFactor: 1,
                            child: Text(
                              AppStrings.channelNumberLabel(channel.number),
                              style: t.labelMedium?.copyWith(
                                color: InkColors.playerOnOverlay,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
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
          SizedBox(width: gap),
          CircleControlButton(
            icon: Icons.dialpad,
            tooltip: AppStrings.remoteControl,
            onPressed: onOpenRemote,
            size: btnSize,
          ),
          SizedBox(width: gap),
          CircleControlButton(
            icon: Icons.aspect_ratio,
            tooltip: '${AppStrings.aspectRatio}: ${aspectMode.label}',
            onPressed: onCycleAspect,
            size: btnSize,
          ),
          SizedBox(width: gap),
          CircleControlButton(
            icon: Icons.picture_in_picture_alt_outlined,
            tooltip: AppStrings.pipMode,
            onPressed: onTogglePip,
            size: btnSize,
          ),
          if (isDesktop) ...[
            SizedBox(width: gap),
            CircleControlButton(
              icon: Icons.keyboard_outlined,
              tooltip: AppStrings.keyboardShortcuts,
              onPressed: onShowShortcuts,
              size: btnSize,
            ),
          ],
        ],
      ),
    );
  }
}
