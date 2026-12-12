import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iptv/data/prefs_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('PrefsRepository & providers', () {
    test('persists favorites toggle and clear', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      expect(container.read(favoritesProvider), isEmpty);

      container.read(favoritesProvider.notifier).toggle('ch-1');
      container.read(favoritesProvider.notifier).toggle('ch-2');
      expect(container.read(favoritesProvider), {'ch-1', 'ch-2'});

      container.read(favoritesProvider.notifier).toggle('ch-1');
      expect(container.read(favoritesProvider), {'ch-2'});

      // Re-reading from prefs verifies persistence.
      expect(PrefsRepository(prefs).readFavorites(), {'ch-2'});

      container.read(favoritesProvider.notifier).clear();
      expect(container.read(favoritesProvider), isEmpty);
      expect(PrefsRepository(prefs).readFavorites(), isEmpty);
    });

    test('orders recents most-recent-first and caps at 20', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      final notifier = container.read(recentsProvider.notifier);
      for (var i = 1; i <= 25; i++) {
        notifier.record('ch-$i');
      }

      final recents = container.read(recentsProvider);
      expect(recents, hasLength(kMaxRecents));
      expect(recents.first, 'ch-25');
      expect(recents.last, 'ch-6');

      // Re-recording an existing channel moves it to the front.
      notifier.record('ch-10');
      expect(container.read(recentsProvider).first, 'ch-10');
      expect(container.read(recentsProvider), hasLength(kMaxRecents));

      notifier.clear();
      expect(container.read(recentsProvider), isEmpty);
    });

    test('persists theme mode', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      expect(container.read(themeModeProvider), ThemeMode.system);
      container.read(themeModeProvider.notifier).setThemeMode(ThemeMode.dark);
      expect(container.read(themeModeProvider), ThemeMode.dark);
      expect(PrefsRepository(prefs).readThemeMode(), ThemeMode.dark);
    });
  });
}
