import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router.dart';
import '../../core/strings.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/channel_skeleton_grid.dart';
import '../../core/widgets/state_views.dart';
import '../../data/playlist_repository.dart';
import '../channels/channels_providers.dart';
import '../channels/widgets/channel_card.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlistAsync = ref.watch(playlistProvider);

    return FocusTraversalGroup(
      policy: ReadingOrderTraversalPolicy(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Spacing.lg,
              Spacing.lg,
              Spacing.lg,
              Spacing.sm,
            ),
            child: Text(
              AppStrings.navFavorites,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          Expanded(
            child: playlistAsync.when(
              loading: () => const ChannelSkeletonGrid(itemCount: 6),
              error: (error, _) => ErrorStateView(
                title: AppStrings.playlistErrorTitle,
                detail: error.toString(),
                primaryLabel: AppStrings.tryAgain,
                onPrimary: () => ref.read(playlistProvider.notifier).reload(),
              ),
              data: (_) {
                final favorites = ref.watch(favoriteChannelsProvider);
                if (favorites.isEmpty) {
                  return EmptyStateView(
                    icon: Icons.favorite_outline,
                    title: AppStrings.noFavoritesTitle,
                    body: AppStrings.noFavoritesBody,
                    actionLabel: AppStrings.browseChannels,
                    onAction: () => context.go(AppRoutes.channels),
                  );
                }

                return CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.all(Spacing.lg),
                      sliver: SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 200,
                              mainAxisSpacing: Spacing.md,
                              crossAxisSpacing: Spacing.md,
                              childAspectRatio: 1.15,
                            ),
                        delegate: SliverChildBuilderDelegate((context, index) {
                          final channel = favorites[index];
                          return ChannelCardTile(
                            key: ValueKey(channel.id),
                            channel: channel,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              context.push(AppRoutes.playerFor(channel.id));
                            },
                          );
                        }, childCount: favorites.length),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
