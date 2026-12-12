import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';

class DigitJumpOverlay extends StatelessWidget {
  const DigitJumpOverlay({super.key, required this.digits});

  final String digits;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return IgnorePointer(
      child: Center(
        child: AnimatedOpacity(
          opacity: digits.isNotEmpty ? 1.0 : 0.0,
          duration: disableAnimations ? Duration.zero : Motion.fast,
          curve: Motion.curve,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: InkColors.playerScrim,
              borderRadius: BorderRadius.circular(Radii.card),
              border: Border.all(color: s.primary, width: 1.5),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Spacing.xl,
                vertical: Spacing.md,
              ),
              child: Text(
                digits.padLeft(3, '0'),
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontSize: 40,
                  height: 1.2,
                  color: InkColors.playerOnOverlay,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
