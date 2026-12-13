import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _kFavoritesKey = 'iptv_favorites';
const _kRecentsKey = 'iptv_recents';
const _kThemeModeKey = 'iptv_theme_mode';
const _kLastSyncKey = 'iptv_last_sync_ms';
const kMaxRecents = 20;

class PrefsRepository {
  const PrefsRepository(this._prefs);

  final SharedPreferences? _prefs;

  Set<String> readFavorites() {
    final list = _prefs?.getStringList(_kFavoritesKey);
    if (list == null) return <String>{};
    return Set<String>.from(list);
  }

  Future<void> writeFavorites(Set<String> ids) async {
    await _prefs?.setStringList(_kFavoritesKey, ids.toList(growable: false));
  }

  List<String> readRecents() {
    final list = _prefs?.getStringList(_kRecentsKey);
    if (list == null) return const [];
    return List<String>.unmodifiable(list.take(kMaxRecents));
  }

  Future<void> writeRecents(List<String> ids) async {
    await _prefs?.setStringList(
      _kRecentsKey,
      ids.take(kMaxRecents).toList(growable: false),
    );
  }

  ThemeMode readThemeMode() {
    final raw = _prefs?.getString(_kThemeModeKey);
    return switch (raw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> writeThemeMode(ThemeMode mode) async {
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await _prefs?.setString(_kThemeModeKey, value);
  }

  DateTime? readLastSync() {
    final ms = _prefs?.getInt(_kLastSyncKey);
    if (ms == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(ms);
  }

  Future<void> writeLastSync(DateTime time) async {
    await _prefs?.setInt(_kLastSyncKey, time.millisecondsSinceEpoch);
  }
}

final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);

final prefsRepositoryProvider = Provider<PrefsRepository>((ref) {
  return PrefsRepository(ref.watch(sharedPreferencesProvider));
});

class FavoritesNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    return ref.watch(prefsRepositoryProvider).readFavorites();
  }

  void toggle(String channelId) {
    final next = Set<String>.from(state);
    if (!next.remove(channelId)) {
      next.add(channelId);
    }
    state = Set<String>.unmodifiable(next);
    ref.read(prefsRepositoryProvider).writeFavorites(state);
  }

  void clear() {
    if (state.isEmpty) return;
    state = const <String>{};
    ref.read(prefsRepositoryProvider).writeFavorites(state);
  }
}

final favoritesProvider = NotifierProvider<FavoritesNotifier, Set<String>>(
  FavoritesNotifier.new,
);

class RecentsNotifier extends Notifier<List<String>> {
  @override
  List<String> build() {
    return ref.watch(prefsRepositoryProvider).readRecents();
  }

  void record(String channelId) {
    final next = <String>[
      channelId,
      for (final id in state)
        if (id != channelId) id,
    ];
    final capped = next.length > kMaxRecents
        ? next.sublist(0, kMaxRecents)
        : next;
    state = List<String>.unmodifiable(capped);
    ref.read(prefsRepositoryProvider).writeRecents(state);
  }

  void clear() {
    if (state.isEmpty) return;
    state = const <String>[];
    ref.read(prefsRepositoryProvider).writeRecents(state);
  }
}

final recentsProvider = NotifierProvider<RecentsNotifier, List<String>>(
  RecentsNotifier.new,
);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    return ref.watch(prefsRepositoryProvider).readThemeMode();
  }

  void setThemeMode(ThemeMode mode) {
    if (state == mode) return;
    state = mode;
    ref.read(prefsRepositoryProvider).writeThemeMode(mode);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

class LastPlaylistSyncNotifier extends Notifier<DateTime?> {
  @override
  DateTime? build() {
    return ref.watch(prefsRepositoryProvider).readLastSync();
  }

  void setSyncedNow() {
    final now = DateTime.now();
    state = now;
    ref.read(prefsRepositoryProvider).writeLastSync(now);
  }
}

final lastPlaylistSyncProvider =
    NotifierProvider<LastPlaylistSyncNotifier, DateTime?>(
      LastPlaylistSyncNotifier.new,
    );
