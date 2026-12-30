import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_strings.dart';
import '../../utils/avatar_mesh.dart';
import '../../utils/length_units.dart';
import 'body_labels.dart';

/// US-072: glowing lines round the avatar where I was measured, at the
/// chest, waist and hip (AC1), each with its value and unit in a column
/// beside it (AC2). The labels use whichever unit I chose (AC4). Drawn on
/// top of AvatarView at the same angle, so the lines turn with the body.
class MeasureRings extends StatelessWidget {
  final AvatarMesh mesh;
  final double yaw;

  /// Measured girth in cm for 'chest', 'waist' and 'hip'.
  final Map<String, double> values;
  final LengthUnit unit;

  const MeasureRings({super.key, required this.mesh, required this.yaw, required this.values, required this.unit});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: BodyLabelsPainter(
          mesh: mesh,
          yaw: yaw,
          loops: true,
          labels: {
            for (final e in values.entries)
              e.key: BodyLabel(
                title: AppStrings.measureName(e.key),
                value: LengthUnits.format(e.value, unit),
                colour: AppColors.tape,
              ),
          },
          text: AppColors.navy,
          quiet: AppColors.textSecondary,
          card: AppColors.card,
          textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
          base: DefaultTextStyle.of(context).style,
        ),
      ),
    );
  }
}
