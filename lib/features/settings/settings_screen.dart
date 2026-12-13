import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/update_banner.dart';
import '../../data/app_version.dart';
import '../../data/playlist_repository.dart';
import '../../data/prefs_repository.dart';
import '../../data/update_repository.dart';
import 'widgets/settings_widgets.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _confirmAndClear({
    required BuildContext context,
    required String title,
    required String body,
    required String snackMessage,
    required VoidCallback onConfirm,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text(AppStrings.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text(AppStrings.clear),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      onConfirm();
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(snackMessage)));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final favoriteCount = ref.watch(favoritesProvider.select((s) => s.length));
    final recentCount = ref.watch(recentsProvider.select((s) => s.length));
    final isSyncing = ref.watch(playlistSyncingProvider);
    final lastSync = ref.watch(lastPlaylistSyncProvider);
    final updateState = ref.watch(updateCheckProvider);
    final t = Theme.of(context).textTheme;

    return FocusTraversalGroup(
      policy: ReadingOrderTraversalPolicy(),
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(Spacing.lg),
            children: [
              Text(AppStrings.navSettings, style: t.titleLarge),
              const SizedBox(height: Spacing.xl),
              const SettingsSectionHeading(title: AppStrings.appearance),
              const SizedBox(height: Spacing.sm),
              SettingsPanel(
                child: Padding(
                  padding: const EdgeInsets.all(Spacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(AppStrings.theme, style: t.bodyMedium),
                      const SizedBox(height: Spacing.md),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<ThemeMode>(
                          segments: const [
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.system,
                              label: Text(AppStrings.themeSystem),
                            ),
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.light,
                              label: Text(AppStrings.themeLight),
                            ),
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.dark,
                              label: Text(AppStrings.themeDark),
                            ),
                          ],
                          selected: {themeMode},
                          onSelectionChanged: (selection) {
                            ref
                                .read(themeModeProvider.notifier)
                                .setThemeMode(selection.first);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: Spacing.xl),
              const SettingsSectionHeading(title: AppStrings.dataSection),
              const SizedBox(height: Spacing.sm),
              SettingsPanel(
                child: Column(
                  children: [
                    SettingsRow(
                      title: AppStrings.refreshPlaylist,
                      subtitle: AppStrings.refreshPlaylistSubtitle,
                      trailingText: isSyncing
                          ? AppStrings.refreshingPlaylist
                          : AppStrings.lastUpdatedLabel(lastSync),
                      enabled: !isSyncing,
                      onTap: () async {
                        final ok = await ref
                            .read(playlistProvider.notifier)
                            .refreshLive();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                content: Text(
                                  ok
                                      ? AppStrings.playlistUpdated
                                      : AppStrings.playlistUpdateFailed,
                                ),
                              ),
                            );
                        }
                      },
                    ),
                    const Divider(),
                    SettingsRow(
                      title: AppStrings.clearFavorites,
                      subtitle: AppStrings.clearFavoritesSubtitle,
                      trailingText: '$favoriteCount',
                      enabled: favoriteCount > 0,
                      onTap: () => _confirmAndClear(
                        context: context,
                        title: AppStrings.confirmClearFavoritesTitle,
                        body: AppStrings.confirmClearFavoritesBody,
                        snackMessage: AppStrings.favoritesCleared,
                        onConfirm: () =>
                            ref.read(favoritesProvider.notifier).clear(),
                      ),
                    ),
                    const Divider(),
                    SettingsRow(
                      title: AppStrings.clearRecents,
                      subtitle: AppStrings.clearRecentsSubtitle,
                      trailingText: '$recentCount',
                      enabled: recentCount > 0,
                      onTap: () => _confirmAndClear(
                        context: context,
                        title: AppStrings.confirmClearRecentsTitle,
                        body: AppStrings.confirmClearRecentsBody,
                        snackMessage: AppStrings.recentsCleared,
                        onConfirm: () =>
                            ref.read(recentsProvider.notifier).clear(),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Spacing.xl),
              const SettingsSectionHeading(title: AppStrings.about),
              const SizedBox(height: Spacing.sm),
              SettingsPanel(
                child: Column(
                  children: [
                    const SettingsRow(
                      title: AppStrings.version,
                      trailingText: kCurrentAppVersion,
                    ),
                    const Divider(),
                    SettingsRow(
                      title: AppStrings.checkForUpdates,
                      subtitle: AppStrings.checkForUpdatesSubtitle,
                      trailingText: updateState.checking
                          ? AppStrings.checkingUpdates
                          : (updateState.available != null
                                ? updateState.available!.version.raw
                                : (updateState.checkedOnce
                                      ? AppStrings.upToDate
                                      : null)),
                      enabled: !updateState.checking,
                      showChevron: updateState.available != null,
                      onTap: () async {
                        final release = await ref
                            .read(updateCheckProvider.notifier)
                            .checkNow();
                        if (!context.mounted) return;
                        if (release != null) {
                          await showUpdateDialog(context, release);
                        } else {
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              const SnackBar(
                                content: Text(AppStrings.upToDate),
                              ),
                            );
                        }
                      },
                    ),
                    const Divider(),
                    const SettingsRow(
                      title: AppStrings.license,
                      trailingText: AppStrings.mitLicense,
                    ),
                    const Divider(),
                    SettingsRow(
                      title: AppStrings.openSourceLicenses,
                      subtitle: AppStrings.openSourceLicensesSubtitle,
                      showChevron: true,
                      onTap: () => showLicensePage(
                        context: context,
                        applicationName: AppStrings.appName,
                        applicationVersion: kCurrentAppVersion,
                      ),
                    ),
                    const Divider(),
                    Padding(
                      padding: const EdgeInsets.all(Spacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(AppStrings.disclaimer, style: t.bodyMedium),
                          const SizedBox(height: Spacing.sm),
                          Text(AppStrings.disclaimerBody, style: t.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Spacing.xxl),
            ],
          ),
        ),
      ),
    );
  }
}
