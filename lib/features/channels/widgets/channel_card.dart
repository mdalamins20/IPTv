import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/strings.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/focus_ring.dart';
import '../../../core/widgets/tally_dot.dart';
import '../../../data/channel.dart';
import '../../../data/prefs_repository.dart';
import '../channels_providers.dart';
import 'channel_logo.dart';

/// Connects a single [ChannelCard] via targeted `select` watches so toggling
/// a favorite or changing the playing channel rebuilds only affected cards.
class ChannelCardTile extends ConsumerWidget {
  const ChannelCardTile({
    super.key,
    required this.channel,
    required this.onTap,
  });

  final Channel channel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPlaying = ref.watch(
      activeChannelIdProvider.select((id) => id == channel.id),
    );
    final isFavorite = ref.watch(
      favoritesProvider.select((favs) => favs.contains(channel.id)),
    );

    return ChannelCard(
      channel: channel,
      isPlaying: isPlaying,
      isFavorite: isFavorite,
      onTap: onTap,
      onToggleFavorite: () {
        HapticFeedback.selectionClick();
        final adding = !isFavorite;
        ref.read(favoritesProvider.notifier).toggle(channel.id);
        final messenger = ScaffoldMessenger.maybeOf(context);
        if (messenger != null) {
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                duration: const Duration(milliseconds: 1400),
                content: Text(
                  adding
                      ? AppStrings.addedToFavorites
                      : AppStrings.removedFromFavorites,
                ),
              ),
            );
        }
      },
    );
  }
}

class ChannelCard extends StatefulWidget {
  const ChannelCard({
    super.key,
    required this.channel,
    required this.isPlaying,
    required this.isFavorite,
    required this.onTap,
    required this.onToggleFavorite,
  });

  final Channel channel;
  final bool isPlaying;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;

  @override
  State<ChannelCard> createState() => _ChannelCardState();
}

class _ChannelCardState extends State<ChannelCard> {
  bool _hover = false;
  bool _focused = false;

  bool get _isDesktopPlatform => switch (defaultTargetPlatform) {
    TargetPlatform.linux ||
    TargetPlatform.macOS ||
    TargetPlatform.windows => true,
    _ => false,
  };

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final c = widget.channel;
    final highlighted = _hover || widget.isPlaying;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final showFavorite =
        !_isDesktopPlatform || _hover || _focused || widget.isFavorite;

    final card = FocusRing(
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
            side: BorderSide(
              color: highlighted ? s.primary : s.outlineVariant,
              width: widget.isPlaying ? 1.5 : 1,
            ),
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
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: ColoredBox(
                          color: s.surfaceContainerHigh,
                          child: Padding(
                            padding: const EdgeInsets.all(Spacing.lg),
                            child: ChannelLogo(url: c.logo, name: c.name),
                          ),
                        ),
                      ),
                      Positioned(
                        left: Spacing.sm,
                        top: Spacing.sm,
                        child: ChannelNumberBadge(number: c.number),
                      ),
                      if (showFavorite)
                        Positioned(
                          right: 0,
                          top: 0,
                          child: FavoriteButton(
                            active: widget.isFavorite,
                            onPressed: widget.onToggleFavorite,
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Spacing.md,
                    Spacing.sm,
                    Spacing.md,
                    10,
                  ),
                  child: Row(
                    children: [
                      if (widget.isPlaying) const TallyDot(),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              c.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.bodyMedium,
                            ),
                            Text(
                              c.group,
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
              ],
            ),
          ),
        ),
      ),
    );

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: disableAnimations
          ? card
          : AnimatedScale(
              scale: _hover ? 1.02 : 1.0,
              duration: Motion.hover,
              curve: Motion.curve,
              child: card,
            ),
    );
  }
}

class ChannelNumberBadge extends StatelessWidget {
  const ChannelNumberBadge({super.key, required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;

    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: s.surface.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(Radii.chip),
          border: Border.all(color: s.outlineVariant),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Spacing.xs + 3,
            vertical: 2,
          ),
          child: Center(
            widthFactor: 1,
            child: Text(
              AppStrings.channelNumberLabel(number),
              style: t.labelMedium?.copyWith(
                color: s.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class FavoriteButton extends StatelessWidget {
  const FavoriteButton({
    super.key,
    required this.active,
    required this.onPressed,
  });

  final bool active;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final tooltip = active
        ? AppStrings.removeFromFavorites
        : AppStrings.addToFavorites;

    return Semantics(
      button: true,
      toggled: active,
      label: tooltip,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        iconSize: 20,
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        icon: Icon(
          active ? Icons.favorite : Icons.favorite_outline,
          color: active ? s.primary : s.onSurfaceVariant,
        ),
      ),
    );
  }
}
