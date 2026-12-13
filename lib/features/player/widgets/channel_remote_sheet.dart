import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/strings.dart';
import '../../../core/theme/tokens.dart';
import '../../../data/channel.dart';
import '../player_controller.dart';
import 'channel_remote_keys.dart';
import 'player_track_tile.dart';

Future<void> openPlayerRemoteSheet({
  required BuildContext context,
  required PlaylistData? playlist,
  required PlayerState state,
  required PlayerControllerNotifier controller,
  required ValueChanged<Channel> onTuneChannel,
  required ValueChanged<int> onStepChannel,
  required VoidCallback onTogglePip,
  required VoidCallback onToggleFullscreen,
}) => showChannelRemoteSheet(
  context: context,
  channelsByNumber: playlist?.byNumber ?? const {},
  isPlaying: state.isPlaying,
  isMuted: state.isMuted,
  onTuneChannel: onTuneChannel,
  onPreviousChannel: () => onStepChannel(-1),
  onNextChannel: () => onStepChannel(1),
  onVolumeUp: () => controller.adjustVolume(5),
  onVolumeDown: () => controller.adjustVolume(-5),
  onToggleMute: controller.toggleMute,
  onTogglePlayPause: controller.togglePlayPause,
  onTogglePip: onTogglePip,
  onToggleFullscreen: onToggleFullscreen,
);

Future<void> showChannelRemoteSheet({
  required BuildContext context,
  required Map<int, Channel> channelsByNumber,
  required bool isPlaying,
  required bool isMuted,
  required ValueChanged<Channel> onTuneChannel,
  required VoidCallback onPreviousChannel,
  required VoidCallback onNextChannel,
  required VoidCallback onVolumeUp,
  required VoidCallback onVolumeDown,
  required VoidCallback onToggleMute,
  required VoidCallback onTogglePlayPause,
  required VoidCallback onTogglePip,
  required VoidCallback onToggleFullscreen,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => _ChannelRemoteBody(
      channelsByNumber: channelsByNumber,
      isPlaying: isPlaying,
      isMuted: isMuted,
      onTuneChannel: (ch) {
        Navigator.of(sheetContext).pop();
        onTuneChannel(ch);
      },
      onPreviousChannel: onPreviousChannel,
      onNextChannel: onNextChannel,
      onVolumeUp: onVolumeUp,
      onVolumeDown: onVolumeDown,
      onToggleMute: onToggleMute,
      onTogglePlayPause: onTogglePlayPause,
      onTogglePip: () {
        Navigator.of(sheetContext).pop();
        onTogglePip();
      },
      onToggleFullscreen: onToggleFullscreen,
      onClose: () => Navigator.of(sheetContext).pop(),
    ),
  );
}

class _ChannelRemoteBody extends StatefulWidget {
  const _ChannelRemoteBody({
    required this.channelsByNumber,
    required this.isPlaying,
    required this.isMuted,
    required this.onTuneChannel,
    required this.onPreviousChannel,
    required this.onNextChannel,
    required this.onVolumeUp,
    required this.onVolumeDown,
    required this.onToggleMute,
    required this.onTogglePlayPause,
    required this.onTogglePip,
    required this.onToggleFullscreen,
    required this.onClose,
  });

  final Map<int, Channel> channelsByNumber;
  final bool isPlaying;
  final bool isMuted;
  final ValueChanged<Channel> onTuneChannel;
  final VoidCallback onPreviousChannel;
  final VoidCallback onNextChannel;
  final VoidCallback onVolumeUp;
  final VoidCallback onVolumeDown;
  final VoidCallback onToggleMute;
  final VoidCallback onTogglePlayPause;
  final VoidCallback onTogglePip;
  final VoidCallback onToggleFullscreen;
  final VoidCallback onClose;

  @override
  State<_ChannelRemoteBody> createState() => _ChannelRemoteBodyState();
}

class _ChannelRemoteBodyState extends State<_ChannelRemoteBody> {
  String _digits = '';

  Channel? get _matchedChannel {
    final n = int.tryParse(_digits);
    return n == null ? null : widget.channelsByNumber[n];
  }

  void _appendDigit(String d) {
    if (_digits.length >= 4) return;
    HapticFeedback.selectionClick();
    setState(() => _digits = '$_digits$d');
  }

  void _backspace() {
    if (_digits.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() => _digits = _digits.substring(0, _digits.length - 1));
  }

  void _tune() {
    final match = _matchedChannel;
    if (match != null) widget.onTuneChannel(match);
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final match = _matchedChannel;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: Spacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TrackSheetHeader(
              title: AppStrings.remoteControl,
              onClose: widget.onClose,
            ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.all(Spacing.lg),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Column(
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: s.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(Radii.card),
                        border: Border.all(
                          color: match != null ? s.primary : s.outlineVariant,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Spacing.lg,
                          vertical: Spacing.md,
                        ),
                        child: Row(
                          children: [
                            Text(
                              _digits.isEmpty ? '---' : _digits.padLeft(3, '0'),
                              style: t.titleLarge?.copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            const SizedBox(width: Spacing.md),
                            Expanded(
                              child: Text(
                                _digits.isEmpty
                                    ? AppStrings.channelsPanel
                                    : (match?.name ?? AppStrings.remoteNoMatch),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: Spacing.md),
                    for (final row in const [
                      ['1', '2', '3'],
                      ['4', '5', '6'],
                      ['7', '8', '9'],
                    ]) ...[
                      Row(
                        children: [
                          for (var i = 0; i < row.length; i++) ...[
                            if (i > 0) const SizedBox(width: Spacing.sm),
                            Expanded(
                              child: RemoteKeyButton(
                                label: row[i],
                                onTap: () => _appendDigit(row[i]),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: Spacing.sm),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: RemoteKeyButton(
                            icon: Icons.backspace_outlined,
                            tooltip: AppStrings.remoteBackspace,
                            onTap: _backspace,
                          ),
                        ),
                        const SizedBox(width: Spacing.sm),
                        Expanded(
                          child: RemoteKeyButton(
                            label: '0',
                            onTap: () => _appendDigit('0'),
                          ),
                        ),
                        const SizedBox(width: Spacing.sm),
                        Expanded(
                          child: FilledButton(
                            onPressed: match != null ? _tune : null,
                            child: const Text(AppStrings.remoteTune),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: Spacing.md),
                    RemoteActionRows(
                      isPlaying: widget.isPlaying,
                      isMuted: widget.isMuted,
                      onPreviousChannel: widget.onPreviousChannel,
                      onNextChannel: widget.onNextChannel,
                      onVolumeDown: widget.onVolumeDown,
                      onVolumeUp: widget.onVolumeUp,
                      onToggleMute: widget.onToggleMute,
                      onTogglePlayPause: widget.onTogglePlayPause,
                      onTogglePip: widget.onTogglePip,
                      onToggleFullscreen: widget.onToggleFullscreen,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
