import 'package:flutter/material.dart';

/// Draws a 2 px signal focus ring with a 2 px offset when focused.
class FocusRing extends StatelessWidget {
  const FocusRing({
    super.key,
    required this.focused,
    required this.radius,
    required this.child,
  });

  final bool focused;
  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: focused
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(radius + 2),
              border: Border.all(color: s.primary, width: 2),
            )
          : const BoxDecoration(),
      child: Padding(padding: const EdgeInsets.all(2), child: child),
    );
  }
}
