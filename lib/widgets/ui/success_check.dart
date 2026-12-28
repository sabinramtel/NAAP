import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_motion.dart';

/// US-060: a success tick for finished scans. The circle fills in, then the
/// tick draws itself, over AppMotion.slow, once when it first appears. With
/// fewer animations asked for it is simply there. One CustomPaint in a
/// RepaintBoundary, so only the tick repaints while it draws.
class SuccessCheck extends StatelessWidget {
  final double size;

  /// What a screen reader says, e.g. "Done".
  final String? semanticLabel;

  const SuccessCheck({super.key, this.size = 72, this.semanticLabel});

  @override
  Widget build(BuildContext context) {
    final color = AppColors.success;
    Widget paint(double t) => CustomPaint(size: Size.square(size), painter: _CheckPainter(t, color));
    return Semantics(
      label: semanticLabel,
      excludeSemantics: semanticLabel == null,
      child: RepaintBoundary(
        child: AppMotion.reduced(context)
            ? paint(1)
            : TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: AppMotion.slow,
                curve: AppMotion.enter,
                builder: (context, t, _) => paint(t),
              ),
      ),
    );
  }
}

class _CheckPainter extends CustomPainter {
  /// 0 to 1: the first half grows the circle, the second half draws the tick.
  final double t;
  final Color color;

  _CheckPainter(this.t, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final grow = (t * 2).clamp(0.0, 1.0);
    canvas.drawCircle(c, r * grow, Paint()..color = color.withValues(alpha: 0.15));
    canvas.drawCircle(
      c,
      r * grow - 1,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.shortestSide * 0.06,
    );
    final draw = ((t - 0.5) * 2).clamp(0.0, 1.0);
    if (draw == 0) return;
    // The tick as one path, drawn up to [draw] of its length.
    final tick = Path()
      ..moveTo(size.width * 0.29, size.height * 0.52)
      ..lineTo(size.width * 0.44, size.height * 0.66)
      ..lineTo(size.width * 0.72, size.height * 0.37);
    final metric = tick.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * draw),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.shortestSide * 0.09
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_CheckPainter old) => old.t != t || old.color != color;
}
