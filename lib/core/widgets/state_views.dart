import 'package:flutter/material.dart';

import '../theme/tokens.dart';

class EmptyStateView extends StatelessWidget {
  const EmptyStateView({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Padding(
          padding: const EdgeInsets.all(Spacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: s.surfaceContainerHigh,
                  shape: BoxShape.circle,
                  border: Border.all(color: s.outlineVariant),
                ),
                child: Icon(icon, color: s.onSurfaceVariant, size: 24),
              ),
              const SizedBox(height: Spacing.lg),
              Text(title, style: t.titleMedium, textAlign: TextAlign.center),
              const SizedBox(height: Spacing.sm),
              Text(body, style: t.bodySmall, textAlign: TextAlign.center),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: Spacing.xl),
                FilledButton(onPressed: onAction, child: Text(actionLabel!)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class ErrorStateView extends StatelessWidget {
  const ErrorStateView({
    super.key,
    required this.title,
    this.detail,
    required this.primaryLabel,
    required this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
    this.onDarkOverlay = false,
  });

  final String title;
  final String? detail;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final bool onDarkOverlay;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final titleColor = onDarkOverlay ? InkColors.playerOnOverlay : s.onSurface;
    final detailColor = onDarkOverlay
        ? InkColors.playerOnOverlayMuted
        : s.onSurfaceVariant;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Padding(
          padding: const EdgeInsets.all(Spacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.tv_off_outlined, size: 36, color: detailColor),
              const SizedBox(height: Spacing.lg),
              Text(
                title,
                style: t.titleMedium?.copyWith(color: titleColor),
                textAlign: TextAlign.center,
              ),
              if (detail != null && detail!.isNotEmpty) ...[
                const SizedBox(height: Spacing.sm),
                Text(
                  detail!,
                  style: t.bodySmall?.copyWith(color: detailColor),
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: Spacing.xl),
              Wrap(
                spacing: Spacing.md,
                runSpacing: Spacing.sm,
                alignment: WrapAlignment.center,
                children: [
                  FilledButton(onPressed: onPrimary, child: Text(primaryLabel)),
                  if (secondaryLabel != null && onSecondary != null)
                    OutlinedButton(
                      onPressed: onSecondary,
                      style: onDarkOverlay
                          ? OutlinedButton.styleFrom(
                              foregroundColor: InkColors.playerOnOverlay,
                              side: BorderSide(
                                color: InkColors.playerOnOverlay.withValues(
                                  alpha: 0.35,
                                ),
                              ),
                            )
                          : null,
                      child: Text(secondaryLabel!),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
