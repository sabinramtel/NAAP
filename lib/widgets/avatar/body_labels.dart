import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../utils/avatar_mesh.dart';

/// One label beside the avatar: a small title, a bold value under it, and
/// the colour of its line.
class BodyLabel {
  final String title;
  final String value;
  final Color colour;

  const BodyLabel({required this.title, required this.value, required this.colour});

  @override
  bool operator ==(Object other) =>
      other is BodyLabel && other.title == title && other.value == value && other.colour == colour;

  @override
  int get hashCode => Object.hash(title, value, colour);
}

/// Labels for the chest, waist and hip in a tidy column at the right, each
/// joined to the body by a thin line. The avatar stands clear of the column
/// (AvatarProjector.labelSpaceFor), so labels never cover an arm or run off
/// the screen.
///
/// With [loops] on, a thin glowing line also runs round the body outside the
/// clothes at each measurement: bright in front, faint behind the body and
/// where an arm hangs in front of it. Cost per frame: O(points in the loops
/// and the arms beside them), a few hundred.
class BodyLabelsPainter extends CustomPainter {
  final AvatarMesh mesh;
  final double yaw;
  final Map<String, BodyLabel> labels;
  final bool loops;
  final Color text;
  final Color quiet;
  final Color card;
  final TextScaler textScaler;

  /// The screen's own text style, for its font.
  final TextStyle base;

  BodyLabelsPainter({
    required this.mesh,
    required this.yaw,
    required this.labels,
    required this.loops,
    required this.text,
    required this.quiet,
    required this.card,
    this.textScaler = TextScaler.noScaling,
    this.base = const TextStyle(),
  });

  @override
  void paint(Canvas canvas, Size size) {
    final space = AvatarProjector.labelSpaceFor(size.width);
    final view = AvatarProjector.of(mesh, yaw, size.width, size.height, labelSpace: space);
    final entries = [
      for (final e in mesh.lines.entries)
        if (labels[e.key] != null) (e.key, labels[e.key]!, [for (final p in e.value) view.turn(p)]),
    ];
    if (entries.isEmpty) return;

    final anchors = <Offset>[];
    for (final (name, label, loop) in entries) {
      var right = loop.first;
      for (final p in loop) {
        if (p.x > right.x) right = p;
      }
      final (x, y) = view.screen(right);
      anchors.add(Offset(x, y));
      if (loops) _loop(canvas, view, loop, mesh.armsAt[name]!, label.colour);
    }

    // The column: every card level with its line, moved apart if they touch.
    final width = space - 10;
    final left = size.width - space + 2;
    final cards = [for (final (_, label, _) in entries) (_text(label.title, 11, FontWeight.w500, quiet, width - 20), _text(label.value, 13.5, FontWeight.w700, text, width - 20))];
    final heights = [for (final (a, b) in cards) a.height + b.height + 10];
    final tops = <double>[];
    var next = 6.0;
    for (var i = 0; i < cards.length; i++) {
      tops.add(math.max(next, anchors[i].dy - heights[i] / 2));
      next = tops[i] + heights[i] + 6;
    }
    var limit = size.height - 6;
    for (var i = cards.length - 1; i >= 0; i--) {
      tops[i] = math.min(tops[i], limit - heights[i]);
      limit = tops[i] - 6;
    }

    for (var i = 0; i < cards.length; i++) {
      final colour = entries[i].$2.colour;
      final middle = tops[i] + heights[i] / 2;
      final from = anchors[i];
      final leader = Path()
        ..moveTo(from.dx, from.dy)
        ..lineTo(math.max(from.dx, left - 12), from.dy)
        ..lineTo(left, middle);
      canvas.drawPath(
          leader,
          Paint()
            ..color = colour.withValues(alpha: 0.75)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1);
      canvas.drawCircle(from, 2.4, Paint()..color = colour);

      final box = RRect.fromRectAndRadius(Rect.fromLTWH(left, tops[i], width, heights[i]), const Radius.circular(10));
      canvas.drawRRect(box, Paint()..color = card.withValues(alpha: 0.92));
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(left + 5, tops[i] + 7, 3, heights[i] - 14), const Radius.circular(2)),
          Paint()..color = colour);
      final (title, value) = cards[i];
      title.paint(canvas, Offset(left + 14, tops[i] + 5));
      value.paint(canvas, Offset(left + 14, tops[i] + 5 + title.height));
      title.dispose();
      value.dispose();
    }
  }

  TextPainter _text(String words, double size, FontWeight weight, Color colour, double width) => TextPainter(
        text: TextSpan(text: words, style: base.copyWith(color: colour, fontSize: size, fontWeight: weight, height: 1.25)),
        textDirection: TextDirection.ltr,
        textScaler: textScaler,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: width);

  void _loop(Canvas canvas, AvatarProjector view, List<Vec3> loop, List<List<Vec3>> arms, Color colour) {
    // What each arm covers at this height, seen from here.
    final covers = <(double, double, double)>[];
    for (final arm in arms) {
      if (arm.isEmpty) continue;
      var lo = double.infinity, hi = double.negativeInfinity, z = 0.0;
      for (final p in arm) {
        final t = view.turn(p);
        lo = math.min(lo, t.x);
        hi = math.max(hi, t.x);
        z += t.z;
      }
      covers.add((lo, hi, z / arm.length));
    }
    final front = Path(), back = Path();
    final cz = mesh.outfit.fit.cz;
    final middle = view.turn(Vec3(0, 0, cz)).z;
    bool? last;
    for (var i = 0; i < loop.length; i++) {
      final a = loop[i], b = loop[(i + 1) % loop.length];
      final x = (a.x + b.x) / 2, z = (a.z + b.z) / 2;
      final seen = z >= middle && !covers.any((c) => x > c.$1 && x < c.$2 && c.$3 > z);
      final path = seen ? front : back;
      if (seen != last) {
        final (sx, sy) = view.screen(a);
        path.moveTo(sx, sy);
        last = seen;
      }
      final (ex, ey) = view.screen(b);
      path.lineTo(ex, ey);
    }
    Paint line(double width, double alpha) => Paint()
      ..color = colour.withValues(alpha: alpha)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = width;
    canvas.drawPath(back, line(1, 0.28));
    canvas.drawPath(front, line(6, 0.55)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5));
    canvas.drawPath(front, line(1.8, 1));
  }

  @override
  bool shouldRepaint(BodyLabelsPainter old) {
    if (old.yaw != yaw || old.mesh != mesh || old.loops != loops || old.text != text || old.card != card) return true;
    if (old.textScaler != textScaler || old.labels.length != labels.length) return true;
    return labels.entries.any((e) => old.labels[e.key] != e.value);
  }
}
