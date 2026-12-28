import 'package:flutter/material.dart';

import '../../constants/app_motion.dart';

/// US-060: a calm entrance: the child fades in while rising [offset] pixels,
/// over [duration]. [delay] staggers several pieces. It only plays the
/// first time the widget is built, never makes anything wait to be tapped,
/// and shows the final state at once when the phone asks for fewer animations.
class Entrance extends StatelessWidget {
  final Widget child;
  final Duration delay;
  final double offset;
  final Duration duration;

  const Entrance({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.offset = 16,
    this.duration = AppMotion.slow,
  });

  @override
  Widget build(BuildContext context) {
    if (AppMotion.reduced(context)) return child;
    final total = duration + delay;
    // The delay is the first part of one tween, so there is no timer to cancel.
    final start = delay.inMicroseconds / total.inMicroseconds;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      child: child,
      builder: (context, t, child) {
        final v = AppMotion.enter.transform(((t - start) / (1 - start)).clamp(0.0, 1.0));
        return Opacity(
          opacity: v,
          child: Transform.translate(offset: Offset(0, offset * (1 - v)), child: child),
        );
      },
    );
  }
}
