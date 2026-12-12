import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Card-shaped loading placeholders sharing a single shimmer controller.
class ChannelSkeletonGrid extends StatefulWidget {
  const ChannelSkeletonGrid({super.key, this.itemCount = 12});

  final int itemCount;

  @override
  State<ChannelSkeletonGrid> createState() => _ChannelSkeletonGridState();
}

class _ChannelSkeletonGridState extends State<ChannelSkeletonGrid>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Motion.shimmerSweep,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = disableAnimations
            ? 0.0
            : Curves.easeInOut.transform(_controller.value);
        final pulseColor = Color.lerp(
          s.surfaceContainerHigh,
          s.outlineVariant,
          t,
        )!;

        return CustomScrollView(
          physics: const NeverScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.all(Spacing.lg),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 200,
                  mainAxisSpacing: Spacing.md,
                  crossAxisSpacing: Spacing.md,
                  childAspectRatio: 1.15,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) => _SkeletonCard(
                    surfaceColor: s.surface,
                    borderColor: s.outlineVariant,
                    pulseColor: pulseColor,
                  ),
                  childCount: widget.itemCount,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard({
    required this.surfaceColor,
    required this.borderColor,
    required this.pulseColor,
  });

  final Color surfaceColor;
  final Color borderColor;
  final Color pulseColor;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: borderColor),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Radii.card - 1),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ColoredBox(
                color: pulseColor,
                child: const SizedBox.expand(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Spacing.md,
                Spacing.sm,
                Spacing.md,
                10,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 14,
                    width: 110,
                    decoration: BoxDecoration(
                      color: pulseColor,
                      borderRadius: BorderRadius.circular(Spacing.xs),
                    ),
                  ),
                  const SizedBox(height: Spacing.xs + 2),
                  Container(
                    height: 12,
                    width: 68,
                    decoration: BoxDecoration(
                      color: pulseColor,
                      borderRadius: BorderRadius.circular(Spacing.xs),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
