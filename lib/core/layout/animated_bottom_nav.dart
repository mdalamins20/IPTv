import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../strings.dart';
import '../theme/tokens.dart';

class _NavItemSpec {
  const _NavItemSpec({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

const _kNavItems = <_NavItemSpec>[
  _NavItemSpec(
    icon: Icons.live_tv_outlined,
    selectedIcon: Icons.live_tv_rounded,
    label: AppStrings.navChannels,
  ),
  _NavItemSpec(
    icon: Icons.favorite_outline_rounded,
    selectedIcon: Icons.favorite_rounded,
    label: AppStrings.navFavorites,
  ),
  _NavItemSpec(
    icon: Icons.settings_outlined,
    selectedIcon: Icons.settings_rounded,
    label: AppStrings.navSettings,
  ),
];

class AnimatedBottomNav extends StatelessWidget {
  const AnimatedBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final slideDuration = disableAnim
        ? Duration.zero
        : const Duration(milliseconds: 280);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Spacing.md,
          Spacing.xs,
          Spacing.md,
          Spacing.sm,
        ),
        child: RepaintBoundary(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: s.surface,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: s.outlineVariant, width: 1.2),
            ),
            child: Padding(
              padding: const EdgeInsets.all(Spacing.xs + 2),
              child: SizedBox(
                height: 58,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final itemWidth = constraints.maxWidth / _kNavItems.length;
                    return Stack(
                      children: [
                        AnimatedPositioned(
                          duration: slideDuration,
                          curve: Curves.easeOutCubic,
                          left: selectedIndex * itemWidth,
                          top: 0,
                          bottom: 0,
                          width: itemWidth,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: s.primary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: s.primary.withValues(alpha: 0.35),
                              ),
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            for (var i = 0; i < _kNavItems.length; i++)
                              Expanded(
                                child: _AnimatedNavTab(
                                  spec: _kNavItems[i],
                                  selected: i == selectedIndex,
                                  disableAnim: disableAnim,
                                  onTap: () {
                                    if (i != selectedIndex) {
                                      HapticFeedback.selectionClick();
                                    }
                                    onSelected(i);
                                  },
                                ),
                              ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AnimatedNavTab extends StatefulWidget {
  const _AnimatedNavTab({
    required this.spec,
    required this.selected,
    required this.disableAnim,
    required this.onTap,
  });

  final _NavItemSpec spec;
  final bool selected;
  final bool disableAnim;
  final VoidCallback onTap;

  @override
  State<_AnimatedNavTab> createState() => _AnimatedNavTabState();
}

class _AnimatedNavTabState extends State<_AnimatedNavTab> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final fast = widget.disableAnim
        ? Duration.zero
        : const Duration(milliseconds: 140);
    final med = widget.disableAnim
        ? Duration.zero
        : const Duration(milliseconds: 240);
    final color = widget.selected ? s.primary : s.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: widget.selected,
      label: widget.spec.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.92 : 1.0,
          duration: fast,
          curve: Curves.easeOutCubic,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Spacing.xs),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedScale(
                    scale: widget.selected ? 1.12 : 1.0,
                    duration: med,
                    curve: Curves.easeOutBack,
                    child: AnimatedSwitcher(
                      duration: med,
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: ScaleTransition(scale: anim, child: child),
                      ),
                      child: Icon(
                        widget.selected
                            ? widget.spec.selectedIcon
                            : widget.spec.icon,
                        key: ValueKey(widget.selected),
                        size: 22,
                        color: color,
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  AnimatedDefaultTextStyle(
                    duration: med,
                    curve: Curves.easeOutCubic,
                    style: (t.labelMedium ?? const TextStyle(fontSize: 12))
                        .copyWith(
                          color: color,
                          fontWeight: widget.selected
                              ? FontWeight.w600
                              : FontWeight.w500,
                          height: 1.1,
                        ),
                    child: Text(
                      widget.spec.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 3),
                  AnimatedContainer(
                    duration: med,
                    curve: Curves.easeOutCubic,
                    width: widget.selected ? 16 : 0,
                    height: 2.5,
                    decoration: BoxDecoration(
                      color: s.primary,
                      borderRadius: BorderRadius.circular(Radii.chip),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
