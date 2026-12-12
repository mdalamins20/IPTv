import 'package:flutter/material.dart';

import '../../../data/channel.dart';
import 'channel_panel.dart';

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
