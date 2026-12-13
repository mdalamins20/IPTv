import 'package:flutter/material.dart';

import '../../../core/strings.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/state_views.dart';
import '../../../data/channel.dart';
import 'channel_panel.dart';

class MissingChannelScaffold extends StatelessWidget {
  const MissingChannelScaffold({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: InkColors.playerCanvas,
      body: ErrorStateView(
        onDarkOverlay: true,
        title: AppStrings.channelNotFoundTitle,
        detail: AppStrings.channelNotFoundBody,
        primaryLabel: AppStrings.back,
        onPrimary: onBack,
      ),
    );
  }
}

class PlayerSideChannelPanel extends StatelessWidget {
  const PlayerSideChannelPanel({
    super.key,
    required this.channels,
    required this.activeChannelId,
    required this.onSelect,
    required this.onClose,
  });

  final List<Channel> channels;
  final String activeChannelId;
  final ValueChanged<Channel> onSelect;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Container(
      width: 320,
      decoration: BoxDecoration(
        color: s.surface,
        border: Border(left: BorderSide(color: s.outlineVariant)),
      ),
      child: SafeArea(
        left: false,
        child: ChannelListPanel(
          channels: channels,
          activeChannelId: activeChannelId,
          onSelect: onSelect,
          onClose: onClose,
        ),
      ),
    );
  }
}

Future<void> showChannelPanelSheet({
  required BuildContext context,
  required List<Channel> channels,
  required String activeChannelId,
  required ValueChanged<Channel> onSelect,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.72,
      child: ChannelListPanel(
        channels: channels,
        activeChannelId: activeChannelId,
        onSelect: (channel) {
          Navigator.of(sheetContext).pop();
          onSelect(channel);
        },
        onClose: () => Navigator.of(sheetContext).pop(),
      ),
    ),
  );
}
