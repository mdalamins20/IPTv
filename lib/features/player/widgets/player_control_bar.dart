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
    final narrow = width < 600;
    final compact = width < 520;
    final ultraCompact = width < 390;
    final btnSize = ultraCompact ? 34.0 : (compact ? 38.0 : 48.0);
    final playSize = ultraCompact ? 42.0 : (compact ? 46.0 : 56.0);
    final iconSize = ultraCompact ? 18.0 : (compact ? 20.0 : 22.0);
    final playIconSize = ultraCompact ? 22.0 : (compact ? 24.0 : 30.0);
    final gap = compact ? Spacing.xs : Spacing.sm;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? Spacing.sm : Spacing.lg,
        vertical: compact ? Spacing.sm : Spacing.md,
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
            icon: Icons.skip_previous_rounded,
            tooltip: AppStrings.previousChannel,
            onPressed: onPrevious,
            size: btnSize,
            iconSize: iconSize,
          ),
          SizedBox(width: compact ? Spacing.xs : Spacing.md),
          CircleControlButton(
            icon: isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
            tooltip: isPlaying ? AppStrings.pause : AppStrings.play,
            onPressed: onPlayPause,
            size: playSize,
            iconSize: playIconSize,
            primary: true,
          ),
          SizedBox(width: compact ? Spacing.xs : Spacing.md),
          CircleControlButton(
            icon: Icons.skip_next_rounded,
            tooltip: AppStrings.nextChannel,
            onPressed: onNext,
            size: btnSize,
            iconSize: iconSize,
          ),
          const Spacer(),
          CircleControlButton(
            icon: subtitlesEnabled
                ? Icons.subtitles_rounded
                : Icons.subtitles_outlined,
            tooltip: AppStrings.subtitles,
            onPressed: onOpenSubtitles,
            size: btnSize,
            iconSize: iconSize,
          ),
          SizedBox(width: gap),
          CircleControlButton(
            icon: Icons.tune_rounded,
            tooltip: AppStrings.playerSettings,
            onPressed: onOpenQualitySettings,
            size: btnSize,
            iconSize: iconSize,
          ),
          SizedBox(width: gap),
          CircleControlButton(
            icon: isFullscreen
                ? Icons.fullscreen_exit_rounded
                : Icons.fullscreen_rounded,
            tooltip: isFullscreen
                ? AppStrings.exitFullscreen
                : AppStrings.enterFullscreen,
            onPressed: onToggleFullscreen,
            size: btnSize,
            iconSize: iconSize,
          ),
          SizedBox(width: gap),
          if (narrow)
            CircleControlButton(
              icon: Icons.live_tv_rounded,
              tooltip: AppStrings.channelsPanel,
              onPressed: onOpenChannels,
              size: btnSize,
              iconSize: iconSize,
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
