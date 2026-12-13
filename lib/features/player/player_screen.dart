import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../core/theme/tokens.dart';
import '../../data/channel.dart';
import '../../data/platform_bridge.dart';
import '../../data/playlist_repository.dart';
import 'player_controller.dart';
import 'player_platform.dart';
import 'player_shortcuts.dart';
import 'widgets/channel_panel_sheet.dart';
import 'widgets/player_track_sheets.dart';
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

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable().catchError((_) {});
    if (isMobilePlayerPlatform) enterMobilePlayerMode();
    _scheduleAutoHide();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadInitialChannel());
  }

  @override
  void didUpdateWidget(covariant PlayerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.channelId != widget.channelId) _loadInitialChannel();
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _digitTimer?.cancel();
    _focusNode.dispose();
    WakelockPlus.disable().catchError((_) {});
    setNativeScreenBrightness(null);
    if (isMobilePlayerPlatform) {
      exitMobilePlayerMode();
    } else if (isDesktopPlayerPlatform && _isFullscreen) {
      setDesktopFullscreen(false);
    }
    super.dispose();
  }

  void _loadInitialChannel() {
    if (!mounted) return;
    final channel = ref
        .read(playlistProvider)
        .asData
        ?.value
        .byId[widget.channelId];
    if (channel != null && _loadedChannelId != channel.id) {
      _loadedChannelId = channel.id;
      ref.read(playerControllerProvider.notifier).playChannel(channel);
    }
  }

  Future<void> _toggleFullscreen() async {
    if (!isDesktopPlayerPlatform) return;
    final next = !_isFullscreen;
    setState(() => _isFullscreen = next);
    await setDesktopFullscreen(next);
    _showControls();
  }

  void _scheduleAutoHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(_kControlsAutoHide, () {
      if (mounted && !_sidePanelOpen) setState(() => _controlsVisible = false);
    });
  }

  void _showControls() {
    if (!_controlsVisible) setState(() => _controlsVisible = true);
    _scheduleAutoHide();
  }

  void _toggleControls() {
    if (_controlsVisible) {
      _hideTimer?.cancel();
      setState(() => _controlsVisible = false);
      return;
    }
    _showControls();
  }

  void _runWithControls(VoidCallback action) {
    action();
    _showControls();
  }

  void _tuneToChannel(Channel channel) {
    HapticFeedback.selectionClick();
    _loadedChannelId = channel.id;
    _runWithControls(
      () => ref.read(playerControllerProvider.notifier).playChannel(channel),
    );
  }

  void _stepChannel(int delta) {
    final channels = ref.read(playlistProvider).asData?.value.channels;
    final current = ref.read(playerControllerProvider).channel;
    if (channels == null || channels.isEmpty || current == null) return;
    final index = channels.indexWhere((c) => c.id == current.id);
    if (index < 0) return;
    _tuneToChannel(channels[(index + delta) % channels.length]);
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
      if (match != null) _tuneToChannel(match);
    });
  }

  Future<void> _exitPlayer() async {
    await ref.read(playerControllerProvider.notifier).leavePlayer();
    if (mounted) context.pop();
  }

  Future<void> _openModal(Future<void> Function() open) async {
    _hideTimer?.cancel();
    await open();
    if (mounted) _showControls();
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
      _sidePanelOpen ? _hideTimer?.cancel() : _scheduleAutoHide();
      return;
    }
    await _openModal(
      () => showChannelPanelSheet(
        context: context,
        channels: channels,
        activeChannelId: activeId,
        onSelect: _tuneToChannel,
      ),
    );
  }

  void _onEscape() {
    if (_isFullscreen) {
      _toggleFullscreen();
    } else if (_sidePanelOpen) {
      _runWithControls(() => setState(() => _sidePanelOpen = false));
    } else {
      _exitPlayer();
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

    if (channel == null) return MissingChannelScaffold(onBack: _exitPlayer);

    final channels = playlist?.channels ?? [channel];
    final wide = MediaQuery.sizeOf(context).width >= _kWidePanelBreakpoint;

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
              onPlayPause: () => _runWithControls(controller.togglePlayPause),
              onToggleFullscreen: _toggleFullscreen,
              onEscape: _onEscape,
              onPreviousChannel: () => _stepChannel(-1),
              onNextChannel: () => _stepChannel(1),
              onToggleMute: () => _runWithControls(controller.toggleMute),
              onVolumeDown: () =>
                  _runWithControls(() => controller.adjustVolume(-5)),
              onVolumeUp: () =>
                  _runWithControls(() => controller.adjustVolume(5)),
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
                  isDesktop: isDesktopPlayerPlatform,
                  digitBuffer: _digitBuffer,
                  onHover: _showControls,
                  onTapVideo: _toggleControls,
                  onDoubleTapVideo: isDesktopPlayerPlatform
                      ? _toggleFullscreen
                      : null,
                  onBack: _exitPlayer,
                  onPrevious: () => _stepChannel(-1),
                  onPlayPause: () =>
                      _runWithControls(controller.togglePlayPause),
                  onNext: () => _stepChannel(1),
                  onRetry: controller.retry,
                  onToggleMute: () => _runWithControls(controller.toggleMute),
                  onVolumeChanged: (v) =>
                      _runWithControls(() => controller.setVolume(v)),
                  onBrightnessChanged: (b) =>
                      _runWithControls(() => controller.setBrightness(b)),
                  onToggleFullscreen: _toggleFullscreen,
                  onOpenSubtitles: () => _openModal(
                    () => openPlayerSubtitlesSheet(
                      context,
                      playerState,
                      controller,
                    ),
                  ),
                  onOpenQualitySettings: () => _openModal(
                    () => openPlayerQualitySheet(
                      context,
                      playerState,
                      controller,
                    ),
                  ),
                  onOpenChannels: () =>
                      _openChannelsPanel(channels, channel.id),
                ),
              ),
              if (wide && _sidePanelOpen)
                PlayerSideChannelPanel(
                  channels: channels,
                  activeChannelId: channel.id,
                  onSelect: _tuneToChannel,
                  onClose: () => _runWithControls(
                    () => setState(() => _sidePanelOpen = false),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
