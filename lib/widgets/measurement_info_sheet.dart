import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../utils/measurement_info.dart';

/// US-041: bottom sheet that shows where a measurement is taken (a picture)
/// and how to take it with a tape (one or two sentences).
///
/// Tapping outside the sheet closes it (showModalBottomSheet default).
Future<void> showMeasurementInfoSheet(
  BuildContext context, {
  required String measurementKey,
  required bool nepali,
}) {
  final info = MeasurementInfo.byKey(measurementKey);
  return showModalBottomSheet<void>(
    context: context,
    isDismissible: true,
    backgroundColor: AppColors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _InfoSheet(info: info, nepali: nepali),
  );
}

class _InfoSheet extends StatelessWidget {
  final MeasurementInfo info;
  final bool nepali;

  const _InfoSheet({required this.info, required this.nepali});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '${MeasureText.howTo(nepali)}: ${info.label(nepali)}',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Container(
                width: 190,
                height: 230,
                decoration: BoxDecoration(
                  color: AppColors.blueSoft,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: CustomPaint(painter: _BodyPainter(info.key)),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              info.how(nepali),
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 15,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Draws a simple body outline and a yellow tape line where [measurementKey]
/// is measured. Drawn in code so the app needs no extra image files.
class _BodyPainter extends CustomPainter {
  final String measurementKey;
  const _BodyPainter(this.measurementKey);

  @override
  void paint(Canvas canvas, Size size) {
    // Work in a 160 x 220 box, then scale to the canvas.
    canvas.save();
    canvas.translate((size.width - 160 * _scale(size)) / 2, (size.height - 220 * _scale(size)) / 2);
    canvas.scale(_scale(size));

    final body = Paint()
      ..color = AppColors.navy.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;
    final bodyFill = Paint()..color = AppColors.navy.withValues(alpha: 0.35);
    final tape = Paint()
      ..color = AppColors.tape
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;

    // Head, torso, arms, legs.
    canvas.drawCircle(const Offset(80, 26), 16, bodyFill);
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTRB(54, 50, 106, 124), const Radius.circular(14)),
      bodyFill,
    );
    canvas.drawLine(const Offset(50, 58), const Offset(38, 128), body); // left arm
    canvas.drawLine(const Offset(110, 58), const Offset(122, 128), body); // right arm
    canvas.drawLine(const Offset(68, 124), const Offset(66, 208), body); // left leg
    canvas.drawLine(const Offset(92, 124), const Offset(94, 208), body); // right leg

    // The tape line for this measurement.
    switch (measurementKey) {
      case 'chest':
        canvas.drawLine(const Offset(44, 74), const Offset(116, 74), tape);
        break;
      case 'waist':
        canvas.drawLine(const Offset(48, 98), const Offset(112, 98), tape);
        break;
      case 'hip':
        canvas.drawLine(const Offset(46, 118), const Offset(114, 118), tape);
        break;
      case 'shoulder':
        canvas.drawLine(const Offset(46, 54), const Offset(114, 54), tape);
        break;
      case 'inseam':
        canvas.drawLine(const Offset(80, 126), const Offset(80, 206), tape);
        break;
      case 'sleeve':
        canvas.drawLine(const Offset(112, 54), const Offset(122, 128), tape);
        break;
    }
    canvas.restore();
  }

  double _scale(Size size) {
    final sx = size.width / 160;
    final sy = size.height / 220;
    return sx < sy ? sx : sy;
  }

  @override
  bool shouldRepaint(covariant _BodyPainter old) => old.measurementKey != measurementKey;
}
