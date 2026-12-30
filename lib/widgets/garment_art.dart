import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../models/product.dart';
import '../services/theme_controller.dart';

/// US-022: a flat drawing of the garment, shown when a product has no photo.
/// It fills the space it is given and centres the garment on a soft background.
class GarmentArt extends StatelessWidget {
  final GarmentLook look;
  final Color color;

  const GarmentArt({super.key, required this.look, required this.color});

  @override
  Widget build(BuildContext context) {
    // AppColors follows ThemeController, so the brightness comes from there too.
    final background = Color.alphaBlend(AppColors.border.withValues(alpha: 0.6), AppColors.card);
    return Semantics(
      label: AppStrings.garmentArtLabel(look, colourId(color)),
      image: true,
      child: ColoredBox(
        color: background,
        child: CustomPaint(
          size: Size.infinite,
          painter: GarmentPainter(
            look: look,
            color: color,
            dark: ThemeController.instance.isDark,
            background: background,
          ),
        ),
      ),
    );
  }

  /// The everyday name of a colour, as an id for AppStrings.colourName. O(1).
  static String colourId(Color color) {
    final hsl = HSLColor.fromColor(color);
    final l = hsl.lightness;
    if (l < 0.13) return 'black';
    final channels = [color.r, color.g, color.b];
    final chroma = channels.reduce(math.max) - channels.reduce(math.min);
    if (chroma < 0.11) return l > 0.93 ? 'white' : 'grey';
    final h = hsl.hue;
    if (h < 10 || h >= 340) return l > 0.7 ? 'pink' : 'red';
    if (h < 45) return l < 0.4 ? 'brown' : 'orange';
    if (h < 70) return 'yellow';
    if (h < 185) return 'green';
    if (h < 250) return 'blue';
    if (h < 290) return 'purple';
    return 'pink';
  }
}

/// Draws one [GarmentLook] in a 100 x 100 design space, scaled to fit.
///
/// Drawing one garment is a fixed number of path operations, whatever its
/// size or the number of products, so it is O(1) per card.
class GarmentPainter extends CustomPainter {
  final GarmentLook look;
  final Color color;
  final bool dark;

  /// What the garment sits on. It only changes when [dark] does.
  final Color background;

  const GarmentPainter({required this.look, required this.color, required this.dark, required this.background});

  /// True for light garments, and for any garment too close to the
  /// background to stand out, such as a black dress in dark mode.
  static bool needsOutline(Color color, Color background) {
    final a = color.computeLuminance();
    if (a > 0.5) return true;
    final b = background.computeLuminance();
    return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05) < 2;
  }

  static Color outlineColor(Color color) => _shift(color, color.computeLuminance() > 0.5 ? -0.35 : 0.3);

  /// Seams, buttons and pockets: a slightly darker shade. Near-black clothes
  /// can't go darker, so theirs is slightly lighter.
  static Color detailColor(Color color) => _shift(color, HSLColor.fromColor(color).lightness < 0.2 ? 0.17 : -0.14);

  static Color _shift(Color color, double by) {
    final hsl = HSLColor.fromColor(color);
    return hsl.withLightness((hsl.lightness + by).clamp(0.0, 1.0)).toColor();
  }

  @override
  bool shouldRepaint(GarmentPainter oldDelegate) =>
      oldDelegate.look != look || oldDelegate.color != color || oldDelegate.dark != dark;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide * 0.82 / 100;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);
    canvas.translate(-50, -50);

    final body = _silhouette();
    if (needsOutline(color, background)) {
      canvas.drawPath(body, _stroke(outlineColor(color), 4));
    }
    canvas.drawPath(body, Paint()..color = color);
    // The same colour around the edge rounds off the corners.
    canvas.drawPath(body, _stroke(color, 2));
    _details(_Pen(canvas, detailColor(color)));
    canvas.restore();
  }

  Path _silhouette() {
    switch (look) {
      case GarmentLook.tee:
      case GarmentLook.polo:
        return _mirror(20, const [
          [59, 20, 61, 11],
          [78, 17],
          [95, 38],
          [82, 46],
          [75, 37],
          [74, 90],
          [62, 92, 50, 92],
        ]);
      case GarmentLook.shirt:
        return _mirror(20, const [
          [59, 20, 61, 11],
          [75, 16],
          [84, 21, 86, 34],
          [93, 74],
          [83, 76],
          [74, 40],
          [73, 86],
          [66, 87, 62, 92],
          [56, 95, 50, 95],
        ]);
      case GarmentLook.sweatshirt:
        return _mirror(20, _sweaterSide);
      case GarmentLook.hoodie:
        return _mirror(20, _sweaterSide)
          ..addPath(
              _mirror(1, const [
                [66, 1, 68, 17],
                [62, 29, 50, 30],
              ]),
              Offset.zero);
      case GarmentLook.jacket:
        return _mirror(5, const [
          [60, 5],
          [62, 12],
          [76, 17],
          [85, 22, 87, 35],
          [94, 78],
          [84, 80],
          [75, 42],
          [75, 84],
          [73, 93],
          [50, 93],
        ]);
      case GarmentLook.kurta:
        // The front panel, with the back panel showing through the side slits.
        return _mirror(15, const [
          [57, 14, 58, 7],
          [70, 12],
          [76, 15, 78, 26],
          [84, 57],
          [75, 59],
          [67, 31],
          [65, 46, 67, 62],
          [70, 96],
          [50, 96],
        ])
          ..addPath(_mirror(62, _kurtaBack), Offset.zero);
      case GarmentLook.jeans:
        return _mirror(5, const [
          [67, 5],
          [73, 18, 74, 34],
          [72, 95],
          [55, 95],
          [50, 40],
        ]);
      case GarmentLook.trousers:
        return _mirror(5, const [
          [65, 5],
          [72, 18, 72, 34],
          [66, 95],
          [54, 95],
          [50, 38],
        ]);
      case GarmentLook.shorts:
        return _mirror(20, const [
          [70, 20],
          [77, 40, 82, 74],
          [68, 79, 54, 78],
          [50, 53],
        ]);
      case GarmentLook.leggings:
        return _mirror(5, const [
          [62, 5],
          [63, 14, 68, 24],
          [71, 42, 65, 62],
          [66, 76, 61, 95],
          [54, 95],
          [55, 66, 50, 40],
        ]);
      case GarmentLook.dress:
        return _mirror(20, const [
          [58, 19, 60, 6],
          [65, 6],
          [64, 21, 70, 27],
          [66, 36, 63, 45],
          [73, 64, 82, 90],
          [67, 95, 50, 95],
        ]);
      case GarmentLook.anarkali:
        return _mirror(17, const [
          [57, 16, 59, 7],
          [69, 11],
          [75, 14, 77, 24],
          [82, 45],
          [74, 47],
          [66, 28],
          [62, 38],
          [72, 58, 94, 88],
          [74, 96, 50, 96],
        ]);
    }
  }

  static const List<List<double>> _sweaterSide = [
    [60, 20, 62, 12],
    [76, 17],
    [86, 22, 88, 36],
    [94, 78],
    [84, 80],
    [76, 44],
    [77, 84],
    [74, 93],
    [50, 93],
  ];

  static const List<List<double>> _kurtaBack = [
    [67, 62],
    [75, 92],
    [50, 92],
  ];

  void _details(_Pen pen) {
    switch (look) {
      case GarmentLook.tee:
        _crewNeck(pen);
        _shortSleeves(pen);
      case GarmentLook.polo:
        _neckOpening(pen);
        _shortSleeves(pen);
        pen.box(const Rect.fromLTRB(46.5, 20, 53.5, 42));
        pen.dots(50, const [28, 36]);
        _collar(pen);
      case GarmentLook.shirt:
        _neckOpening(pen);
        pen.both(const [75, 16, 71, 28, 74, 40]);
        pen.both(const [92, 68, 81.5, 70]);
        pen.line(47, 21, 47, 94);
        pen.line(53, 21, 53, 94);
        pen.dots(50, const [30, 42, 54, 66, 78, 89]);
        pen.box(const Rect.fromLTRB(58, 38, 69, 50));
        pen.line(58, 41, 69, 41);
        _collar(pen);
      case GarmentLook.sweatshirt:
        _crewNeck(pen);
        _ribbedEnds(pen);
        // The small V stitched under the neckband.
        pen.both(const [54, 25, 50, 31]);
      case GarmentLook.hoodie:
        _ribbedEnds(pen);
        // Hood edge, its opening, drawstrings, then the front pocket.
        pen.both(const [68, 17, 62, 29, 50, 30]);
        pen.fill(_mirror(7, const [
          [60, 7, 60, 16],
          [57, 23, 50, 26],
        ]));
        pen.both(const [54, 28, 55, 43]);
        pen.dot(55, 44);
        pen.dot(45, 44);
        pen.shape(_mirror(60, const [
          [62, 60],
          [70, 73],
          [70, 83],
          [50, 83],
        ]));
      case GarmentLook.jacket:
        _ribbedEnds(pen);
        // Stand-up collar, zip with its puller, and slanted pockets.
        pen.line(38, 13, 62, 13);
        pen.line(50, 6, 50, 93, width: 2.2);
        pen.fill(Path()..addRRect(RRect.fromLTRBR(48, 17, 52, 25, const Radius.circular(1.5))));
        pen.both(const [63, 56, 68, 72]);
        pen.both(const [65, 55.5, 70, 71.5]);
      case GarmentLook.kurta:
        // The back panel seen through each slit.
        for (final flip in const [false, true]) {
          pen.fill(_polygon(const [67.8, 63, 75.6, 92.6, 70.8, 92.6], flip: flip));
        }
        pen.fill(_mirror(9, const [
          [54, 9, 57, 7],
          [56, 14, 50, 15],
        ]));
        // Band collar standing around the neck.
        pen.both(const [61, 8.5, 60, 18, 51.5, 19]);
        pen.box(const Rect.fromLTRB(47, 19, 53, 48));
        pen.dots(50, const [25, 32, 39, 45]);
        pen.both(const [70, 12, 65, 22, 67, 31]);
        pen.both(const [83, 53, 73.5, 55]);
        pen.line(31, 91.5, 69, 91.5);
      case GarmentLook.jeans:
        _waistAndFly(pen);
        pen.both(const [60, 12, 61, 22, 72, 23]);
        // Belt loops, side seams and the turned-up hem.
        pen.both(const [58, 5, 58, 12]);
        pen.both(const [71, 27, 70, 60, 69, 90]);
        pen.both(const [72, 90.5, 55, 90.5]);
      case GarmentLook.trousers:
        _waistAndFly(pen);
        pen.both(const [64, 12, 69.5, 27]);
        // Pressed creases.
        pen.both(const [60, 14, 62, 50, 60, 95]);
      case GarmentLook.shorts:
        pen.line(29, 27, 71, 27);
        for (final x in const [54.0, 58.0, 62.0, 66.0]) {
          pen.both([x, 20, x, 27]);
        }
        pen.line(50, 27, 50, 53);
        pen.both(const [50, 27, 55, 31, 54, 39]);
        pen.both(const [72, 28, 69, 50, 76, 76.5]);
        pen.both(const [81, 69, 68, 74, 53.5, 73]);
      case GarmentLook.leggings:
        // Wide shaped waistband, centre seam and side panels.
        pen.both(const [64.5, 14, 56, 15, 50, 19]);
        pen.line(50, 19, 50, 40);
        pen.both(const [66, 21, 59, 44, 61, 62]);
        pen.both(const [61, 62, 61, 78, 58, 95]);
        pen.both(const [61.5, 91.5, 54, 91.5]);
      case GarmentLook.dress:
        pen.both(const [62.5, 7, 61, 23, 50, 23.5]);
        pen.line(37, 45, 63, 45, width: 2.4);
        pen.both(const [61, 30, 58, 37, 58, 44]);
        _pleats(pen, 47, 91, const [54, 59], const [57, 70]);
        pen.both(const [80, 86, 66, 91, 50, 91]);
      case GarmentLook.anarkali:
        pen.fill(_mirror(9, const [
          [55, 9, 58, 7],
          [57, 16, 50, 17],
        ]));
        pen.both(const [61.5, 9, 60, 20, 50, 21]);
        pen.dots(50, const [25, 29.5, 34]);
        pen.both(const [69, 11, 64, 20, 66, 28]);
        pen.both(const [81, 41.5, 72.5, 43.5]);
        pen.line(38, 38.5, 62, 38.5, width: 2.4);
        pen.line(50, 41, 50, 90);
        _pleats(pen, 41, 89, const [53, 56, 59], const [59, 69, 79]);
        // Two rows of border along the flared hem.
        pen.both(const [90, 83, 72, 91, 50, 91]);
        pen.both(const [87, 79.5, 70, 87, 50, 87]);
    }
  }

  void _neckOpening(_Pen pen) => pen.fill(_mirror(13, const [
        [56, 13, 60, 11],
        [58, 19, 50, 19.5],
      ]));

  void _crewNeck(_Pen pen) {
    _neckOpening(pen);
    pen.both(const [65, 13, 63, 24.5, 50, 24.5]);
  }

  void _shortSleeves(_Pen pen) {
    pen.both(const [78, 17, 72, 27, 75, 37]);
    pen.both(const [92.5, 34.5, 79.5, 42.5]);
    pen.line(26, 87, 74, 87);
  }

  void _collar(_Pen pen) {
    for (final flip in const [false, true]) {
      final flap = _polygon(const [50, 20.5, 60, 8.5, 67, 14, 59, 28], flip: flip);
      pen.canvas.drawPath(flap, Paint()..color = color);
      pen.shape(flap);
    }
  }

  void _ribbedEnds(_Pen pen) {
    pen.both(const [76, 17, 71, 30, 75.5, 43]);
    pen.both(const [93, 72, 82.5, 74]);
    pen.line(24, 85, 76, 85);
    for (final x in const [54.0, 60.0, 66.0, 72.0]) {
      pen.both([x, 86, x, 92]);
    }
  }

  void _waistAndFly(_Pen pen) {
    pen.line(30.5, 12, 69.5, 12);
    pen.dot(50, 8.5);
    pen.line(50, 12, 50, 40);
    pen.path(Path()
      ..moveTo(55, 12)
      ..lineTo(55, 24)
      ..quadraticBezierTo(55, 30, 50, 31));
  }

  void _pleats(_Pen pen, double top, double bottom, List<double> from, List<double> to) {
    for (var i = 0; i < from.length; i++) {
      pen.both([from[i], top, from[i] + 1, (top + bottom) / 2, to[i], bottom - 3]);
    }
  }

  static Paint _stroke(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  /// A closed shape, the same on both sides of x = 50. It starts on the centre
  /// line at [startY]; each step of the right half is a straight line [x, y]
  /// or a curve [controlX, controlY, x, y].
  static Path _mirror(double startY, List<List<double>> steps) {
    final path = Path()..moveTo(50, startY);
    for (final s in steps) {
      s.length == 2 ? path.lineTo(s[0], s[1]) : path.quadraticBezierTo(s[0], s[1], s[2], s[3]);
    }
    for (var i = steps.length - 1; i >= 0; i--) {
      final s = steps[i];
      final end = i == 0 ? [50.0, startY] : steps[i - 1].sublist(steps[i - 1].length - 2);
      s.length == 2
          ? path.lineTo(100 - end[0], end[1])
          : path.quadraticBezierTo(100 - s[0], s[1], 100 - end[0], end[1]);
    }
    return path..close();
  }

  static Path _polygon(List<double> xy, {required bool flip}) => Path()
    ..addPolygon([
      for (var i = 0; i < xy.length; i += 2) Offset(flip ? 100 - xy[i] : xy[i], xy[i + 1]),
    ], true);
}

/// Draws the small details, all in one shade.
class _Pen {
  final Canvas canvas;
  final Color ink;

  const _Pen(this.canvas, this.ink);

  void path(Path path, {double width = 1.3}) => canvas.drawPath(path, GarmentPainter._stroke(ink, width));

  void shape(Path closed) => path(closed);

  void box(Rect rect) => path(Path()..addRect(rect));

  void fill(Path path) => canvas.drawPath(path, Paint()..color = ink);

  void line(double x1, double y1, double x2, double y2, {double width = 1.3}) => path(
      Path()
        ..moveTo(x1, y1)
        ..lineTo(x2, y2),
      width: width);

  /// A line [x1, y1, x2, y2] or a curve [x1, y1, controlX, controlY, x2, y2],
  /// drawn on the right and mirrored on the left.
  void both(List<double> p) {
    for (final flip in const [false, true]) {
      double x(int i) => flip ? 100 - p[i] : p[i];
      final stroke = Path()..moveTo(x(0), p[1]);
      p.length == 4 ? stroke.lineTo(x(2), p[3]) : stroke.quadraticBezierTo(x(2), p[3], x(4), p[5]);
      path(stroke);
    }
  }

  void dot(double x, double y) => canvas.drawCircle(Offset(x, y), 1.5, Paint()..color = ink);

  void dots(double x, List<double> ys) {
    for (final y in ys) {
      dot(x, y);
    }
  }
}
