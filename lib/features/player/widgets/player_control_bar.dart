import 'package:flutter/material.dart';

import '../../../core/strings.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/focus_ring.dart';

class PlayerBottomBar extends StatelessWidget {
  const PlayerBottomBar({
    super.key,
    required this.isPlaying,
    required this.volume,
    required this.isMuted,
    required this.isFullscreen,
    required this.isDesktop,
    required this.subtitlesEnabled,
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

  final bool isPlaying;
  final double volume;
  final bool isMuted;
  final bool isFullscreen;
  final bool isDesktop;
  final bool subtitlesEnabled;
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
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final width = MediaQuery.sizeOf(context).width;
    final narrow = width < 520;
    final compact = width < 400;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? Spacing.sm : Spacing.lg,
        vertical: Spacing.md,
      ),
      child: Row(
        children: [
          if (isDesktop) ...[
            CircleControlButton(
              icon: isMuted || volume == 0
                  ? Icons.volume_off_outlined
                  : Icons.volume_up_outlined,
              tooltip: isMuted ? AppStrings.unmute : AppStrings.mute,
              onPressed: onToggleMute,
            ),
            SizedBox(
              width: 108,
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: s.primary,
                  inactiveTrackColor: InkColors.playerOnOverlay.withValues(
                    alpha: 0.25,
                  ),
                  thumbColor: InkColors.playerOnOverlay,
                  trackHeight: 3,
                ),
                child: Slider(
                  value: isMuted ? 0 : volume.clamp(0, 100),
                  max: 100,
                  label: AppStrings.volume,
                  onChanged: onVolumeChanged,
                ),
              ),
            ),
          ],
          const Spacer(),
          CircleControlButton(
            icon: Icons.skip_previous,
            tooltip: AppStrings.previousChannel,
            onPressed: onPrevious,
            size: compact ? 40 : 48,
          ),
          SizedBox(width: compact ? Spacing.xs : Spacing.md),
          CircleControlButton(
            icon: isPlaying ? Icons.pause : Icons.play_arrow,
            tooltip: isPlaying ? AppStrings.pause : AppStrings.play,
            onPressed: onPlayPause,
            size: compact ? 48 : 56,
            iconSize: compact ? 26 : 30,
            primary: true,
          ),
          SizedBox(width: compact ? Spacing.xs : Spacing.md),
          CircleControlButton(
            icon: Icons.skip_next,
            tooltip: AppStrings.nextChannel,
            onPressed: onNext,
            size: compact ? 40 : 48,
          ),
          const Spacer(),
          CircleControlButton(
            icon: subtitlesEnabled ? Icons.subtitles : Icons.subtitles_outlined,
            tooltip: AppStrings.subtitles,
            onPressed: onOpenSubtitles,
            size: compact ? 40 : 48,
          ),
          SizedBox(width: compact ? Spacing.xs : Spacing.sm),
          CircleControlButton(
            icon: Icons.tune,
            tooltip: AppStrings.playerSettings,
            onPressed: onOpenQualitySettings,
            size: compact ? 40 : 48,
          ),
          SizedBox(width: compact ? Spacing.xs : Spacing.sm),
          if (isDesktop) ...[
            CircleControlButton(
              icon: isFullscreen ? Icons.fullscreen_exit : Icons.fullscreen,
              tooltip: isFullscreen
                  ? AppStrings.exitFullscreen
                  : AppStrings.enterFullscreen,
              onPressed: onToggleFullscreen,
            ),
            const SizedBox(width: Spacing.sm),
          ],
          if (narrow)
            CircleControlButton(
              icon: Icons.list,
              tooltip: AppStrings.channelsPanel,
              onPressed: onOpenChannels,
              size: compact ? 40 : 48,
            )
          else
            OutlinedButton.icon(
              onPressed: onOpenChannels,
              style: OutlinedButton.styleFrom(
                foregroundColor: InkColors.playerOnOverlay,
                backgroundColor: InkColors.playerButtonSurface,
                side: BorderSide(
                  color: InkColors.playerOnOverlay.withValues(alpha: 0.28),
                ),
                shape: const StadiumBorder(),
              ),
              icon: const Icon(Icons.list, size: 18),
              label: Text(
                AppStrings.channelsPanel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.labelLarge?.copyWith(color: InkColors.playerOnOverlay),
              ),
            ),
        ],
      ),
    );
  }
}

class CircleControlButton extends StatefulWidget {
  const CircleControlButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.size = 48,
    this.iconSize = 22,
    this.primary = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final double size;
  final double iconSize;
  final bool primary;

  @override
  State<CircleControlButton> createState() => _CircleControlButtonState();
}

class _CircleControlButtonState extends State<CircleControlButton> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;

    return Tooltip(
      message: widget.tooltip,
      child: FocusRing(
        focused: _focused,
        radius: widget.size / 2,
        child: Material(
          color: widget.primary ? s.primary : InkColors.playerButtonSurface,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onPressed,
            onFocusChange: (v) {
              if (_focused != v) setState(() => _focused = v);
            },
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: widget.size,
              height: widget.size,
              child: Icon(
                widget.icon,
                size: widget.iconSize,
                color: widget.primary ? s.onPrimary : InkColors.playerOnOverlay,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
