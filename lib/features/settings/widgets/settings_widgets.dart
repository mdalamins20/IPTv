import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';
import '../../../core/widgets/focus_ring.dart';

class SettingsSectionHeading extends StatelessWidget {
  const SettingsSectionHeading({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(title, style: Theme.of(context).textTheme.titleMedium);
  }
}

class SettingsPanel extends StatelessWidget {
  const SettingsPanel({super.key, required this.child});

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

class SettingsRow extends StatefulWidget {
  const SettingsRow({
    super.key,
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
  State<SettingsRow> createState() => _SettingsRowState();
}

class _SettingsRowState extends State<SettingsRow> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final interactive = widget.onTap != null && widget.enabled;
    final titleColor = interactive || widget.onTap == null
        ? s.onSurface
        : s.onSurfaceVariant;

    return FocusRing(
      focused: _focused,
      radius: Radii.card,
      child: InkWell(
        onTap: interactive ? widget.onTap : null,
        onFocusChange: (v) {
          if (_focused != v) setState(() => _focused = v);
        },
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
                        widget.title,
                        style: t.bodyMedium?.copyWith(color: titleColor),
                      ),
                      if (widget.subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(widget.subtitle!, style: t.bodySmall),
                      ],
                    ],
                  ),
                ),
                if (widget.trailingText != null) ...[
                  const SizedBox(width: Spacing.md),
                  Text(widget.trailingText!, style: t.labelMedium),
                ],
                if (widget.showChevron) ...[
                  const SizedBox(width: Spacing.sm),
                  Icon(
                    Icons.chevron_right,
                    size: 20,
                    color: s.onSurfaceVariant,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
