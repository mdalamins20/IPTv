import 'package:flutter/material.dart';

import '../../../core/strings.dart';
import '../../../core/theme/tokens.dart';

class RemoteKeyButton extends StatelessWidget {
  const RemoteKeyButton({
    super.key,
    this.label,
    this.icon,
    this.tooltip,
    required this.onTap,
  });

  final String? label;
  final IconData? icon;
  final String? tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;

    final button = Material(
      color: s.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.card),
        side: BorderSide(color: s.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 48,
          child: Center(
            child: icon != null
                ? Icon(icon, size: 20, color: s.onSurface)
                : Text(
                    label ?? '',
                    style: t.titleMedium?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
          ),
        ),
      ),
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}

class RemoteActionRows extends StatelessWidget {
  const RemoteActionRows({
    super.key,
    required this.isPlaying,
    required this.isMuted,
    required this.onPreviousChannel,
    required this.onNextChannel,
    required this.onVolumeDown,
    required this.onVolumeUp,
    required this.onToggleMute,
    required this.onTogglePlayPause,
    required this.onTogglePip,
    required this.onToggleFullscreen,
  });

  final bool isPlaying;
  final bool isMuted;
  final VoidCallback onPreviousChannel;
  final VoidCallback onNextChannel;
  final VoidCallback onVolumeDown;
  final VoidCallback onVolumeUp;
  final VoidCallback onToggleMute;
  final VoidCallback onTogglePlayPause;
  final VoidCallback onTogglePip;
  final VoidCallback onToggleFullscreen;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: RemoteKeyButton(
                icon: Icons.keyboard_arrow_up,
                tooltip: AppStrings.remoteChUp,
                onTap: onPreviousChannel,
              ),
            ),
            const SizedBox(width: Spacing.sm),
            Expanded(
              child: RemoteKeyButton(
                icon: Icons.keyboard_arrow_down,
                tooltip: AppStrings.remoteChDown,
                onTap: onNextChannel,
              ),
            ),
            const SizedBox(width: Spacing.sm),
            Expanded(
              child: RemoteKeyButton(
                icon: Icons.volume_down_outlined,
                tooltip: AppStrings.remoteVolDown,
                onTap: onVolumeDown,
              ),
            ),
            const SizedBox(width: Spacing.sm),
            Expanded(
              child: RemoteKeyButton(
                icon: Icons.volume_up_outlined,
                tooltip: AppStrings.remoteVolUp,
                onTap: onVolumeUp,
              ),
            ),
          ],
        ),
        const SizedBox(height: Spacing.sm),
        Row(
          children: [
            Expanded(
              child: RemoteKeyButton(
                icon: isMuted ? Icons.volume_off_outlined : Icons.volume_up,
                tooltip: isMuted ? AppStrings.unmute : AppStrings.mute,
                onTap: onToggleMute,
              ),
            ),
            const SizedBox(width: Spacing.sm),
            Expanded(
              child: RemoteKeyButton(
                icon: isPlaying ? Icons.pause : Icons.play_arrow,
                tooltip: isPlaying ? AppStrings.pause : AppStrings.play,
                onTap: onTogglePlayPause,
              ),
            ),
            const SizedBox(width: Spacing.sm),
            Expanded(
              child: RemoteKeyButton(
                icon: Icons.picture_in_picture_alt_outlined,
                tooltip: AppStrings.pipMode,
                onTap: onTogglePip,
              ),
            ),
            const SizedBox(width: Spacing.sm),
            Expanded(
              child: RemoteKeyButton(
                icon: Icons.fullscreen,
                tooltip: AppStrings.enterFullscreen,
                onTap: onToggleFullscreen,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
