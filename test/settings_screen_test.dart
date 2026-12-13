import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iptv/core/strings.dart';
import 'package:iptv/core/theme/app_theme.dart';
import 'package:iptv/core/theme/tokens.dart';
import 'package:iptv/data/prefs_repository.dart';
import 'package:iptv/features/settings/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'SettingsScreen toggles theme, clears data, shows disclaimer, and has no login UI',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'iptv_favorites': ['ch-1', 'ch-2'],
        'iptv_recents': ['ch-1'],
        'iptv_theme_mode': 'system',
      });
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: buildTheme(lightScheme),
            darkTheme: buildTheme(darkScheme),
            home: const Scaffold(body: SettingsScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Developer profile card appears at top of Settings.
      expect(find.text(AppStrings.developerName), findsOneWidget);
      expect(find.text(AppStrings.developerRole), findsOneWidget);

      // Switch theme to Dark.
      await tester.scrollUntilVisible(find.text(AppStrings.themeDark), 200);
      await tester.tap(find.text(AppStrings.themeDark));
      await tester.pumpAndSettle();
      expect(PrefsRepository(prefs).readThemeMode(), ThemeMode.dark);

      // Clear favorites with confirmation.
      await tester.scrollUntilVisible(
        find.text(AppStrings.clearFavorites),
        200,
      );
      await tester.tap(find.text(AppStrings.clearFavorites));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.clear));
      await tester.pumpAndSettle();
      expect(PrefsRepository(prefs).readFavorites(), isEmpty);
      expect(find.text(AppStrings.favoritesCleared), findsOneWidget);

      // Clear recents with confirmation.
      await tester.scrollUntilVisible(find.text(AppStrings.clearRecents), 200);
      await tester.tap(find.text(AppStrings.clearRecents));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.clear));
      await tester.pumpAndSettle();
      expect(PrefsRepository(prefs).readRecents(), isEmpty);

      // Scroll to disclaimer and verify no login/account copy exists.
      await tester.scrollUntilVisible(find.text(AppStrings.disclaimer), 200);
      expect(find.text(AppStrings.disclaimerBody), findsOneWidget);
      expect(find.textContaining('Sign in'), findsNothing);
      expect(find.textContaining('Login'), findsNothing);
      expect(find.textContaining('Account'), findsNothing);
    },
  );
}
