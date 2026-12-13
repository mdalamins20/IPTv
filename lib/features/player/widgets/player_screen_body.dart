import 'package:flutter/material.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../../../core/theme/tokens.dart';
import '../../../data/channel.dart';
import '../player_controller.dart';
import '../player_shortcuts.dart';
import 'channel_panel_sheet.dart';
import 'player_hud.dart';
import 'player_viewport.dart';

class PlayerScreenBody extends StatelessWidget {
  const PlayerScreenBody({
    super.key,
    required this.focusNode,
    required this.channel,
    required this.channels,
    required this.playerState,
    required this.videoController,
    required this.controlsVisible,
    required this.isFullscreen,
    required this.isDesktop,
    required this.isInPip,
    required this.showSidePanel,
    required this.digitBuffer,
    required this.statusBadge,
    required this.actions,
    required this.onDigit,
    required this.onEscape,
    required this.onVolumeDown,
    required this.onVolumeUp,
    required this.onSelectChannel,
    required this.onCloseSidePanel,
  });

  final FocusNode focusNode;
  final Channel channel;
  final List<Channel> channels;
  final PlayerState playerState;
  final VideoController? videoController;
  final bool controlsVisible;
  final bool isFullscreen;
  final bool isDesktop;
  final bool isInPip;
  final bool showSidePanel;
  final String digitBuffer;
  final String? statusBadge;
  final PlayerViewportActions actions;
  final ValueChanged<String> onDigit;
  final VoidCallback onEscape;
  final VoidCallback onVolumeDown;
  final VoidCallback onVolumeUp;
  final ValueChanged<Channel> onSelectChannel;
  final VoidCallback onCloseSidePanel;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) actions.onBack();
      },
      child: Scaffold(
        backgroundColor: InkColors.playerCanvas,
        body: Focus(
          focusNode: focusNode,
          autofocus: true,
          onKeyEvent: (_, event) => handlePlayerKeyEvent(
            event,
            PlayerShortcutCallbacks(
              onDigit: onDigit,
              onPlayPause: actions.onPlayPause,
              onToggleFullscreen: actions.onToggleFullscreen,
              onTogglePip: actions.onEnterPip,
              onCycleAspect: actions.onCycleAspect,
              onOpenRemote: actions.onOpenRemote,
              onToggleChannels: actions.onOpenChannels,
              onOpenSubtitles: actions.onOpenSubtitles,
              onOpenQuality: actions.onOpenQualitySettings,
              onShowShortcuts: actions.onShowShortcuts,
              onEscape: onEscape,
              onPreviousChannel: actions.onPrevious,
              onNextChannel: actions.onNext,
              onToggleMute: actions.onToggleMute,
              onVolumeDown: onVolumeDown,
              onVolumeUp: onVolumeUp,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: PlayerViewport(
                  channel: channel,
                  playerState: playerState,
                  videoController: videoController,
                  controlsVisible: controlsVisible,
                  isFullscreen: isFullscreen,
                  isDesktop: isDesktop,
                  isInPip: isInPip,
                  digitBuffer: digitBuffer,
                  statusBadge: statusBadge,
                  actions: actions,
                ),
              ),
              if (showSidePanel && !isInPip)
                PlayerSideChannelPanel(
                  channels: channels,
                  activeChannelId: channel.id,
                  onSelect: onSelectChannel,
                  onClose: onCloseSidePanel,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
