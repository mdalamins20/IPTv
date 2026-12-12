import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/channel.dart';
import '../../data/playlist_repository.dart';
import '../../data/prefs_repository.dart';

class SelectedGroupNotifier extends Notifier<String?> {
  @override
  String? build() => null; // null represents "All"

  void select(String? group) {
    state = group;
  }
}

final selectedGroupProvider = NotifierProvider<SelectedGroupNotifier, String?>(
  SelectedGroupNotifier.new,
);

class SearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String query) {
    final normalized = query.trim();
    if (state == normalized) return;
    state = normalized;
  }

  void clear() {
    if (state.isEmpty) return;
    state = '';
  }
}

final searchQueryProvider = NotifierProvider<SearchQueryNotifier, String>(
  SearchQueryNotifier.new,
);

/// Currently active channel ID being played (updated by the player controller).
class ActiveChannelIdNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setChannelId(String? id) {
    state = id;
  }
}

final activeChannelIdProvider =
    NotifierProvider<ActiveChannelIdNotifier, String?>(
      ActiveChannelIdNotifier.new,
    );

/// Derived filtered channel list using precomputed lowercase searchKeys.
final filteredChannelsProvider = Provider<List<Channel>>((ref) {
  final playlist = ref.watch(playlistProvider).asData?.value;
  if (playlist == null) return const [];

  final selectedGroup = ref.watch(selectedGroupProvider);
  final query = ref.watch(searchQueryProvider).toLowerCase();

  final channels = playlist.channels;
  final searchKeys = playlist.searchKeys;

  if (selectedGroup == null && query.isEmpty) {
    return channels;
  }

  final filtered = <Channel>[];
  for (var i = 0; i < channels.length; i++) {
    final channel = channels[i];
    if (selectedGroup != null && channel.group != selectedGroup) continue;
    if (query.isNotEmpty && !searchKeys[i].contains(query)) continue;
    filtered.add(channel);
  }
  return filtered;
});

final favoriteChannelsProvider = Provider<List<Channel>>((ref) {
  final playlist = ref.watch(playlistProvider).asData?.value;
  if (playlist == null) return const [];
  final favoriteIds = ref.watch(favoritesProvider);
  if (favoriteIds.isEmpty) return const [];

  return [
    for (final channel in playlist.channels)
      if (favoriteIds.contains(channel.id)) channel,
  ];
});

final recentChannelsProvider = Provider<List<Channel>>((ref) {
  final playlist = ref.watch(playlistProvider).asData?.value;
  if (playlist == null) return const [];
  final recentIds = ref.watch(recentsProvider);
  if (recentIds.isEmpty) return const [];

  final out = <Channel>[];
  for (final id in recentIds) {
    final ch = playlist.byId[id];
    if (ch != null) {
      out.add(ch);
      if (out.length == 10) break;
    }
  }
  return out;
});
