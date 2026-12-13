import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../../../core/strings.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/state_views.dart';
import '../../../data/channel.dart';
import '../player_controller.dart';
import 'digit_jump_overlay.dart';
import 'player_controls_overlay.dart';
import 'player_hud.dart';

enum _SwipeGesture { none, volume, brightness, pip }

class PlayerViewport extends StatefulWidget {
  const PlayerViewport({
    super.key,
    required this.channel,
    required this.playerState,
    required this.videoController,
    required this.controlsVisible,
    required this.isFullscreen,
    required this.isDesktop,
    required this.isInPip,
    required this.digitBuffer,
    required this.statusBadge,
    required this.actions,
  });

  final Channel channel;
  final PlayerState playerState;
  final VideoController? videoController;
  final bool controlsVisible;
  final bool isFullscreen;
  final bool isDesktop;
  final bool isInPip;
  final String digitBuffer;
  final String? statusBadge;
  final PlayerViewportActions actions;

  @override
  State<PlayerViewport> createState() => _PlayerViewportState();
}

class _PlayerViewportState extends State<PlayerViewport> {
  _SwipeGesture _activeGesture = _SwipeGesture.none;
  double _dragVolume = 100;
  double _dragBrightness = 1.0;
  double _pipDragDelta = 0;

  void _onVerticalDragStart(DragStartDetails details, double width) {
    if (widget.isInPip) return;
    final dx = details.localPosition.dx;
    if (!widget.isDesktop && dx < width * 0.30) {
      setState(() {
        _activeGesture = _SwipeGesture.brightness;
        _dragBrightness = widget.playerState.brightness;
      });
    } else if (!widget.isDesktop && dx > width * 0.70) {
      setState(() {
        _activeGesture = _SwipeGesture.volume;
        _dragVolume = widget.playerState.isMuted
            ? 0
            : widget.playerState.volume;
      });
    } else {
      setState(() {
        _activeGesture = _SwipeGesture.pip;
        _pipDragDelta = 0;
      });
    }
  }

  void _onVerticalDragUpdate(DragUpdateDetails details) {
    if (_activeGesture == _SwipeGesture.volume) {
      final next = (_dragVolume - details.delta.dy * 0.45).clamp(0.0, 100.0);
      setState(() => _dragVolume = next);
      widget.actions.onVolumeChanged(next);
    } else if (_activeGesture == _SwipeGesture.brightness) {
      final next = (_dragBrightness - details.delta.dy * 0.0045).clamp(
        0.1,
        1.0,
      );
      setState(() => _dragBrightness = next);
      widget.actions.onBrightnessChanged(next);
    } else if (_activeGesture == _SwipeGesture.pip) {
      setState(() {
        _pipDragDelta = (_pipDragDelta + details.delta.dy).clamp(0.0, 220.0);
      });
    }
  }

  void _onVerticalDragEnd(DragEndDetails details) {
    final triggerPip =
        _activeGesture == _SwipeGesture.pip &&
        (_pipDragDelta >= 56 || (details.primaryVelocity ?? 0) > 450);
    if (_activeGesture != _SwipeGesture.none) {
      setState(() {
        _activeGesture = _SwipeGesture.none;
        _pipDragDelta = 0;
      });
    }
    if (triggerPip) widget.actions.onEnterPip();
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final vc = widget.videoController;
    final brightness = widget.playerState.brightness;
    final aspectMode = widget.playerState.aspectMode;
    final a = widget.actions;
    final useDimOverlay =
        defaultTargetPlatform != TargetPlatform.android && brightness < 1.0;

    return LayoutBuilder(
      builder: (context, constraints) => MouseRegion(
        cursor: widget.isDesktop && !widget.controlsVisible && !widget.isInPip
            ? SystemMouseCursors.none
            : MouseCursor.defer,
        onHover: (_) => a.onHover(),
        child: Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.isInPip ? a.onExitPip : a.onTapVideo,
              onDoubleTap: widget.isInPip ? a.onExitPip : a.onDoubleTapVideo,
              onVerticalDragStart: (d) =>
                  _onVerticalDragStart(d, constraints.maxWidth),
              onVerticalDragUpdate: _onVerticalDragUpdate,
              onVerticalDragEnd: _onVerticalDragEnd,
              child: vc != null
                  ? Video(
                      controller: vc,
                      fit: aspectMode.boxFit,
                      aspectRatio: aspectMode.aspectRatio,
                      controls: NoVideoControls,
                      fill: InkColors.playerCanvas,
                      wakelock: false,
                    )
                  : const ColoredBox(color: InkColors.playerCanvas),
            ),
            if (useDimOverlay)
              IgnorePointer(
                child: ColoredBox(
                  color: InkColors.playerCanvas.withValues(
                    alpha: ((1.0 - brightness) * 0.72).clamp(0.0, 0.72),
                  ),
                ),
              ),
            if (widget.playerState.showBufferingBar &&
                widget.playerState.errorMessage == null)
              IgnorePointer(
                child: Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: InkColors.playerScrim,
                      shape: BoxShape.circle,
                      border: Border.all(color: s.outlineVariant),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(Spacing.md),
                      child: SizedBox(
                        width: 32,
                        height: 32,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          color: s.primary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (widget.playerState.errorMessage != null && !widget.isInPip)
              ColoredBox(
                color: InkColors.playerScrim,
                child: ErrorStateView(
                  onDarkOverlay: true,
                  title: AppStrings.streamErrorTitle,
                  detail: widget.playerState.errorMessage,
                  primaryLabel: AppStrings.retry,
                  onPrimary: a.onRetry,
                  secondaryLabel: AppStrings.nextChannel,
                  onSecondary: a.onNext,
                ),
              ),
            if (!widget.isInPip)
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
                subtitlesEnabled: widget.playerState.hasSubtitlesEnabled,
                aspectMode: aspectMode,
                onBack: a.onBack,
                onOpenRemote: a.onOpenRemote,
                onCycleAspect: a.onCycleAspect,
                onTogglePip: a.onEnterPip,
                onShowShortcuts: a.onShowShortcuts,
                onPrevious: a.onPrevious,
                onPlayPause: a.onPlayPause,
                onNext: a.onNext,
                onToggleMute: a.onToggleMute,
                onVolumeChanged: a.onVolumeChanged,
                onToggleFullscreen: a.onToggleFullscreen,
                onOpenSubtitles: a.onOpenSubtitles,
                onOpenQualitySettings: a.onOpenQualitySettings,
                onOpenChannels: a.onOpenChannels,
              )
            else if (widget.isDesktop)
              DesktopPipExitOverlay(onExitPip: a.onExitPip),
            if (_activeGesture == _SwipeGesture.volume)
              PlayerHudPill(
                icon: _dragVolume.round() == 0
                    ? Icons.volume_off_outlined
                    : Icons.volume_up_outlined,
                label: '${_dragVolume.round()}%',
              ),
            if (_activeGesture == _SwipeGesture.brightness)
              PlayerHudPill(
                icon: Icons.brightness_6_outlined,
                label: '${(_dragBrightness * 100).round()}%',
              ),
            if (_activeGesture == _SwipeGesture.pip && _pipDragDelta >= 28)
              const PlayerHudPill(
                icon: Icons.picture_in_picture_alt_outlined,
                label: AppStrings.pipCue,
              ),
            if (widget.statusBadge != null &&
                _activeGesture == _SwipeGesture.none)
              PlayerHudPill(
                icon: Icons.aspect_ratio,
                label: widget.statusBadge!,
              ),
            if (widget.digitBuffer.isNotEmpty)
              DigitJumpOverlay(digits: widget.digitBuffer),
          ],
        ),
      ),
    );
  }
}
