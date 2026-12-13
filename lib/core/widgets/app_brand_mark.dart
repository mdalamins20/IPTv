import 'package:flutter/material.dart';

import '../strings.dart';
import '../theme/tokens.dart';

class AppBrandMark extends StatelessWidget {
  const AppBrandMark({super.key, this.iconSize = 28, this.vertical = false});

  final double iconSize;
  final bool vertical;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;

    final icon = ClipRRect(
      borderRadius: BorderRadius.circular(Spacing.sm),
      child: Image.asset(
        'assets/icon/app_icon.png',
        width: iconSize,
        height: iconSize,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) =>
            Icon(Icons.live_tv_rounded, size: iconSize, color: s.primary),
      ),
    );

    if (vertical) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          const SizedBox(height: Spacing.xs),
          Text(AppStrings.appName, style: t.titleMedium),
        ],
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        icon,
        const SizedBox(width: Spacing.sm),
        Text(AppStrings.appName, style: t.titleLarge),
      ],
    );
  }
}
