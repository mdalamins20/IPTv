import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/layout/breakpoints.dart';
import '../../core/router.dart';
import '../../core/strings.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/channel_skeleton_grid.dart';
import '../../core/widgets/state_views.dart';
import '../../data/channel.dart';
import '../../data/playlist_repository.dart';
import 'channels_providers.dart';
import 'widgets/channel_card.dart';
import 'widgets/channel_search_bar.dart';
import 'widgets/continue_watching_row.dart';
import 'widgets/group_chips_bar.dart';

class ChannelsScreen extends ConsumerStatefulWidget {
  const ChannelsScreen({super.key});

  @override
  ConsumerState<ChannelsScreen> createState() => _ChannelsScreenState();
}

class _ChannelsScreenState extends ConsumerState<ChannelsScreen> {
  final _scrollController = ScrollController();
  final _searchFocusNode = FocusNode();

  @override
  void dispose() {
    _scrollController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _scrollToTop() {
    if (!_scrollController.hasClients) return;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      _scrollController.jumpTo(0);
    } else {
      _scrollController.animateTo(
        0,
        duration: Motion.standard,
        curve: Motion.curve,
      );
    }
  }

  void _openChannel(Channel channel) {
    HapticFeedback.selectionClick();
    context.push(AppRoutes.playerFor(channel.id));
  }

  void _focusSearch() {
    _searchFocusNode.requestFocus();
  }

  Future<void> _refreshChannels() async {
    final ok = await ref.read(playlistProvider.notifier).refreshLive();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok ? AppStrings.playlistUpdated : AppStrings.playlistUpdateFailed,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final playlistAsync = ref.watch(playlistProvider);

    ref.listen<String?>(selectedGroupProvider, (previous, next) {
      if (previous != next) {
        _scrollToTop();
      }
    });

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.keyK, control: true):
            _focusSearch,
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true):
            _focusSearch,
      },
      child: Focus(
        autofocus: true,
        skipTraversal: true,
        child: FocusTraversalGroup(
          policy: ReadingOrderTraversalPolicy(),
          child: playlistAsync.when(
            loading: () => const ChannelSkeletonGrid(),
            error: (error, _) => ErrorStateView(
              title: AppStrings.playlistErrorTitle,
              detail: error.toString(),
              primaryLabel: AppStrings.tryAgain,
              onPrimary: () => ref.read(playlistProvider.notifier).reload(),
            ),
            data: (playlist) => _buildContent(context, playlist),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, PlaylistData playlist) {
    final size = screenSizeOf(MediaQuery.sizeOf(context).width);
    final selectedGroup = ref.watch(selectedGroupProvider);
    final query = ref.watch(searchQueryProvider);
    final filtered = ref.watch(filteredChannelsProvider);
    final recents = ref.watch(recentChannelsProvider);
    final showChips = size != ScreenSize.expanded && playlist.groups.isNotEmpty;
    final showContinue = recents.isNotEmpty && query.isEmpty;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Spacing.lg,
            Spacing.md,
            Spacing.lg,
            Spacing.sm,
          ),
          child: Row(
            children: [
              if (size == ScreenSize.compact) ...[
                Text(
                  AppStrings.appName,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(width: Spacing.md),
              ],
              Expanded(
                child: ChannelSearchBar(
                  focusNode: _searchFocusNode,
                  initialQuery: query,
                  onQueryChanged: (value) {
                    ref.read(searchQueryProvider.notifier).setQuery(value);
                  },
                ),
              ),
            ],
          ),
        ),
        if (showChips)
          GroupChipsBar(
            groups: playlist.groups,
            selectedGroup: selectedGroup,
            onSelected: (group) {
              ref.read(selectedGroupProvider.notifier).select(group);
            },
          ),
        Expanded(
          child: RefreshIndicator(
            color: Theme.of(context).colorScheme.primary,
            backgroundColor: Theme.of(context).colorScheme.surface,
            onRefresh: _refreshChannels,
            child: filtered.isEmpty
                ? LayoutBuilder(
                    builder: (context, constraints) => SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: _buildEmptyState(query),
                      ),
                    ),
                  )
                : CustomScrollView(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      if (showContinue)
                        SliverToBoxAdapter(
                          child: ContinueWatchingRow(
                            channels: recents,
                            onSelect: _openChannel,
                          ),
                        ),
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
                          delegate: SliverChildBuilderDelegate((
                            context,
                            index,
                          ) {
                            final channel = filtered[index];
                            return ChannelCardTile(
                              key: ValueKey(channel.id),
                              channel: channel,
                              onTap: () => _openChannel(channel),
                            );
                          }, childCount: filtered.length),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(String query) {
    if (query.isNotEmpty) {
      return EmptyStateView(
        icon: Icons.search_off_outlined,
        title: AppStrings.navChannels,
        body: AppStrings.noSearchMatches(query),
        actionLabel: AppStrings.clearSearch,
        onAction: () => ref.read(searchQueryProvider.notifier).clear(),
      );
    }
    return const EmptyStateView(
      icon: Icons.tv_off_outlined,
      title: AppStrings.emptyPlaylistTitle,
      body: AppStrings.emptyPlaylistBody,
    );
  }
}
