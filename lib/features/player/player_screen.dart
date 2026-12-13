import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../data/channel.dart';
import '../../data/platform_bridge.dart';
import '../../data/playlist_repository.dart';
import 'player_controller.dart';
import 'player_platform.dart';
import 'widgets/channel_panel_sheet.dart';
import 'widgets/channel_remote_sheet.dart';
import 'widgets/player_hud.dart';
import 'widgets/player_screen_body.dart';
import 'widgets/player_track_sheets.dart';
import 'widgets/shortcuts_dialog.dart';

const Duration _kControlsAutoHide = Duration(seconds: 3);
const Duration _kDigitJumpDelay = Duration(milliseconds: 1500);
const Duration _kStatusHudDelay = Duration(milliseconds: 1200);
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
  Timer? _statusTimer;

  bool _controlsVisible = true;
  bool _sidePanelOpen = false;
  late bool _isFullscreen = isMobilePlayerPlatform;
  bool _isInPip = false;
  String _digitBuffer = '';
  String? _statusBadge;
  String? _loadedChannelId;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable().catchError((_) {});
    if (isMobilePlayerPlatform) enterMobilePlayerMode();
    registerPipModeListener((inPip) {
      if (mounted) setState(() => _isInPip = inPip);
    });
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
    _statusTimer?.cancel();
    _focusNode.dispose();
    registerPipModeListener(null);
    WakelockPlus.disable().catchError((_) {});
    setNativeScreenBrightness(null);
    cleanupPlayerPlatform(isInPip: _isInPip, isFullscreen: _isFullscreen);
    super.dispose();
  }

  void _loadInitialChannel() {
    if (!mounted) return;
    final ch = ref.read(playlistProvider).asData?.value.byId[widget.channelId];
    if (ch != null && _loadedChannelId != ch.id) {
      _loadedChannelId = ch.id;
      ref.read(playerControllerProvider.notifier).playChannel(ch);
    }
  }

  void _showStatusBadge(String label) {
    _statusTimer?.cancel();
    setState(() => _statusBadge = label);
    _statusTimer = Timer(_kStatusHudDelay, () {
      if (mounted) setState(() => _statusBadge = null);
    });
  }

  Future<void> _toggleFullscreen() async {
    final next = !_isFullscreen;
    setState(() => _isFullscreen = next);
    await applyPlatformFullscreen(next);
    _showControls();
  }

  Future<void> _togglePip() async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      await enterAndroidPipMode();
      return;
    }
    if (!isDesktopPlayerPlatform) return;
    final next = !_isInPip;
    setState(() {
      _isInPip = next;
      if (next) _isFullscreen = _sidePanelOpen = false;
    });
    await setDesktopPipMode(next);
    if (!next) _showControls();
  }

  void _cycleAspectMode() {
    final mode = ref.read(playerControllerProvider.notifier).cycleAspectMode();
    HapticFeedback.selectionClick();
    _showStatusBadge(mode.label);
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
    if (!_controlsVisible) return _showControls();
    _hideTimer?.cancel();
    setState(() => _controlsVisible = false);
  }

  void _run(VoidCallback action) {
    action();
    _showControls();
  }

  void _tuneToChannel(Channel channel) {
    HapticFeedback.selectionClick();
    _loadedChannelId = channel.id;
    _run(
      () => ref.read(playerControllerProvider.notifier).playChannel(channel),
    );
  }

  void _stepChannel(int delta) {
    final next = stepPlaylistChannel(
      ref.read(playlistProvider).asData?.value.channels,
      ref.read(playerControllerProvider).channel,
      delta,
    );
    if (next != null) _tuneToChannel(next);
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

  Future<void> _openChannelsPanel(List<Channel> channels, String id) async {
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
        activeChannelId: id,
        onSelect: _tuneToChannel,
      ),
    );
  }

  void _onEscape() {
    if (_isInPip && isDesktopPlayerPlatform) {
      _togglePip();
    } else if (_isFullscreen) {
      _toggleFullscreen();
    } else if (_sidePanelOpen) {
      _run(() => setState(() => _sidePanelOpen = false));
    } else {
      _exitPlayer();
    }
  }

  @override
  Widget build(BuildContext context) {
    final playlist = ref.watch(playlistProvider).asData?.value;
    final state = ref.watch(playerControllerProvider);
    final ctrl = ref.read(playerControllerProvider.notifier);
    final channel = state.channel ?? playlist?.byId[widget.channelId];

    if (playlist != null && channel != null && _loadedChannelId != channel.id) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _loadInitialChannel(),
      );
    }
    if (channel == null) return MissingChannelScaffold(onBack: _exitPlayer);

    final channels = playlist?.channels ?? [channel];
    final wide = MediaQuery.sizeOf(context).width >= _kWidePanelBreakpoint;

    return PlayerScreenBody(
      focusNode: _focusNode,
      channel: channel,
      channels: channels,
      playerState: state,
      videoController: ctrl.videoController,
      controlsVisible: _controlsVisible,
      isFullscreen: _isFullscreen,
      isDesktop: isDesktopPlayerPlatform,
      isInPip: _isInPip,
      showSidePanel: wide && _sidePanelOpen,
      digitBuffer: _digitBuffer,
      statusBadge: _statusBadge,
      onDigit: _handleDigit,
      onEscape: _onEscape,
      onVolumeDown: () => _run(() => ctrl.adjustVolume(-5)),
      onVolumeUp: () => _run(() => ctrl.adjustVolume(5)),
      onSelectChannel: _tuneToChannel,
      onCloseSidePanel: () =>
          _run(() => setState(() => _sidePanelOpen = false)),
      actions: PlayerViewportActions(
        onHover: _showControls,
        onTapVideo: _toggleControls,
        onDoubleTapVideo: isDesktopPlayerPlatform ? _toggleFullscreen : null,
        onBack: _exitPlayer,
        onOpenRemote: () => _openModal(
          () => openPlayerRemoteSheet(
            context: context,
            playlist: playlist,
            state: state,
            controller: ctrl,
            onTuneChannel: _tuneToChannel,
            onStepChannel: _stepChannel,
            onTogglePip: _togglePip,
            onToggleFullscreen: _toggleFullscreen,
          ),
        ),
        onCycleAspect: _cycleAspectMode,
        onEnterPip: _togglePip,
        onExitPip: _togglePip,
        onShowShortcuts: () =>
            _openModal(() => showKeyboardShortcutsDialog(context)),
        onPrevious: () => _stepChannel(-1),
        onPlayPause: () => _run(ctrl.togglePlayPause),
        onNext: () => _stepChannel(1),
        onRetry: ctrl.retry,
        onToggleMute: () => _run(ctrl.toggleMute),
        onVolumeChanged: (v) => _run(() => ctrl.setVolume(v)),
        onBrightnessChanged: (b) => _run(() => ctrl.setBrightness(b)),
        onToggleFullscreen: _toggleFullscreen,
        onOpenSubtitles: () =>
            _openModal(() => openPlayerSubtitlesSheet(context, state, ctrl)),
        onOpenQualitySettings: () =>
            _openModal(() => openPlayerQualitySheet(context, state, ctrl)),
        onOpenChannels: () => _openChannelsPanel(channels, channel.id),
      ),
    );
  }
}
