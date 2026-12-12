import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iptv/app.dart';
import 'package:iptv/core/strings.dart';
import 'package:iptv/data/channel.dart';
import 'package:iptv/data/playlist_repository.dart';

class _FakePlaylistRepository extends PlaylistRepository {
  @override
  Future<PlaylistData> load() async {
    return PlaylistData.fromChannels(const [
      Channel(
        id: 'ch-1',
        number: 1,
        name: 'Al Jazeera English',
        url: 'https://example.com/1.m3u8',
        group: 'News',
      ),
    ]);
  }
}

void main() {
  testWidgets('IptvApp opens straight into Channels without login', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          playlistRepositoryProvider.overrideWithValue(
            _FakePlaylistRepository(),
          ),
        ],
        child: const IptvApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.navChannels), findsWidgets);
  });
}
