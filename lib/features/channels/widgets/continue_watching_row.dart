import 'package:flutter/material.dart';

import '../../../core/strings.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/focus_ring.dart';
import '../../../data/channel.dart';
import 'channel_logo.dart';

class ContinueWatchingRow extends StatelessWidget {
  const ContinueWatchingRow({
    super.key,
    required this.channels,
    required this.onSelect,
  });

  final List<Channel> channels;
  final ValueChanged<Channel> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Spacing.lg,
            Spacing.md,
            Spacing.lg,
            Spacing.sm,
          ),
          child: Text(AppStrings.continueWatching, style: t.titleMedium),
        ),
        SizedBox(
          height: 118,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: Spacing.lg),
            itemCount: channels.length,
            separatorBuilder: (_, _) => const SizedBox(width: Spacing.md),
            itemBuilder: (context, index) {
              final channel = channels[index];
              return _ContinueCard(
                key: ValueKey('recent-${channel.id}'),
                channel: channel,
                onTap: () => onSelect(channel),
              );
            },
          ),
        ),
        const SizedBox(height: Spacing.sm),
      ],
    );
  }
}

class _ContinueCard extends StatefulWidget {
  const _ContinueCard({super.key, required this.channel, required this.onTap});

  final Channel channel;
  final VoidCallback onTap;

  @override
  State<_ContinueCard> createState() => _ContinueCardState();
}

class _ContinueCardState extends State<_ContinueCard> {
  bool _hover = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final c = widget.channel;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: SizedBox(
        width: 150,
        child: FocusRing(
          focused: _focused,
          radius: Radii.card,
          child: Semantics(
            button: true,
            label: AppStrings.channelSemantics(c.number, c.name),
            child: Material(
              color: s.surface,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Radii.card),
                side: BorderSide(color: _hover ? s.primary : s.outlineVariant),
              ),
              child: InkWell(
                onTap: widget.onTap,
                onFocusChange: (value) {
                  if (_focused != value) {
                    setState(() => _focused = value);
                  }
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: ColoredBox(
                        color: s.surfaceContainerHigh,
                        child: Padding(
                          padding: const EdgeInsets.all(Spacing.md),
                          child: ChannelLogo(
                            url: c.logo,
                            name: c.name,
                            memCacheWidth: 200,
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Spacing.sm + 2,
                        vertical: Spacing.sm,
                      ),
                      child: Text(
                        c.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
