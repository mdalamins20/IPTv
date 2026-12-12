import 'package:flutter/material.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../../../core/strings.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/state_views.dart';
import '../../../data/channel.dart';
import '../player_controller.dart';
import 'digit_jump_overlay.dart';
import 'player_controls_overlay.dart';

class PlayerViewport extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final vc = videoController;

    return MouseRegion(
      cursor: isDesktop && !controlsVisible
          ? SystemMouseCursors.none
          : MouseCursor.defer,
      onHover: (_) => onHover(),
      child: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTapVideo,
            onDoubleTap: onDoubleTapVideo,
            child: vc != null
                ? Video(
                    controller: vc,
                    controls: NoVideoControls,
                    fill: InkColors.playerCanvas,
                    wakelock: false,
                  )
                : const ColoredBox(color: InkColors.playerCanvas),
          ),
          if (playerState.showBufferingBar)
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
          if (playerState.errorMessage != null)
            ColoredBox(
              color: InkColors.playerScrim,
              child: ErrorStateView(
                onDarkOverlay: true,
                title: AppStrings.streamErrorTitle,
                detail: playerState.errorMessage,
                primaryLabel: AppStrings.retry,
                onPrimary: onRetry,
                secondaryLabel: AppStrings.nextChannel,
                onSecondary: onNext,
              ),
            ),
          PlayerControlsOverlay(
            visible: controlsVisible || playerState.errorMessage != null,
            channel: channel,
            isPlaying: playerState.isPlaying,
            volume: playerState.volume,
            isMuted: playerState.isMuted,
            isFullscreen: isFullscreen,
            isDesktop: isDesktop,
            onBack: onBack,
            onPrevious: onPrevious,
            onPlayPause: onPlayPause,
            onNext: onNext,
            onToggleMute: onToggleMute,
            onVolumeChanged: onVolumeChanged,
            onToggleFullscreen: onToggleFullscreen,
            onOpenChannels: onOpenChannels,
          ),
          if (digitBuffer.isNotEmpty) DigitJumpOverlay(digits: digitBuffer),
        ],
      ),
    );
  }
}
