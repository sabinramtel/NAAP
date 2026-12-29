import 'dart:math' as math;

import '../models/measurements.dart';
import 'size_recommender.dart';

/// A point in 3D, in centimetres. y goes up from the floor, x to the
/// avatar's left and z towards the viewer.
class Vec3 {
  final double x;
  final double y;
  final double z;

  const Vec3(this.x, this.y, this.z);

  Vec3 operator -(Vec3 o) => Vec3(x - o.x, y - o.y, z - o.z);

  Vec3 cross(Vec3 o) => Vec3(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x);

  double dot(Vec3 o) => x * o.x + y * o.y + z * o.z;

  double get length => math.sqrt(x * x + y * y + z * z);
}

/// Which colour a triangle is painted with. The garment parts are split by
/// body area so the fit map can colour each one (US-079).
enum MeshPart { skin, hair, garment, garmentChest, garmentWaist, garmentHip }

extension MeshPartArea on MeshPart {
  /// The body area a garment triangle covers, or null for skin, hair and
  /// garment parts away from the measured areas (sleeves, legs).
  String? get area => switch (this) {
        MeshPart.garmentChest => 'chest',
        MeshPart.garmentWaist => 'waist',
        MeshPart.garmentHip => 'hip',
        _ => null,
      };

  bool get isGarment => index >= MeshPart.garment.index;
}

/// A pose for the avatar (US-076), as joint angles in radians. Each limb
/// turns round its own joint (shoulder or hip), so posing costs
/// O(points in the limb) and needs no skeleton file.
class AvatarPose {
  /// How far the left leg swings forward; the right swings back as far.
  final double legSwing;

  /// How far the right arm swings forward; the left swings back, like walking.
  final double armSwing;

  /// Arms lifted out to the side: 0 hangs down, about 2.6 is raised up.
  final double armRaise;

  const AvatarPose({this.legSwing = 0, this.armSwing = 0, this.armRaise = 0});

  static const AvatarPose standing = AvatarPose();
  static const AvatarPose walking = AvatarPose(legSwing: 0.38, armSwing: 0.32);
  static const AvatarPose armsRaised = AvatarPose(armRaise: 2.6);

  /// The pose part way from [a] to [b], for a smooth change (US-076 AC2).
  static AvatarPose lerp(AvatarPose a, AvatarPose b, double t) => AvatarPose(
        legSwing: a.legSwing + (b.legSwing - a.legSwing) * t,
        armSwing: a.armSwing + (b.armSwing - a.armSwing) * t,
        armRaise: a.armRaise + (b.armRaise - a.armRaise) * t,
      );

  @override
  bool operator ==(Object other) =>
      other is AvatarPose && other.legSwing == legSwing && other.armSwing == armSwing && other.armRaise == armRaise;

  @override
  int get hashCode => Object.hash(legSwing, armSwing, armRaise);
}

/// The three poses a shopper can pick (US-076 AC1).
enum PoseName { standing, walking, armsRaised }

extension PoseNamePose on PoseName {
  AvatarPose get pose => switch (this) {
        PoseName.standing => AvatarPose.standing,
        PoseName.walking => AvatarPose.walking,
        PoseName.armsRaised => AvatarPose.armsRaised,
      };
}

/// A garment drawn over the avatar for try-on (US-077). Sizes are in cm.
///
/// [roomCm] is how much bigger the garment is than the body at each area
/// ('chest', 'waist', 'hip'); a negative value means it is too small there,
/// and it is then drawn hugging the body. [lengthCm] runs from the shoulder
/// to the hem for tops and dresses, and from the crotch to the hem for
/// jeans. [sleeveCm] is 0 for no sleeves.
class GarmentLayer {
  final Garment garment;
  final Map<String, double> roomCm;
  final double lengthCm;
  final double sleeveCm;

  const GarmentLayer({required this.garment, required this.roomCm, required this.lengthCm, this.sleeveCm = 0});
}

/// The body sizes an avatar is built from (US-069). Girths and lengths in cm.
class AvatarShape {
  final double heightCm;
  final double chest;
  final double waist;
  final double hip;
  final double shoulder;
  final double inseam;

  const AvatarShape({
    required this.heightCm,
    required this.chest,
    required this.waist,
    required this.hip,
    required this.shoulder,
    required this.inseam,
  });

  factory AvatarShape.from(Measurements m, int heightCm) => AvatarShape(
        heightCm: heightCm.toDouble(),
        chest: m.chest,
        waist: m.waist,
        hip: m.hip,
        shoulder: m.shoulder,
        inseam: m.inseam,
      );
}

/// Hair styles for the avatar (US-071 AC3).
enum HairStyle { none, short, long, bun }

/// A faceless 3D body built on the phone from the measurements (US-069,
/// US-071 AC1). There is no model file to download: the body is a set of
/// rings, one ellipse per height, whose distance round matches the measured
/// girth, joined into triangles.
///
/// Building it is O(rings x segments), about 2,500 triangles, which takes a
/// few milliseconds; drawing it turns those triangles each frame.
class AvatarMesh {
  final List<Vec3> points;

  /// Three indexes into [points] per triangle.
  final List<int> triangles;

  /// The part each triangle belongs to, so hair can be coloured apart.
  final List<MeshPart> parts;

  /// US-072: a ring of points round the body at the chest, waist and hip.
  final Map<String, List<Vec3>> rings;
  final double heightCm;

  const AvatarMesh._(this.points, this.triangles, this.parts, this.rings, this.heightCm);

  int get triangleCount => triangles.length ~/ 3;

  static const int _segments = 20;

  /// The semi-axes (half width, half depth) of an ellipse with the given
  /// distance round it, when the depth is [depthRatio] of the width.
  /// Ramanujan's formula for the perimeter, solved for the width: O(1).
  static (double, double) ellipseFor(double girth, double depthRatio) {
    final k = depthRatio;
    final factor = math.pi * (3 * (1 + k) - math.sqrt((3 + k) * (1 + 3 * k)));
    final a = girth / factor;
    return (a, a * k);
  }

  /// The distance round an ellipse with semi-axes [a] and [b]. Used by tests.
  static double perimeter(double a, double b) =>
      math.pi * (3 * (a + b) - math.sqrt((3 * a + b) * (a + 3 * b)));

  /// Builds the body, posed (US-076) and, for try-on, wearing [garment]
  /// (US-077). Skin hidden under the garment is left out, so the painter's
  /// sort can't show it through the cloth and there are fewer triangles.
  static AvatarMesh build(
    AvatarShape s, {
    HairStyle hair = HairStyle.short,
    AvatarPose pose = AvatarPose.standing,
    GarmentLayer? garment,
  }) {
    final b = _Builder();
    final h = s.heightCm;
    final crotch = s.inseam.clamp(h * 0.38, h * 0.52).toDouble();
    final hipY = crotch + h * 0.05;
    final waistY = h * 0.62;
    final chestY = h * 0.72;
    final shoulderY = h * 0.815;
    final neckY = h * 0.855;
    final g = garment;

    // Where the garment covers the body, from its lowest to its highest point.
    var coverLow = double.infinity;
    var coverHigh = double.negativeInfinity;
    var legHem = double.infinity; // legs are covered above this height
    var sleeveEnd = double.infinity; // arms are covered above this height
    if (g != null) {
      switch (g.garment) {
        case Garment.top:
          coverLow = math.max(crotch, shoulderY - g.lengthCm);
          coverHigh = shoulderY;
        case Garment.dress:
          coverLow = crotch;
          coverHigh = shoulderY;
          legHem = math.max(h * 0.05, shoulderY - g.lengthCm);
        case Garment.jeans:
          coverLow = crotch;
          coverHigh = waistY;
          legHem = math.max(h * 0.015, crotch - g.lengthCm);
      }
      if (g.garment != Garment.jeans && g.sleeveCm > 0) sleeveEnd = math.max(h * 0.48, shoulderY - g.sleeveCm);
    }
    bool open(double lo, double hi) => !(lo >= coverLow - 0.01 && hi <= coverHigh + 0.01);

    // Torso, from the crotch up to the neck.
    final shoulderHalf = (s.shoulder / 2).clamp(12.0, 30.0).toDouble();
    final torso = <_Ring>[
      _Ring.girth(crotch, s.hip * 0.9, 0.72),
      _Ring.girth(hipY, s.hip, 0.72),
      _Ring.girth((hipY + waistY) / 2, (s.hip + s.waist) / 2, 0.7),
      _Ring.girth(waistY, s.waist, 0.7),
      _Ring.girth((waistY + chestY) / 2, (s.waist + s.chest) / 2, 0.68),
      _Ring.girth(chestY, s.chest, 0.66),
      _Ring.girth(h * 0.765, s.chest * 0.98, 0.6),
      _Ring(shoulderY, shoulderHalf, shoulderHalf * 0.42),
      _Ring.girth(neckY, s.chest * 0.37, 0.9),
    ];
    b.tube(torso, 0, 0, MeshPart.skin, capBottom: g == null || g.garment == Garment.top, keep: open);

    // Neck up into the head.
    final neckTop = h * 0.885;
    final (na, nb) = ellipseFor(s.chest * 0.37, 0.9);
    b.tube([_Ring(neckY, na, nb), _Ring(neckTop, na * 0.95, nb * 0.95)], 0, 0, MeshPart.skin);

    // Head: a smooth egg with no face (US-071 AC1).
    final headCentre = Vec3(0, h * 0.935, 0.8);
    final headR = Vec3(h * 0.05, h * 0.065, h * 0.058);
    b.ellipsoid(headCentre, headR, MeshPart.skin);
    _addHair(b, hair, headCentre, headR, shoulderY);

    // The garment's body part, ring by ring over the torso (US-077).
    if (g != null) _addGarmentTorso(b, g, s, torso, crotch, hipY, waistY, chestY, shoulderY, coverLow);

    // Legs: thigh, knee, calf and ankle on each side, swung round the hip
    // for walking (US-076).
    final legX = math.max(4.0, s.hip / (2 * math.pi) * 0.5);
    for (final side in const [-1.0, 1.0]) {
      final x = side * legX;
      final start = b.points.length;
      final leg = [
        _Ring.girth(crotch + h * 0.02, s.hip * 0.58, 0.95),
        _Ring.girth(crotch - h * 0.08, s.hip * 0.5, 0.95),
        _Ring.girth(h * 0.29, s.hip * 0.37, 0.95),
        _Ring.girth(h * 0.2, s.hip * 0.38, 0.95),
        _Ring.girth(h * 0.06, s.hip * 0.23, 0.95),
        _Ring.girth(h * 0.015, s.hip * 0.25, 1.6),
      ].reversed.toList();
      b.tube(leg, x, 1.5, MeshPart.skin,
          capBottom: true, capTop: legHem > crotch, keep: (lo, hi) => lo < legHem - 0.01);
      if (g != null && g.garment != Garment.top) _addGarmentLeg(b, g, s, leg, x, legHem);
      b.rotateFrom(start, Vec3(x, crotch + h * 0.02, 1.5), aboutX: -side * pose.legSwing);
    }

    // Arms hang a little away from the body, down to the hands, and turn
    // round the shoulder to raise or swing (US-076).
    final armTop = shoulderHalf - 3;
    for (final side in const [-1.0, 1.0]) {
      final start = b.points.length;
      final rings = [
        _Ring.girth(h * 0.48, s.chest * 0.17, 0.9),
        _Ring.girth(h * 0.55, s.chest * 0.2, 0.9),
        _Ring.girth(h * 0.64, s.chest * 0.25, 0.9),
        _Ring.girth(h * 0.74, s.chest * 0.3, 0.9),
        _Ring.girth(shoulderY - 1, s.chest * 0.3, 0.9),
      ];
      b.armTube(rings, side, armTop, MeshPart.skin, keep: (lo, hi) => lo < sleeveEnd - 0.01);
      if (sleeveEnd.isFinite) {
        final sleeve = [
          for (final r in rings)
            if (r.y >= sleeveEnd - 0.01) _Ring(r.y, r.a * 1.28, r.b * 1.28),
        ];
        if (sleeve.first.y > sleeveEnd + 0.01) {
          final low = _Ring.lerpAt(rings, sleeveEnd);
          sleeve.insert(0, _Ring(sleeveEnd, low.a * 1.28, low.b * 1.28));
        }
        b.armTube(sleeve, side, armTop, MeshPart.garment, topY: rings.last.y);
      }
      final hand = Vec3(side * (armTop + h * 0.035), h * 0.445, 0);
      b.ellipsoid(hand, Vec3(h * 0.018, h * 0.045, h * 0.012), MeshPart.skin, stacks: 6, slices: 10);
      b.rotateFrom(start, Vec3(side * armTop, shoulderY - 1, 0),
          aboutZ: side * pose.armRaise, aboutX: side * pose.armSwing);
    }

    // US-072: rings slightly outside the body so they show on top of it.
    final rings = <String, List<Vec3>>{
      'chest': _ringPoints(chestY, s.chest * 1.04, 0.66),
      'waist': _ringPoints(waistY, s.waist * 1.04, 0.7),
      'hip': _ringPoints(hipY, s.hip * 1.04, 0.72),
    };
    return AvatarMesh._(b.points, b.triangles, b.parts, rings, h);
  }

  /// The room the garment leaves at height [y], blended between the areas
  /// the shop's chart gives, so the cloth changes smoothly. O(1).
  static double _roomAt(GarmentLayer g, double y, double hipY, double waistY, double chestY) {
    final hip = g.roomCm['hip'];
    final waist = g.roomCm['waist'];
    final chest = g.roomCm['chest'];
    // An area the chart leaves out takes its neighbour's room, or a little ease.
    final hr = hip ?? waist ?? chest ?? 4.0;
    final wr = waist ?? ((hip != null && chest != null) ? (hip + chest) / 2 : (hip ?? chest ?? 4.0));
    final cr = chest ?? waist ?? hip ?? 4.0;
    if (y <= hipY) return hr;
    if (y <= waistY) return hr + (wr - hr) * (y - hipY) / (waistY - hipY);
    if (y <= chestY) return wr + (cr - wr) * (y - waistY) / (chestY - waistY);
    return cr;
  }

  /// The garment area a band between two heights belongs to, for the fit map.
  static MeshPart _areaPart(double mid, double hipY, double waistY, double chestY) {
    final dHip = (mid - hipY).abs();
    final dWaist = (mid - waistY).abs();
    final dChest = (mid - chestY).abs();
    if (dChest <= dWaist && dChest <= dHip) return MeshPart.garmentChest;
    if (dWaist <= dHip) return MeshPart.garmentWaist;
    return MeshPart.garmentHip;
  }

  static void _addGarmentTorso(_Builder b, GarmentLayer g, AvatarShape s, List<_Ring> torso, double crotch,
      double hipY, double waistY, double chestY, double shoulderY, double coverLow) {
    // A garment ring sits outside the body ring at the same height: the body
    // girth plus the room, and never closer than 2.5% outside the skin so a
    // tight size shows as hugging the body.
    _Ring dress(_Ring body, double y) {
      final girth = AvatarMesh.perimeter(body.a, body.b);
      final room = _roomAt(g, y, hipY, waistY, chestY);
      final wanted = math.max(girth * 1.025, girth + room);
      final k = wanted / girth;
      return _Ring(y, body.a * k, body.b * k);
    }

    final top = g.garment == Garment.jeans ? waistY : shoulderY;
    final cloth = <_Ring>[];
    final low = math.max(coverLow, torso.first.y);
    cloth.add(dress(_Ring.lerpAt(torso, low), low));
    for (final r in torso) {
      if (r.y > low + 0.01 && r.y < top - 0.01) cloth.add(dress(r, r.y));
    }
    cloth.add(dress(_Ring.lerpAt(torso, top), top));
    if (g.garment == Garment.dress) {
      // The skirt flares from the hip down to the hem, over both legs.
      final hem = math.max(s.heightCm * 0.05, shoulderY - g.lengthCm);
      if (hem < crotch) {
        final hipRing = cloth.first;
        final skirt = <_Ring>[];
        for (final t in const [1.0, 0.66, 0.33]) {
          final y = hem + (crotch - hem) * (1 - t);
          if (y >= crotch - 0.01) continue;
          final flare = 1.08 + 0.22 * t;
          skirt.add(_Ring(y, hipRing.a * flare, hipRing.b * flare * 1.1));
        }
        skirt.sort((x, y) => x.y.compareTo(y.y));
        cloth.insertAll(0, skirt);
      }
    }
    b.tube(cloth, 0, 0, MeshPart.garment,
        capBottom: false,
        bandPart: (lo, hi) {
          final mid = (lo + hi) / 2;
          if (mid < crotch) return MeshPart.garment; // the skirt
          return _areaPart(mid, hipY, waistY, chestY);
        });
  }

  static void _addGarmentLeg(_Builder b, GarmentLayer g, AvatarShape s, List<_Ring> leg, double x, double legHem) {
    // Jeans and skirts cover the leg from the top down to the hem. Only
    // jeans draw a trouser leg; a dress's skirt is part of the torso.
    if (g.garment != Garment.jeans) return;
    final hipRoom = g.roomCm['hip'] ?? g.roomCm['waist'] ?? 4.0;
    final k = 1.1 + math.max(0.0, hipRoom) * 0.006;
    final cloth = <_Ring>[];
    if (leg.first.y < legHem - 0.01) {
      final r = _Ring.lerpAt(leg, legHem);
      cloth.add(_Ring(legHem, r.a * k, r.b * k));
    }
    for (final r in leg) {
      if (r.y >= legHem - 0.01) cloth.add(_Ring(r.y, r.a * k, r.b * k));
    }
    b.tube(cloth, x, 1.5, MeshPart.garment, bandPart: (lo, hi) => hi > leg.last.y - 8 ? MeshPart.garmentHip : MeshPart.garment);
  }

  static List<Vec3> _ringPoints(double y, double girth, double ratio) {
    final (a, bz) = ellipseFor(girth, ratio);
    return [
      for (var i = 0; i < 48; i++)
        Vec3(a * math.cos(2 * math.pi * i / 48), y, bz * math.sin(2 * math.pi * i / 48)),
    ];
  }

  static void _addHair(_Builder b, HairStyle hair, Vec3 c, Vec3 r, double shoulderY) {
    if (hair == HairStyle.none) return;
    // A cap over the top and back of the head, a little bigger than the head.
    final cap = Vec3(r.x * 1.08, r.y * 1.06, r.z * 1.08);
    b.ellipsoid(c, cap, MeshPart.hair, upperOnly: true);
    if (hair == HairStyle.long) {
      b.tube([
        _Ring(shoulderY + 2, r.x * 1.1, r.z * 0.5),
        _Ring(c.y, r.x * 1.1, r.z * 0.9),
      ], 0, c.z - r.z * 0.55, MeshPart.hair, capBottom: true);
    } else if (hair == HairStyle.bun) {
      b.ellipsoid(Vec3(c.x, c.y + r.y * 0.75, c.z - r.z * 0.8), Vec3(r.x * 0.45, r.x * 0.45, r.x * 0.45),
          MeshPart.hair, stacks: 6, slices: 10);
    }
  }
}

/// One ring of the body: an ellipse at height [y].
class _Ring {
  final double y;
  final double a; // half width
  final double b; // half depth

  const _Ring(this.y, this.a, this.b);

  factory _Ring.girth(double y, double girth, double depthRatio) {
    final (a, b) = AvatarMesh.ellipseFor(girth, depthRatio);
    return _Ring(y, a, b);
  }

  /// The ring at height [y], blended from the two rings around it in a list
  /// sorted from the bottom up. O(rings).
  static _Ring lerpAt(List<_Ring> rings, double y) {
    if (y <= rings.first.y) return _Ring(y, rings.first.a, rings.first.b);
    for (var i = 1; i < rings.length; i++) {
      final lo = rings[i - 1];
      final hi = rings[i];
      if (y <= hi.y) {
        final t = hi.y == lo.y ? 0.0 : (y - lo.y) / (hi.y - lo.y);
        return _Ring(y, lo.a + (hi.a - lo.a) * t, lo.b + (hi.b - lo.b) * t);
      }
    }
    return _Ring(y, rings.last.a, rings.last.b);
  }
}

class _Builder {
  final List<Vec3> points = [];
  final List<int> triangles = [];
  final List<MeshPart> parts = [];

  void _tri(int a, int b, int c, MeshPart part) {
    triangles
      ..add(a)
      ..add(b)
      ..add(c);
    parts.add(part);
  }

  /// Joins rings, listed from the bottom up, into a tube centred at (cx, cz).
  /// [keep] can leave out a band between two heights (skin under a garment),
  /// and [bandPart] can give each band its own part (fit map areas).
  void tube(List<_Ring> rings, double cx, double cz, MeshPart part,
      {bool capBottom = false,
      bool capTop = false,
      bool Function(double lo, double hi)? keep,
      MeshPart Function(double lo, double hi)? bandPart}) {
    const n = AvatarMesh._segments;
    final start = points.length;
    for (final r in rings) {
      for (var i = 0; i < n; i++) {
        final t = 2 * math.pi * i / n;
        points.add(Vec3(cx + r.a * math.cos(t), r.y, cz + r.b * math.sin(t)));
      }
    }
    _joinRings(start, rings, n, part, keep, bandPart);
    if (capBottom) _cap(start, n, rings.first.y, cx, cz, part);
    if (capTop) _cap(start + (rings.length - 1) * n, n, rings.last.y, cx, cz, part);
  }

  /// Like [tube], but each ring moves out sideways as it goes down, so the
  /// arm hangs slightly away from the body. [topY] is the shoulder height the
  /// drop is measured from; a sleeve passes the arm's own so it lines up.
  void armTube(List<_Ring> rings, double side, double topX, MeshPart part,
      {double? topY, bool Function(double lo, double hi)? keep}) {
    const n = AvatarMesh._segments;
    final start = points.length;
    final top = topY ?? rings.last.y;
    for (final r in rings) {
      final drop = (top - r.y).clamp(0, 200).toDouble();
      final cx = side * (topX + drop * 0.07);
      for (var i = 0; i < n; i++) {
        final t = 2 * math.pi * i / n;
        points.add(Vec3(cx + r.a * math.cos(t), r.y, r.b * math.sin(t)));
      }
    }
    _joinRings(start, rings, n, part, keep, null);
  }

  void _joinRings(int start, List<_Ring> rings, int n, MeshPart part, bool Function(double lo, double hi)? keep,
      MeshPart Function(double lo, double hi)? bandPart) {
    for (var k = 0; k < rings.length - 1; k++) {
      final yLo = rings[k].y;
      final yHi = rings[k + 1].y;
      if (keep != null && !keep(yLo, yHi)) continue;
      final band = bandPart == null ? part : bandPart(yLo, yHi);
      final lo = start + k * n;
      final hi = lo + n;
      for (var i = 0; i < n; i++) {
        final j = (i + 1) % n;
        _tri(lo + i, lo + j, hi + i, band);
        _tri(lo + j, hi + j, hi + i, band);
      }
    }
  }

  /// Turns every point added since [from] round [pivot]: first about the
  /// z axis (raising an arm out to the side), then about the x axis (swinging
  /// a limb forward or back). O(points turned).
  void rotateFrom(int from, Vec3 pivot, {double aboutZ = 0, double aboutX = 0}) {
    if (aboutZ == 0 && aboutX == 0) return;
    final cz = math.cos(aboutZ);
    final sz = math.sin(aboutZ);
    final cx = math.cos(aboutX);
    final sx = math.sin(aboutX);
    for (var i = from; i < points.length; i++) {
      final p = points[i] - pivot;
      final x1 = p.x * cz - p.y * sz;
      final y1 = p.x * sz + p.y * cz;
      final y2 = y1 * cx - p.z * sx;
      final z2 = y1 * sx + p.z * cx;
      points[i] = Vec3(pivot.x + x1, pivot.y + y2, pivot.z + z2);
    }
  }

  void _cap(int ringStart, int n, double y, double cx, double cz, MeshPart part) {
    final centre = points.length;
    points.add(Vec3(cx, y, cz));
    for (var i = 0; i < n; i++) {
      _tri(centre, ringStart + i, ringStart + (i + 1) % n, part);
    }
  }

  /// An egg shape with radii [r] round [c]. [upperOnly] keeps the top and
  /// back, for a hair cap.
  void ellipsoid(Vec3 c, Vec3 r, MeshPart part, {int stacks = 10, int slices = 16, bool upperOnly = false}) {
    final start = points.length;
    for (var i = 0; i <= stacks; i++) {
      final phi = math.pi * i / stacks; // 0 at the top
      for (var j = 0; j < slices; j++) {
        final theta = 2 * math.pi * j / slices;
        points.add(Vec3(
          c.x + r.x * math.sin(phi) * math.cos(theta),
          c.y + r.y * math.cos(phi),
          c.z + r.z * math.sin(phi) * math.sin(theta),
        ));
      }
    }
    final lastStack = upperOnly ? stacks ~/ 2 : stacks;
    for (var i = 0; i < lastStack; i++) {
      for (var j = 0; j < slices; j++) {
        final a = start + i * slices + j;
        final b = start + i * slices + (j + 1) % slices;
        final c2 = a + slices;
        final d = b + slices;
        if (upperOnly) {
          // Keep the cap off the front of the face area: skip points facing the viewer low down.
          final p = points[c2];
          if (i >= stacks ~/ 3 && p.z > c.z + r.z * 0.35) continue;
        }
        _tri(a, b, c2, part);
        _tri(b, d, c2, part);
      }
    }
  }
}

/// Turns the avatar and flattens it onto the screen (US-070), and shades it
/// with one light from the front left.
class AvatarProjector {
  /// Turn round the vertical axis, in radians.
  final double yaw;
  final double width;
  final double height;
  final double heightCm;

  AvatarProjector({required this.yaw, required this.width, required this.height, required this.heightCm});

  late final double _cos = math.cos(yaw);
  late final double _sin = math.sin(yaw);
  late final double scale = (height * 0.92) / heightCm;

  /// The point turned by [yaw]. O(1).
  Vec3 turn(Vec3 p) => Vec3(p.x * _cos + p.z * _sin, p.y, -p.x * _sin + p.z * _cos);

  /// Screen position of an already turned point: (x, y).
  (double, double) screen(Vec3 t) => (width / 2 + t.x * scale, height * 0.96 - t.y * scale);

  static const Vec3 _light = Vec3(-0.35, 0.45, 0.82);

  /// Brightness from 0.35 to 1 for a turned triangle, by how much it faces the light.
  static double shade(Vec3 a, Vec3 b, Vec3 c) {
    var n = (b - a).cross(c - a);
    final len = n.length;
    if (len == 0) return 0.6;
    if (n.z < 0) n = Vec3(-n.x, -n.y, -n.z); // face the viewer
    final d = n.dot(_light) / len;
    return 0.35 + 0.65 * math.min(1.0, math.max(0.0, d));
  }
}
