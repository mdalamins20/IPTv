import 'package:flutter/material.dart';

import '../../../core/strings.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/tally_dot.dart';
import '../../../data/channel.dart';

const double _kChannelRowExtent = 56;

class ChannelListPanel extends StatefulWidget {
  const ChannelListPanel({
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
              final isActive = channel.id == widget.activeChannelId;

              return Material(
                color: isActive
                    ? s.primary.withValues(alpha: 0.14)
                    : Colors.transparent,
                child: InkWell(
                  onTap: () => widget.onSelect(channel),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Spacing.lg),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 36,
                          child: Text(
                            AppStrings.channelNumberLabel(channel.number),
                            style: t.labelMedium?.copyWith(
                              color: isActive ? s.primary : s.onSurfaceVariant,
                            ),
                          ),
                        ),
                        const SizedBox(width: Spacing.sm),
                        if (isActive) const TallyDot(),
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
                                  color: isActive ? s.primary : s.onSurface,
                                  fontWeight: isActive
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
              );
            },
          ),
        ),
      ],
    );
  }
}
