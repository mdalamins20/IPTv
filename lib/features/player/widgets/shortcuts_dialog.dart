import 'package:flutter/material.dart';

import '../../../core/strings.dart';
import '../../../core/theme/tokens.dart';

const _kShortcutsList = <({String keyLabel, String action})>[
  (keyLabel: 'Space', action: 'Play / Pause'),
  (keyLabel: 'F', action: 'Toggle fullscreen'),
  (keyLabel: 'P', action: 'Toggle Picture-in-Picture'),
  (keyLabel: 'A', action: 'Cycle aspect ratio'),
  (keyLabel: 'R', action: 'Open channel remote'),
  (keyLabel: 'C', action: 'Toggle channel list'),
  (keyLabel: 'S', action: 'Subtitles'),
  (keyLabel: 'Q', action: 'Video quality & brightness'),
  (keyLabel: '↑ / ↓', action: 'Previous / Next channel'),
  (keyLabel: '← / →', action: 'Volume down / up'),
  (keyLabel: 'M', action: 'Mute / Unmute'),
  (keyLabel: '0 – 9', action: 'Jump to channel number'),
  (keyLabel: 'Ctrl + K', action: 'Focus channel search'),
  (keyLabel: 'Esc', action: 'Exit fullscreen / PiP / back'),
];

Future<void> showKeyboardShortcutsDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final s = Theme.of(dialogContext).colorScheme;
      final t = Theme.of(dialogContext).textTheme;
      return AlertDialog(
        title: const Text(AppStrings.keyboardShortcuts),
        content: SizedBox(
          width: 360,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final item in _kShortcutsList)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: Spacing.xs),
                    child: Row(
                      children: [
                        Expanded(child: Text(item.action, style: t.bodyMedium)),
                        const SizedBox(width: Spacing.md),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: s.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(Spacing.xs + 2),
                            border: Border.all(color: s.outlineVariant),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: Spacing.sm,
                              vertical: Spacing.xs,
                            ),
                            child: Text(item.keyLabel, style: t.labelMedium),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text(AppStrings.close),
          ),
        ],
      );
    },
  );
}
