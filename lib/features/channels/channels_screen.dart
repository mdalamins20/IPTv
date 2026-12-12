import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../core/widgets/channel_skeleton_grid.dart';
import '../../core/widgets/state_views.dart';
import '../../data/playlist_repository.dart';

class ChannelsScreen extends ConsumerWidget {
  const ChannelsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlistAsync = ref.watch(playlistProvider);

    return playlistAsync.when(
      loading: () => const ChannelSkeletonGrid(),
      error: (error, _) => ErrorStateView(
        title: AppStrings.playlistErrorTitle,
        detail: error.toString(),
        primaryLabel: AppStrings.tryAgain,
        onPrimary: () => ref.read(playlistProvider.notifier).reload(),
      ),
      data: (playlist) => Center(
        child: Text(
          '${AppStrings.navChannels} (${playlist.channels.length})',
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
    );
  }
}
