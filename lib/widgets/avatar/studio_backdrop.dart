import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../services/theme_controller.dart';

/// The soft studio the avatar stands in: brighter behind the body and
/// darker towards the corners, in light and dark mode.
class StudioBackdrop extends StatelessWidget {
  final Widget child;

  const StudioBackdrop({super.key, required this.child});

  static List<Color> colours(bool dark) => dark
      ? const [Color(0xFF4A5A78), Color(0xFF2A3750), Color(0xFF141D30)]
      : const [Color(0xFFFAFBFE), Color(0xFFECF0F7), Color(0xFFDEE4F0)];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, -0.16),
              radius: 1.1,
              colors: colours(ThemeController.instance.isDark),
              stops: const [0, 0.5, 1],
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Two soft ovals under the feet: a wide faint one and a small dark one.
/// [perCm] is pixels per cm on a 170 cm body.
void paintFloorShadow(Canvas canvas, Offset feet, double perCm, {required bool dark}) {
  final strength = dark ? 1.9 : 1.0;
  for (final (rx, ry, alpha) in const [(30.0, 5.5, 0.20), (19.0, 3.0, 0.28)]) {
    // A bell curve, drawn out to 1.6 times its radius where it reaches zero.
    const reach = 1.6;
    final stops = [for (var i = 0; i <= 8; i++) i / 8];
    final shader = RadialGradient(
      colors: [
        for (final s in stops)
          Colors.black.withValues(
              alpha: s == 1 ? 0 : math.min(1, alpha * strength) * math.exp(-2.2 * s * s * reach * reach)),
      ],
      stops: stops,
    ).createShader(Rect.fromCircle(center: Offset.zero, radius: 1));
    canvas
      ..save()
      ..translate(feet.dx, feet.dy)
      ..scale(rx * perCm * reach, ry * perCm * reach)
      ..drawCircle(Offset.zero, 1, Paint()..shader = shader)
      ..restore();
  }
}
