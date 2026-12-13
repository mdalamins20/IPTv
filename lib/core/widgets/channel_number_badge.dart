import 'package:flutter/material.dart';

import '../strings.dart';
import '../theme/tokens.dart';

class ChannelNumberBadge extends StatelessWidget {
  const ChannelNumberBadge({
    super.key,
    required this.number,
    this.active = false,
    this.onDarkOverlay = false,
    this.size = 26,
  });

  final int number;
  final bool active;
  final bool onDarkOverlay;
  final double size;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final label = AppStrings.channelNumberLabel(number);
    final isCircle = label.length <= 2;

    final bgColor = active
        ? s.primary
        : (onDarkOverlay
              ? InkColors.playerButtonSurface
              : s.surface.withValues(alpha: 0.94));
    final borderColor = active
        ? s.primary
        : (onDarkOverlay
              ? s.primary.withValues(alpha: 0.65)
              : s.primary.withValues(alpha: 0.40));
    final fgColor = active
        ? s.onPrimary
        : (onDarkOverlay ? InkColors.playerOnOverlay : s.primary);

    final textWidget = Text(
      label,
      maxLines: 1,
      style: t.labelMedium?.copyWith(
        fontSize: label.length >= 3 ? 11 : 12,
        height: 1.0,
        color: fgColor,
        fontWeight: FontWeight.w700,
      ),
    );

    if (isCircle) {
      return Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bgColor,
          shape: BoxShape.circle,
          border: Border.all(color: borderColor, width: 1.2),
        ),
        child: textWidget,
      );
    }

    return Container(
      height: size,
      constraints: BoxConstraints(minWidth: size + 8),
      padding: const EdgeInsets.symmetric(horizontal: Spacing.xs + 3),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(Radii.chip),
        border: Border.all(color: borderColor, width: 1.2),
      ),
      child: textWidget,
    );
  }
}
