import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_strings.dart';
import '../../utils/avatar_mesh.dart';
import '../../utils/fit_map.dart';
import '../../utils/try_on.dart';

/// US-079: the fit map's words. Colour is never the only cue: each coloured
/// area has a label beside it naming the area and its fit (AC2), and the
/// legend writes each colour's name next to it (AC3).
String fitWord(AreaFit fit) => switch (fit) {
  AreaFit.tight => AppStrings.fitTight,
  AreaFit.snug => AppStrings.fitSnug,
  AreaFit.good => AppStrings.fitGood,
  AreaFit.loose => AppStrings.fitLoose,
};

/// AC3: a dot of each colour with its word.
class FitMapLegend extends StatelessWidget {
  const FitMapLegend({super.key});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 14,
      runSpacing: 6,
      alignment: WrapAlignment.center,
      children: [
        for (final f in AreaFit.values)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(color: Color(TryOn.fitColour(f)), shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(fitWord(f), style: TextStyle(fontSize: 13, color: AppColors.textPrimary)),
            ],
          ),
      ],
    );
  }
}

/// AC2: a label beside each area of the garment, "Chest · Snug", drawn at
/// the same angle as the avatar so it follows the body as it turns.
class FitMapLabels extends StatelessWidget {
  final AvatarMesh mesh;
  final double yaw;
  final List<AreaResult> areas;

  const FitMapLabels({super.key, required this.mesh, required this.yaw, required this.areas});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: _LabelsPainter(
          mesh: mesh,
          yaw: yaw,
          labels: {for (final a in areas) a.area: (AppStrings.areaFitLabel(AppStrings.measureName(a.area), fitWord(a.fit)), TryOn.fitColour(a.fit))},
          text: AppColors.navy,
          background: AppColors.card,
        ),
      ),
    );
  }
}

class _LabelsPainter extends CustomPainter {
  final AvatarMesh mesh;
  final double yaw;
  final Map<String, (String, int)> labels;
  final Color text;
  final Color background;

  _LabelsPainter({required this.mesh, required this.yaw, required this.labels, required this.text, required this.background});

  @override
  void paint(Canvas canvas, Size size) {
    final proj = AvatarProjector(yaw: yaw, width: size.width, height: size.height, heightCm: mesh.heightCm);
    for (final e in mesh.rings.entries) {
      final label = labels[e.key];
      if (label == null) continue;
      // The point of the ring furthest right on screen: O(points).
      var right = proj.turn(e.value.first);
      for (final p in e.value) {
        final t = proj.turn(p);
        if (t.x > right.x) right = t;
      }
      final (x, y) = proj.screen(right);
      final (words, colour) = label;
      final painter = TextPainter(
        text: TextSpan(text: words, style: TextStyle(color: text, fontSize: 12, fontWeight: FontWeight.w700)),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: size.width * 0.45);
      final left = (x + 14).clamp(0.0, size.width - painter.width - 18).toDouble();
      final top = y - painter.height / 2;
      final box = RRect.fromRectAndRadius(
        Rect.fromLTWH(left - 6, top - 3, painter.width + 26, painter.height + 6),
        const Radius.circular(8),
      );
      final dot = Paint()..color = Color(colour);
      canvas.drawRRect(box, Paint()..color = background.withValues(alpha: 0.92));
      canvas.drawLine(Offset(x, y), Offset(left - 6, y), dot..strokeWidth = 2);
      canvas.drawCircle(Offset(left + 3, y), 5, dot);
      painter.paint(canvas, Offset(left + 14, top));
    }
  }

  @override
  bool shouldRepaint(_LabelsPainter old) => old.yaw != yaw || old.mesh != mesh || old.labels != labels;
}