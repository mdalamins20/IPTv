class Channel {
  const Channel({
    required this.id,
    required this.number,
    required this.name,
    required this.url,
    this.logo,
    this.group = 'Other',
    this.headers = const {},
    this.searchKey = '',
  });

  final String id;
  final int number;
  final String name;
  final String url;
  final String? logo;
  final String group;
  final Map<String, String> headers;
  final String searchKey;

  Channel copyWith({
    String? id,
    int? number,
    String? name,
    String? url,
    String? logo,
    String? group,
    Map<String, String>? headers,
    String? searchKey,
  }) {
    return Channel(
      id: id ?? this.id,
      number: number ?? this.number,
      name: name ?? this.name,
      url: url ?? this.url,
      logo: logo ?? this.logo,
      group: group ?? this.group,
      headers: headers ?? this.headers,
      searchKey: searchKey ?? this.searchKey,
    );
  }
}

class ChannelGroup {
  const ChannelGroup({required this.name, required this.count});

  final String name;
  final int count;
}

class PlaylistData {
  const PlaylistData({
    required this.channels,
    required this.groups,
    required this.byId,
    required this.byNumber,
    required this.searchKeys,
  });

  factory PlaylistData.fromChannels(List<Channel> channels) {
    final groupCounts = <String, int>{};
    final byId = <String, Channel>{};
    final byNumber = <int, Channel>{};
    final searchKeys = List<String>.filled(
      channels.length,
      '',
      growable: false,
    );

    for (var i = 0; i < channels.length; i++) {
      final channel = channels[i];
      groupCounts[channel.group] = (groupCounts[channel.group] ?? 0) + 1;
      byId[channel.id] = channel;
      byNumber.putIfAbsent(channel.number, () => channel);
      searchKeys[i] = channel.searchKey.isNotEmpty
          ? channel.searchKey
          : '${channel.name.toLowerCase()} ${channel.group.toLowerCase()} ${channel.number}';
    }

    final groups = [
      for (final entry in groupCounts.entries)
        ChannelGroup(name: entry.key, count: entry.value),
    ];

    return PlaylistData(
      channels: List<Channel>.unmodifiable(channels),
      groups: List<ChannelGroup>.unmodifiable(groups),
      byId: Map<String, Channel>.unmodifiable(byId),
      byNumber: Map<int, Channel>.unmodifiable(byNumber),
      searchKeys: List<String>.unmodifiable(searchKeys),
    );
  }

  static const empty = PlaylistData(
    channels: [],
    groups: [],
    byId: {},
    byNumber: {},
    searchKeys: [],
  );

  final List<Channel> channels;
  final List<ChannelGroup> groups;
  final Map<String, Channel> byId;
  final Map<int, Channel> byNumber;
  final List<String> searchKeys;
}
