import 'package:flutter/material.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../../../core/strings.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/state_views.dart';
import '../../../data/channel.dart';
import '../player_controller.dart';
import 'digit_jump_overlay.dart';
import 'player_controls_overlay.dart';

class PlayerViewport extends StatefulWidget {
  const PlayerViewport({
    super.key,
    required this.channel,
    required this.playerState,
    required this.videoController,
    required this.controlsVisible,
    required this.isFullscreen,
    required this.isDesktop,
    required this.digitBuffer,
    required this.onHover,
    required this.onTapVideo,
    required this.onDoubleTapVideo,
    required this.onBack,
    required this.onPrevious,
    required this.onPlayPause,
    required this.onNext,
    required this.onRetry,
    required this.onToggleMute,
    required this.onVolumeChanged,
    required this.onToggleFullscreen,
    required this.onOpenChannels,
  });

  final Channel channel;
  final PlayerState playerState;
  final VideoController? videoController;
  final bool controlsVisible;
  final bool isFullscreen;
  final bool isDesktop;
  final String digitBuffer;
  final VoidCallback onHover;
  final VoidCallback onTapVideo;
  final VoidCallback? onDoubleTapVideo;
  final VoidCallback onBack;
  final VoidCallback onPrevious;
  final VoidCallback onPlayPause;
  final VoidCallback onNext;
  final VoidCallback onRetry;
  final VoidCallback onToggleMute;
  final ValueChanged<double> onVolumeChanged;
  final VoidCallback onToggleFullscreen;
  final VoidCallback onOpenChannels;

  @override
  State<PlayerViewport> createState() => _PlayerViewportState();
}

class _PlayerViewportState extends State<PlayerViewport> {
  bool _draggingVolume = false;
  double _dragVolume = 100;

  void _onVerticalDragStart(DragStartDetails details, double width) {
    if (widget.isDesktop || details.localPosition.dx < width / 2) return;
    setState(() {
      _draggingVolume = true;
      _dragVolume = widget.playerState.isMuted ? 0 : widget.playerState.volume;
    });
  }

  void _onVerticalDragUpdate(DragUpdateDetails details) {
    if (!_draggingVolume) return;
    final next = (_dragVolume - details.delta.dy * 0.45).clamp(0.0, 100.0);
    setState(() => _dragVolume = next);
    widget.onVolumeChanged(next);
  }

  void _onVerticalDragEnd(DragEndDetails _) {
    if (_draggingVolume) setState(() => _draggingVolume = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final vc = widget.videoController;

    return LayoutBuilder(
      builder: (context, constraints) => MouseRegion(
        cursor: widget.isDesktop && !widget.controlsVisible
            ? SystemMouseCursors.none
            : MouseCursor.defer,
        onHover: (_) => widget.onHover(),
        child: Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onTapVideo,
              onDoubleTap: widget.onDoubleTapVideo,
              onVerticalDragStart: widget.isDesktop
                  ? null
                  : (d) => _onVerticalDragStart(d, constraints.maxWidth),
              onVerticalDragUpdate: widget.isDesktop
                  ? null
                  : _onVerticalDragUpdate,
              onVerticalDragEnd: widget.isDesktop ? null : _onVerticalDragEnd,
              child: vc != null
                  ? Video(
                      controller: vc,
                      controls: NoVideoControls,
                      fill: InkColors.playerCanvas,
                      wakelock: false,
                    )
                  : const ColoredBox(color: InkColors.playerCanvas),
            ),
            if (widget.playerState.showBufferingBar)
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: LinearProgressIndicator(
                  minHeight: 2,
                  color: s.primary,
                  backgroundColor: InkColors.playerTransparent,
                ),
              ),
            if (widget.playerState.errorMessage != null)
              ColoredBox(
                color: InkColors.playerScrim,
                child: ErrorStateView(
                  onDarkOverlay: true,
                  title: AppStrings.streamErrorTitle,
                  detail: widget.playerState.errorMessage,
                  primaryLabel: AppStrings.retry,
                  onPrimary: widget.onRetry,
                  secondaryLabel: AppStrings.nextChannel,
                  onSecondary: widget.onNext,
                ),
              ),
            PlayerControlsOverlay(
              visible:
                  widget.controlsVisible ||
                  widget.playerState.errorMessage != null,
              channel: widget.channel,
              isPlaying: widget.playerState.isPlaying,
              volume: widget.playerState.volume,
              isMuted: widget.playerState.isMuted,
              isFullscreen: widget.isFullscreen,
              isDesktop: widget.isDesktop,
              onBack: widget.onBack,
              onPrevious: widget.onPrevious,
              onPlayPause: widget.onPlayPause,
              onNext: widget.onNext,
              onToggleMute: widget.onToggleMute,
              onVolumeChanged: widget.onVolumeChanged,
              onToggleFullscreen: widget.onToggleFullscreen,
              onOpenChannels: widget.onOpenChannels,
            ),
            if (_draggingVolume) _VolumeSwipeIndicator(volume: _dragVolume),
            if (widget.digitBuffer.isNotEmpty)
              DigitJumpOverlay(digits: widget.digitBuffer),
          ],
        ),
      ),
    );
  }
}

class _VolumeSwipeIndicator extends StatelessWidget {
  const _VolumeSwipeIndicator({required this.volume});

  final double volume;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final percent = volume.round();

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
                Icon(
                  percent == 0
                      ? Icons.volume_off_outlined
                      : Icons.volume_up_outlined,
                  size: 20,
                  color: InkColors.playerOnOverlay,
                ),
                const SizedBox(width: Spacing.sm),
                Text(
                  '$percent%',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontSize: 16,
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
