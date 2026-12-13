import 'package:flutter/material.dart';

import '../../../core/strings.dart';
import '../../../core/theme/tokens.dart';
import '../../../data/channel.dart';
import '../../channels/widgets/channel_logo.dart';
import 'player_control_bar.dart';

class PlayerChannelAvatar extends StatelessWidget {
  const PlayerChannelAvatar({
    super.key,
    required this.channel,
    this.size = 34,
    this.onDarkOverlay = true,
  });

  final Channel channel;
  final double size;
  final bool onDarkOverlay;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(Spacing.xs),
      decoration: BoxDecoration(
        color: onDarkOverlay
            ? InkColors.playerButtonSurface
            : s.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(Spacing.sm),
        border: Border.all(
          color: onDarkOverlay
              ? InkColors.playerOnOverlay.withValues(alpha: 0.22)
              : s.outlineVariant,
        ),
      ),
      child: ChannelLogo(
        url: channel.logo,
        name: channel.name,
        memCacheWidth: (size * 2).round(),
      ),
    );
  }
}

class PlayerBufferingRing extends StatelessWidget {
  const PlayerBufferingRing({super.key, required this.channel});

  final Channel channel;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return IgnorePointer(
      child: Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: InkColors.playerScrim,
            shape: BoxShape.circle,
            border: Border.all(color: s.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(Spacing.sm),
            child: SizedBox(
              width: 56,
              height: 56,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: s.primary,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: ClipOval(
                      child: ChannelLogo(
                        url: channel.logo,
                        name: channel.name,
                        memCacheWidth: 96,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PlayerViewportActions {
  const PlayerViewportActions({
    required this.onHover,
    required this.onTapVideo,
    required this.onDoubleTapVideo,
    required this.onBack,
    required this.onOpenRemote,
    required this.onCycleAspect,
    required this.onEnterPip,
    required this.onExitPip,
    required this.onShowShortcuts,
    required this.onPrevious,
    required this.onPlayPause,
    required this.onNext,
    required this.onRetry,
    required this.onToggleMute,
    required this.onVolumeChanged,
    required this.onBrightnessChanged,
    required this.onToggleFullscreen,
    required this.onOpenSubtitles,
    required this.onOpenQualitySettings,
    required this.onOpenChannels,
  });

  final VoidCallback onHover;
  final VoidCallback onTapVideo;
  final VoidCallback? onDoubleTapVideo;
  final VoidCallback onBack;
  final VoidCallback onOpenRemote;
  final VoidCallback onCycleAspect;
  final VoidCallback onEnterPip;
  final VoidCallback onExitPip;
  final VoidCallback onShowShortcuts;
  final VoidCallback onPrevious;
  final VoidCallback onPlayPause;
  final VoidCallback onNext;
  final VoidCallback onRetry;
  final VoidCallback onToggleMute;
  final ValueChanged<double> onVolumeChanged;
  final ValueChanged<double> onBrightnessChanged;
  final VoidCallback onToggleFullscreen;
  final VoidCallback onOpenSubtitles;
  final VoidCallback onOpenQualitySettings;
  final VoidCallback onOpenChannels;
}

class PlayerHudPill extends StatelessWidget {
  const PlayerHudPill({super.key, this.icon, required this.label});

  final IconData? icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;

    return IgnorePointer(
      child: Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: InkColors.playerScrim,
            borderRadius: BorderRadius.circular(Radii.card),
            border: Border.all(color: s.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Spacing.lg,
              vertical: Spacing.md,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 20, color: InkColors.playerOnOverlay),
                  const SizedBox(width: Spacing.sm),
                ],
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontSize: 15,
                    color: InkColors.playerOnOverlay,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DesktopPipExitOverlay extends StatelessWidget {
  const DesktopPipExitOverlay({super.key, required this.onExitPip});

  final VoidCallback onExitPip;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: Spacing.sm,
      right: Spacing.sm,
      child: CircleControlButton(
        icon: Icons.open_in_full,
        tooltip: AppStrings.exitPip,
        onPressed: onExitPip,
        size: 36,
        iconSize: 18,
      ),
    );
  }
}
