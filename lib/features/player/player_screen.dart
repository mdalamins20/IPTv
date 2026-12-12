import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../core/strings.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/state_views.dart';
import '../../data/channel.dart';
import '../../data/playlist_repository.dart';
import 'player_controller.dart';
import 'player_platform.dart';
import 'player_shortcuts.dart';
import 'widgets/channel_panel.dart';
import 'widgets/player_viewport.dart';

const Duration _kControlsAutoHide = Duration(seconds: 3);
const Duration _kDigitJumpDelay = Duration(milliseconds: 1500);
const double _kWidePanelBreakpoint = 800;

class PlayerScreen extends ConsumerStatefulWidget {
  const PlayerScreen({super.key, required this.channelId});

  final String channelId;

  @override
  ConsumerState<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends ConsumerState<PlayerScreen> {
  final _focusNode = FocusNode();
  Timer? _hideTimer;
  Timer? _digitTimer;

  bool _controlsVisible = true;
  bool _sidePanelOpen = false;
  bool _isFullscreen = false;
  String _digitBuffer = '';
  String? _loadedChannelId;

  bool get _isDesktop => switch (defaultTargetPlatform) {
    TargetPlatform.linux ||
    TargetPlatform.macOS ||
    TargetPlatform.windows => true,
    _ => false,
  };

  bool get _isMobile => switch (defaultTargetPlatform) {
    TargetPlatform.android || TargetPlatform.iOS => true,
    _ => false,
  };

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable().catchError((_) {});
    if (_isMobile) {
      enterMobilePlayerMode();
    }
    _scheduleAutoHide();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadInitialChannel());
  }

  @override
  void didUpdateWidget(covariant PlayerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.channelId != widget.channelId) {
      _loadInitialChannel();
    }
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _digitTimer?.cancel();
    _focusNode.dispose();
    WakelockPlus.disable().catchError((_) {});
    if (_isMobile) {
      exitMobilePlayerMode();
    } else if (_isDesktop && _isFullscreen) {
      setDesktopFullscreen(false);
    }
    super.dispose();
  }

  void _loadInitialChannel() {
    if (!mounted) return;
    final playlist = ref.read(playlistProvider).asData?.value;
    final channel = playlist?.byId[widget.channelId];
    if (channel != null && _loadedChannelId != channel.id) {
      _loadedChannelId = channel.id;
      ref.read(playerControllerProvider.notifier).playChannel(channel);
    }
  }

  Future<void> _toggleFullscreen() async {
    if (!_isDesktop) return;
    final next = !_isFullscreen;
    setState(() => _isFullscreen = next);
    await setDesktopFullscreen(next);
    _showControlsAndRestartTimer();
  }

  void _scheduleAutoHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(_kControlsAutoHide, () {
      if (mounted && !_sidePanelOpen) {
        setState(() => _controlsVisible = false);
      }
    });
  }

  void _showControlsAndRestartTimer() {
    if (!_controlsVisible) {
      setState(() => _controlsVisible = true);
    }
    _scheduleAutoHide();
  }

  void _toggleControls() {
    if (_controlsVisible) {
      _hideTimer?.cancel();
      setState(() => _controlsVisible = false);
    } else {
      _showControlsAndRestartTimer();
    }
  }

  void _tuneToChannel(Channel channel) {
    HapticFeedback.selectionClick();
    _loadedChannelId = channel.id;
    ref.read(playerControllerProvider.notifier).playChannel(channel);
    _showControlsAndRestartTimer();
  }

  void _stepChannel(int delta) {
    final playlist = ref.read(playlistProvider).asData?.value;
    final current = ref.read(playerControllerProvider).channel;
    if (playlist == null || playlist.channels.isEmpty || current == null) {
      return;
    }
    final channels = playlist.channels;
    final index = channels.indexWhere((c) => c.id == current.id);
    if (index < 0) return;
    final nextIndex = (index + delta) % channels.length;
    _tuneToChannel(
      channels[nextIndex < 0 ? nextIndex + channels.length : nextIndex],
    );
  }

  void _handleDigit(String digit) {
    if (_digitBuffer.length >= 4) return;
    setState(() => _digitBuffer = '$_digitBuffer$digit');
    _digitTimer?.cancel();
    _digitTimer = Timer(_kDigitJumpDelay, () {
      if (!mounted) return;
      final number = int.tryParse(_digitBuffer);
      setState(() => _digitBuffer = '');
      if (number == null) return;
      final match = ref.read(playlistProvider).asData?.value.byNumber[number];
      if (match != null) {
        _tuneToChannel(match);
      }
    });
  }

  Future<void> _exitPlayer() async {
    await ref.read(playerControllerProvider.notifier).leavePlayer();
    if (mounted) {
      context.pop();
    }
  }

  Future<void> _openChannelsPanel(
    List<Channel> channels,
    String activeId,
  ) async {
    if (MediaQuery.sizeOf(context).width >= _kWidePanelBreakpoint) {
      setState(() {
        _sidePanelOpen = !_sidePanelOpen;
        _controlsVisible = true;
      });
      if (_sidePanelOpen) {
        _hideTimer?.cancel();
      } else {
        _scheduleAutoHide();
      }
      return;
    }

    _hideTimer?.cancel();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.72,
        child: ChannelListPanel(
          channels: channels,
          activeChannelId: activeId,
          onSelect: (channel) {
            Navigator.of(sheetContext).pop();
            _tuneToChannel(channel);
          },
          onClose: () => Navigator.of(sheetContext).pop(),
        ),
      ),
    );
    if (mounted) {
      _showControlsAndRestartTimer();
    }
  }

  @override
  Widget build(BuildContext context) {
    final playlist = ref.watch(playlistProvider).asData?.value;
    final playerState = ref.watch(playerControllerProvider);
    final controller = ref.read(playerControllerProvider.notifier);
    final channel = playerState.channel ?? playlist?.byId[widget.channelId];

    if (playlist != null && channel != null && _loadedChannelId != channel.id) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _loadInitialChannel(),
      );
    }

    if (channel == null) {
      return Scaffold(
        backgroundColor: InkColors.playerCanvas,
        body: ErrorStateView(
          onDarkOverlay: true,
          title: AppStrings.channelNotFoundTitle,
          detail: AppStrings.channelNotFoundBody,
          primaryLabel: AppStrings.back,
          onPrimary: _exitPlayer,
        ),
      );
    }

    final channels = playlist?.channels ?? [channel];
    final wide = MediaQuery.sizeOf(context).width >= _kWidePanelBreakpoint;
    final s = Theme.of(context).colorScheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _exitPlayer();
      },
      child: Scaffold(
        backgroundColor: InkColors.playerCanvas,
        body: Focus(
          focusNode: _focusNode,
          autofocus: true,
          onKeyEvent: (_, event) => handlePlayerKeyEvent(
            event,
            PlayerShortcutCallbacks(
              onDigit: _handleDigit,
              onPlayPause: () {
                controller.togglePlayPause();
                _showControlsAndRestartTimer();
              },
              onToggleFullscreen: _toggleFullscreen,
              onEscape: () {
                if (_isFullscreen) {
                  _toggleFullscreen();
                } else if (_sidePanelOpen) {
                  setState(() => _sidePanelOpen = false);
                  _scheduleAutoHide();
                } else {
                  _exitPlayer();
                }
              },
              onPreviousChannel: () => _stepChannel(-1),
              onNextChannel: () => _stepChannel(1),
              onToggleMute: () {
                controller.toggleMute();
                _showControlsAndRestartTimer();
              },
              onVolumeDown: () {
                controller.adjustVolume(-5);
                _showControlsAndRestartTimer();
              },
              onVolumeUp: () {
                controller.adjustVolume(5);
                _showControlsAndRestartTimer();
              },
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: PlayerViewport(
                  channel: channel,
                  playerState: playerState,
                  videoController: controller.videoController,
                  controlsVisible: _controlsVisible,
                  isFullscreen: _isFullscreen,
                  isDesktop: _isDesktop,
                  digitBuffer: _digitBuffer,
                  onHover: _showControlsAndRestartTimer,
                  onTapVideo: _toggleControls,
                  onDoubleTapVideo: _isDesktop ? _toggleFullscreen : null,
                  onBack: _exitPlayer,
                  onPrevious: () => _stepChannel(-1),
                  onPlayPause: () {
                    controller.togglePlayPause();
                    _showControlsAndRestartTimer();
                  },
                  onNext: () => _stepChannel(1),
                  onRetry: controller.retry,
                  onToggleMute: () {
                    controller.toggleMute();
                    _showControlsAndRestartTimer();
                  },
                  onVolumeChanged: (value) {
                    controller.setVolume(value);
                    _showControlsAndRestartTimer();
                  },
                  onToggleFullscreen: _toggleFullscreen,
                  onOpenChannels: () =>
                      _openChannelsPanel(channels, channel.id),
                ),
              ),
              if (wide && _sidePanelOpen)
                Container(
                  width: 320,
                  decoration: BoxDecoration(
                    color: s.surface,
                    border: Border(left: BorderSide(color: s.outlineVariant)),
                  ),
                  child: SafeArea(
                    left: false,
                    child: ChannelListPanel(
                      channels: channels,
                      activeChannelId: channel.id,
                      onSelect: _tuneToChannel,
                      onClose: () {
                        setState(() => _sidePanelOpen = false);
                        _scheduleAutoHide();
                      },
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
