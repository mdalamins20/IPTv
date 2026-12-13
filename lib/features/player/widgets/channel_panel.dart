import 'package:flutter/material.dart';

import '../../../core/strings.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/channel_number_badge.dart';
import '../../../core/widgets/focus_ring.dart';
import '../../../core/widgets/tally_dot.dart';
import '../../../data/channel.dart';
import 'player_hud.dart';

const double _kChannelRowExtent = 60;

class ChannelListPanel extends StatefulWidget {
  const ChannelListPanel({
    super.key,
    required this.channels,
    required this.activeChannelId,
    required this.onSelect,
    this.onClose,
  });

  final List<Channel> channels;
  final String activeChannelId;
  final ValueChanged<Channel> onSelect;
  final VoidCallback? onClose;

  @override
  State<ChannelListPanel> createState() => _ChannelListPanelState();
}

class _ChannelListPanelState extends State<ChannelListPanel> {
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    final activeIndex = widget.channels.indexWhere(
      (c) => c.id == widget.activeChannelId,
    );
    final initialOffset = activeIndex > 2
        ? (activeIndex - 2) * _kChannelRowExtent
        : 0.0;
    _scrollController = ScrollController(initialScrollOffset: initialOffset);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Spacing.lg,
            Spacing.md,
            Spacing.sm,
            Spacing.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(AppStrings.channelsPanel, style: t.titleMedium),
              ),
              if (widget.onClose != null)
                IconButton(
                  tooltip: AppStrings.close,
                  onPressed: widget.onClose,
                  icon: Icon(Icons.close, color: s.onSurfaceVariant),
                ),
            ],
          ),
        ),
        const Divider(),
        Expanded(
          child: ListView.builder(
            controller: _scrollController,
            itemExtent: _kChannelRowExtent,
            itemCount: widget.channels.length,
            itemBuilder: (context, index) {
              final channel = widget.channels[index];
              return _ChannelPanelRow(
                channel: channel,
                isActive: channel.id == widget.activeChannelId,
                onTap: () => widget.onSelect(channel),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ChannelPanelRow extends StatefulWidget {
  const _ChannelPanelRow({
    required this.channel,
    required this.isActive,
    required this.onTap,
  });

  final Channel channel;
  final bool isActive;
  final VoidCallback onTap;

  @override
  State<_ChannelPanelRow> createState() => _ChannelPanelRowState();
}

class _ChannelPanelRowState extends State<_ChannelPanelRow> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final channel = widget.channel;

    return FocusRing(
      focused: _focused,
      radius: Radii.card,
      child: Material(
        color: widget.isActive
            ? s.primary.withValues(alpha: 0.14)
            : Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          onFocusChange: (v) {
            if (_focused != v) setState(() => _focused = v);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Spacing.lg),
            child: Row(
              children: [
                ChannelNumberBadge(
                  number: channel.number,
                  active: widget.isActive,
                  size: 28,
                ),
                const SizedBox(width: Spacing.sm),
                PlayerChannelAvatar(
                  channel: channel,
                  size: 36,
                  onDarkOverlay: false,
                ),
                const SizedBox(width: Spacing.sm),
                if (widget.isActive) const TallyDot(),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        channel.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodyMedium?.copyWith(
                          color: widget.isActive ? s.primary : s.onSurface,
                          fontWeight: widget.isActive
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                      Text(
                        channel.group,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodySmall,
                      ),
                    ],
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
