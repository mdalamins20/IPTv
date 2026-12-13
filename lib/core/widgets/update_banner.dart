import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/update_repository.dart';
import '../strings.dart';
import '../theme/tokens.dart';

Future<void> launchUpdateDownload(UpdateRelease release) async {
  final primary = Uri.tryParse(release.downloadUrl);
  if (primary != null &&
      await launchUrl(primary, mode: LaunchMode.externalApplication)) {
    return;
  }
  final fallback = Uri.tryParse(release.releasePageUrl);
  if (fallback != null) {
    await launchUrl(fallback, mode: LaunchMode.externalApplication);
  }
}

Future<void> showUpdateDialog(BuildContext context, UpdateRelease release) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final t = Theme.of(dialogContext).textTheme;
      return AlertDialog(
        title: Text(AppStrings.updateAvailableTitle(release.version.raw)),
        content: SingleChildScrollView(
          child: Text(
            release.notes.isNotEmpty
                ? release.notes
                : AppStrings.updateAvailableBody,
            style: t.bodyMedium,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text(AppStrings.later),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              launchUpdateDownload(release);
            },
            child: const Text(AppStrings.downloadUpdate),
          ),
        ],
      );
    },
  );
}

class UpdateBanner extends ConsumerWidget {
  const UpdateBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(updateCheckProvider);
    final release = state.available;
    if (!state.showBanner || release == null) {
      return const SizedBox.shrink();
    }

    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Spacing.lg,
        Spacing.sm,
        Spacing.lg,
        Spacing.xs,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: s.surface,
          borderRadius: BorderRadius.circular(Radii.card),
          border: Border.all(color: s.primary),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Spacing.md,
            vertical: Spacing.sm,
          ),
          child: Row(
            children: [
              Icon(Icons.system_update_alt, size: 20, color: s.primary),
              const SizedBox(width: Spacing.md),
              Expanded(
                child: Text(
                  AppStrings.updateAvailableTitle(release.version.raw),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: t.bodyMedium,
                ),
              ),
              const SizedBox(width: Spacing.sm),
              FilledButton(
                onPressed: () => showUpdateDialog(context, release),
                child: const Text(AppStrings.download),
              ),
              IconButton(
                tooltip: AppStrings.close,
                onPressed: () =>
                    ref.read(updateCheckProvider.notifier).dismissBanner(),
                icon: Icon(Icons.close, size: 18, color: s.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
