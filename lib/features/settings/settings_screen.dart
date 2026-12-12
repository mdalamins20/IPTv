import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../core/theme/tokens.dart';
import '../../data/prefs_repository.dart';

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
              const _SectionHeading(title: AppStrings.appearance),
              const SizedBox(height: Spacing.sm),
              _SettingsPanel(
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
              const _SectionHeading(title: AppStrings.dataSection),
              const SizedBox(height: Spacing.sm),
              _SettingsPanel(
                child: Column(
                  children: [
                    _SettingsRow(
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
                    _SettingsRow(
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
              const _SectionHeading(title: AppStrings.about),
              const SizedBox(height: Spacing.sm),
              _SettingsPanel(
                child: Column(
                  children: [
                    const _SettingsRow(
                      title: AppStrings.version,
                      trailingText: AppStrings.appVersion,
                    ),
                    const Divider(),
                    const _SettingsRow(
                      title: AppStrings.license,
                      trailingText: AppStrings.mitLicense,
                    ),
                    const Divider(),
                    _SettingsRow(
                      title: AppStrings.openSourceLicenses,
                      subtitle: AppStrings.openSourceLicensesSubtitle,
                      showChevron: true,
                      onTap: () => showLicensePage(
                        context: context,
                        applicationName: AppStrings.appName,
                        applicationVersion: AppStrings.appVersion,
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

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(title, style: Theme.of(context).textTheme.titleMedium);
  }
}

class _SettingsPanel extends StatelessWidget {
  const _SettingsPanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Material(
      color: s.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.card),
        side: BorderSide(color: s.outlineVariant),
      ),
      child: child,
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.title,
    this.subtitle,
    this.trailingText,
    this.showChevron = false,
    this.enabled = true,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final String? trailingText;
  final bool showChevron;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final interactive = onTap != null && enabled;
    final titleColor = interactive || onTap == null
        ? s.onSurface
        : s.onSurfaceVariant;

    return InkWell(
      onTap: interactive ? onTap : null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Spacing.lg,
            vertical: Spacing.md,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: t.bodyMedium?.copyWith(color: titleColor),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(subtitle!, style: t.bodySmall),
                    ],
                  ],
                ),
              ),
              if (trailingText != null) ...[
                const SizedBox(width: Spacing.md),
                Text(trailingText!, style: t.labelMedium),
              ],
              if (showChevron) ...[
                const SizedBox(width: Spacing.sm),
                Icon(Icons.chevron_right, size: 20, color: s.onSurfaceVariant),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
