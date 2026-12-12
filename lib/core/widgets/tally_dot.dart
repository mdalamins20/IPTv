import 'package:flutter/material.dart';

import '../strings.dart';
import '../theme/tokens.dart';

/// 8 px broadcast tally light marking an on-air channel.
class TallyDot extends StatefulWidget {
  const TallyDot({super.key, this.onOverlay = false});

  /// When rendered over dark video canvas, always uses dark-mode tally red.
  final bool onOverlay;

  @override
  State<TallyDot> createState() => _TallyDotState();
}

class _TallyDotState extends State<TallyDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: Motion.tallyPulse);
    _opacity = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.0,
          end: 0.45,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.45,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 50,
      ),
    ]).animate(_controller);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      _controller.stop();
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.onOverlay
        ? Tally.live
        : Tally.of(Theme.of(context).brightness);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    final dot = Semantics(
      label: AppStrings.live,
      child: Container(
        width: 8,
        height: 8,
        margin: const EdgeInsets.only(right: Spacing.sm),
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );

    if (disableAnimations) {
      return dot;
    }

    return FadeTransition(opacity: _opacity, child: dot);
  }
}
