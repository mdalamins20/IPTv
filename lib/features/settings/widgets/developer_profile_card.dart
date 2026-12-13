import 'package:flutter/material.dart';

import '../../../core/strings.dart';
import '../../../core/theme/tokens.dart';
import 'settings_widgets.dart';

class DeveloperProfileCard extends StatelessWidget {
  const DeveloperProfileCard({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;

    return SettingsPanel(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              // Rich themed cover banner behind the circular avatar.
              SizedBox(
                height: 92,
                width: double.infinity,
                child: ClipRect(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: s.primary.withValues(alpha: 0.12),
                      border: Border(
                        bottom: BorderSide(
                          color: s.primary.withValues(alpha: 0.22),
                        ),
                      ),
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          left: -26,
                          top: -32,
                          child: _CoverRing(
                            size: 112,
                            color: s.primary.withValues(alpha: 0.14),
                          ),
                        ),
                        Positioned(
                          right: -18,
                          bottom: -36,
                          child: _CoverRing(
                            size: 120,
                            color: s.primary.withValues(alpha: 0.12),
                          ),
                        ),
                        Positioned(
                          left: Spacing.xl,
                          top: Spacing.lg,
                          child: Icon(
                            Icons.code_rounded,
                            size: 26,
                            color: s.primary.withValues(alpha: 0.22),
                          ),
                        ),
                        Positioned(
                          right: Spacing.xl,
                          top: Spacing.lg,
                          child: Icon(
                            Icons.live_tv_rounded,
                            size: 26,
                            color: s.primary.withValues(alpha: 0.22),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 34),
                child: Container(
                  width: 118,
                  height: 118,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: s.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: s.primary, width: 2.5),
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      'assets/images/developer.jpg',
                      fit: BoxFit.cover,
                      cacheWidth: 320,
                      cacheHeight: 320,
                      errorBuilder: (_, _, _) => ColoredBox(
                        color: s.surfaceContainerHigh,
                        child: Icon(
                          Icons.person_rounded,
                          size: 48,
                          color: s.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: Spacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Spacing.lg),
            child: Text(
              AppStrings.developerName,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.titleLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: Spacing.xs + 2),
          DecoratedBox(
            decoration: BoxDecoration(
              color: s.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(Radii.chip),
              border: Border.all(color: s.primary.withValues(alpha: 0.35)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Spacing.md,
                vertical: Spacing.xs,
              ),
              child: Text(
                AppStrings.developerRole,
                style: t.labelMedium?.copyWith(color: s.primary),
              ),
            ),
          ),
          const SizedBox(height: Spacing.xl),
        ],
      ),
    );
  }
}

class _CoverRing extends StatelessWidget {
  const _CoverRing({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 14),
      ),
    );
  }
}
