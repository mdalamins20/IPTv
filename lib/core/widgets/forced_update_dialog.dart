import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/platform_bridge.dart';
import '../../data/update_repository.dart';
import '../strings.dart';
import '../theme/tokens.dart';

/// Root gate that blocks app usage with a mandatory update dialog whenever a
/// newer GitHub Release is detected. Closing the dialog exits the app.
class ForcedUpdateGate extends ConsumerWidget {
  const ForcedUpdateGate({super.key, required this.child, this.onCloseApp});

  final Widget child;
  final VoidCallback? onCloseApp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final updateState = ref.watch(updateCheckProvider);
    final release = updateState.available;

    if (release == null) return child;

    return PopScope(
      canPop: false,
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(child: child),
          const ModalBarrier(dismissible: false, color: InkColors.playerScrim),
          Center(
            child: _MandatoryUpdateCard(
              state: updateState,
              release: release,
              onClose: onCloseApp ?? exitApplication,
              onUpdate: () =>
                  ref.read(updateCheckProvider.notifier).startUpdate(),
            ),
          ),
        ],
      ),
    );
  }
}

class _MandatoryUpdateCard extends StatelessWidget {
  const _MandatoryUpdateCard({
    required this.state,
    required this.release,
    required this.onClose,
    required this.onUpdate,
  });

  final UpdateCheckState state;
  final UpdateRelease release;
  final VoidCallback onClose;
  final VoidCallback onUpdate;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final notes = release.notes.isNotEmpty
        ? release.notes
        : AppStrings.updateAvailableBody;
    final busy =
        state.phase == UpdatePhase.downloading ||
        state.phase == UpdatePhase.installing;
    final progress = state.progress;

    final primaryLabel = switch (state.phase) {
      UpdatePhase.downloading => AppStrings.downloadingUpdate,
      UpdatePhase.installing => AppStrings.installingUpdate,
      UpdatePhase.permissionRequired => AppStrings.installNow,
      UpdatePhase.error => AppStrings.retry,
      UpdatePhase.idle => AppStrings.updateNow,
    };

    return Padding(
      padding: const EdgeInsets.all(Spacing.lg),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440, maxHeight: 540),
        child: Material(
          color: s.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.card),
            side: BorderSide(color: s.primary, width: 1.5),
          ),
          child: Padding(
            padding: const EdgeInsets.all(Spacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.system_update_alt, size: 22, color: s.primary),
                    const SizedBox(width: Spacing.md),
                    Expanded(
                      child: Text(
                        AppStrings.updateRequiredTitle(release.version.raw),
                        style: t.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Spacing.lg),
                Text(AppStrings.whatsNew, style: t.labelLarge),
                const SizedBox(height: Spacing.sm),
                Flexible(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: s.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(Radii.card),
                      border: Border.all(color: s.outlineVariant),
                    ),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(Spacing.md),
                      child: Text(notes, style: t.bodyMedium),
                    ),
                  ),
                ),
                if (state.phase == UpdatePhase.downloading &&
                    progress != null) ...[
                  const SizedBox(height: Spacing.lg),
                  LinearProgressIndicator(
                    value: progress.fraction,
                    minHeight: 4,
                    color: s.primary,
                    backgroundColor: s.surfaceContainerHigh,
                  ),
                  const SizedBox(height: Spacing.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        progress.totalBytes > 0
                            ? '${AppStrings.formatMegabytes(progress.receivedBytes)} / ${AppStrings.formatMegabytes(progress.totalBytes)}'
                            : AppStrings.formatMegabytes(
                                progress.receivedBytes,
                              ),
                        style: t.labelMedium,
                      ),
                      if (progress.fraction != null)
                        Text(
                          '${(progress.fraction! * 100).round()}%',
                          style: t.labelMedium,
                        ),
                    ],
                  ),
                ],
                if (state.phase == UpdatePhase.installing) ...[
                  const SizedBox(height: Spacing.lg),
                  LinearProgressIndicator(
                    minHeight: 4,
                    color: s.primary,
                    backgroundColor: s.surfaceContainerHigh,
                  ),
                  const SizedBox(height: Spacing.sm),
                  Text(AppStrings.updateRestartHint, style: t.bodySmall),
                ],
                if (state.phase == UpdatePhase.permissionRequired) ...[
                  const SizedBox(height: Spacing.md),
                  Text(AppStrings.installPermissionHint, style: t.bodySmall),
                ],
                if (state.phase == UpdatePhase.error) ...[
                  const SizedBox(height: Spacing.md),
                  Text(
                    AppStrings.updateDownloadFailed,
                    style: t.bodySmall?.copyWith(color: s.error),
                  ),
                ],
                const SizedBox(height: Spacing.xl),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: onClose,
                        child: const Text(AppStrings.close),
                      ),
                    ),
                    const SizedBox(width: Spacing.md),
                    Expanded(
                      child: FilledButton(
                        onPressed: busy ? null : onUpdate,
                        child: Text(
                          primaryLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
