import 'dart:math' as math;
import 'dart:typed_data';

import '../models/measurements.dart';
import 'avatar_outfit.dart';
import 'body_fit.dart';
import 'body_model.dart';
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

/// Which colour a triangle is painted with. The shirt and shorts are the
/// avatar's own clothes. The garment parts are split by body area so the fit
/// map can colour each one (US-079).
enum MeshPart { skin, hair, shirt, shorts, garment, garmentChest, garmentWaist, garmentHip }

extension MeshPartArea on MeshPart {
  /// The body area a garment triangle covers, or null for skin, hair, the
  /// avatar's own clothes and garment parts away from the measured areas (sleeves, legs).
  String? get area => switch (this) {
        MeshPart.garmentChest => 'chest',
        MeshPart.garmentWaist => 'waist',
        MeshPart.garmentHip => 'hip',
        _ => null,
      };

  bool get isGarment => index >= MeshPart.garment.index;
}

/// A pose for the avatar (US-076), as joint angles in radians. The body
/// bends at its shoulders, elbows, hips and knees, each point following the
/// bones it belongs to, so posing costs O(points).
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

  /// Compared by value, so the same garment is only cut out once.
  @override
  bool operator ==(Object other) =>
      other is GarmentLayer &&
      other.garment == garment &&
      other.lengthCm == lengthCm &&
      other.sleeveCm == sleeveCm &&
      other.roomCm.length == roomCm.length &&
      roomCm.entries.every((e) => other.roomCm[e.key] == e.value);

  @override
  int get hashCode => Object.hash(
      garment, lengthCm, sleeveCm, Object.hashAllUnordered([for (final e in roomCm.entries) Object.hash(e.key, e.value)]));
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

  /// Compared by value, so the same person is only fitted once.
  @override
  bool operator ==(Object other) =>
      other is AvatarShape &&
      other.heightCm == heightCm &&
      other.chest == chest &&
      other.waist == waist &&
      other.hip == hip &&
      other.shoulder == shoulder &&
      other.inseam == inseam;

  @override
  int get hashCode => Object.hash(heightCm, chest, waist, hip, shoulder, inseam);
}

/// Hair styles for the avatar (US-071 AC3).
enum HairStyle { none, short, long, bun }

/// The last few results of a slow step, the oldest dropped first. O(size).
class _Recent<K, V> {
  final int size;
  final Map<K, V> _kept = {};

  _Recent(this.size);

  V get(K key, V Function() make) {
    final value = _kept.remove(key) ?? make();
    _kept[key] = value; // now the newest
    if (_kept.length > size) _kept.remove(_kept.keys.first);
    return value;
  }
}

/// A real human body with no face, made on the phone from the measurements
/// (US-069, US-071 AC1). It is always dressed.
///
/// There are three steps, and each one is kept so the next can run again
/// without it:
///  1. Fit: the body in BodyModel shaped to the measurements. Once a person.
///  2. Outfit: the clothes and hair cut out and laid over it. Once a garment.
///  3. Pose: the joints bent, O(points + triangles). Once a pose.
/// Turning the avatar runs none of them; see AvatarRenderer.
class AvatarMesh {
  final AvatarOutfit outfit;
  final AvatarPose pose;

  /// Points and their directions, x, y, z each, in cm with the feet on the
  /// floor.
  final Float32List positions;
  final Float32List normals;

  /// 1 for a triangle that a skirt covers in this pose, or null with no skirt.
  final Uint8List? hidden;

  /// How far the body was moved up or down to put the feet on the floor.
  final double floor;

  AvatarMesh._(this.outfit, this.pose, this.positions, this.normals, this.hidden, this.floor);

  static final _Recent<AvatarShape, BodyFit> _fits = _Recent(4);
  static final _Recent<(AvatarShape, HairStyle, GarmentLayer?), AvatarOutfit> _outfits = _Recent(6);

  // Working space for the bent body, used again for every pose.
  static Float32List _body = Float32List(0);
  static Float32List _bodyNormals = Float32List(0);

  double get heightCm => outfit.fit.height;

  int get triangleCount => outfit.triangles.length ~/ 3;

  /// Three indexes into [points] per triangle.
  List<int> get triangles => outfit.triangles;

  /// The part each triangle belongs to.
  List<MeshPart> get parts => outfit.parts;

  /// [positions] as points, for tests and simple uses.
  late final List<Vec3> points = [
    for (var i = 0; i < positions.length; i += 3) Vec3(positions[i], positions[i + 1], positions[i + 2]),
  ];

  /// The heights of the measured lines above the floor.
  late final Map<String, double> lineHeights = {
    'chest': outfit.fit.chestY - floor,
    'waist': outfit.fit.waistY - floor,
    'hip': outfit.fit.hipY - floor,
  };

  /// US-072: a ring round the bare body at the chest, waist and hip, just
  /// outside the skin.
  late final Map<String, List<Vec3>> rings = {
    for (final e in lineHeights.entries) e.key: _bodyRing(e.value),
  };

  List<Vec3> _bodyRing(double y) {
    final cz = outfit.fit.cz;
    const n = 96;
    final reach = Slice.reach(
        Slice.hull(Slice.cut(outfit.fit.points, BodyModel.instance.torsoTriangles, y + floor)), n, cz);
    return [
      for (var i = 0; i < n; i++) _around(i, n, reach[i] * 1.04, y, cz),
    ];
  }

  static Vec3 _around(int i, int n, double r, double y, double cz) {
    final a = -math.pi + 2 * math.pi * i / n;
    return Vec3(math.sin(a) * r, y, cz + math.cos(a) * r);
  }

  /// The measured lines as they are drawn: smooth loops outside the clothes
  /// in this pose. O(triangles), worked out the first time they are shown.
  late final Map<String, List<Vec3>> lines = {
    for (final e in lineHeights.entries) e.key: _outerRing(e.value),
  };

  late final Uint16List _torso = () {
    final t = outfit.triangles, arm = outfit.arm;
    final out = <int>[];
    for (var i = 0; i < t.length; i += 3) {
      if (hidden != null && hidden![i ~/ 3] == 1 || parts[i ~/ 3] == MeshPart.hair) continue;
      if (arm[t[i]] < 0.3 && arm[t[i + 1]] < 0.3 && arm[t[i + 2]] < 0.3) out.addAll([t[i], t[i + 1], t[i + 2]]);
    }
    return Uint16List.fromList(out);
  }();

  List<Vec3> _outerRing(double y) {
    final cz = outfit.fit.cz;
    const n = 96;
    final far = Float64List(n);
    for (final dy in const [-1.5, 0.0, 1.5]) {
      final r = Slice.reach(Slice.hull(Slice.cut(positions, _torso, y + dy)), n, cz);
      for (var i = 0; i < n; i++) {
        far[i] = math.max(far[i], r[i] + 0.7);
      }
    }
    return [for (var i = 0; i < n; i++) _around(i, n, far[i], y, cz)];
  }

  /// Points of each arm near a measured line, so the line can pass behind an
  /// arm that hangs in front of it. Two lists, one for each side.
  late final Map<String, List<List<Vec3>>> armsAt = {
    for (final e in lineHeights.entries)
      e.key: [
        for (final side in const [1.0, -1.0])
          [
            for (var i = 0; i < outfit.pointCount; i++)
              if (outfit.arm[i] > 0.6 && outfit.armSide[i] == side && (positions[3 * i + 1] - e.value).abs() < 2.5)
                Vec3(positions[3 * i], e.value, positions[3 * i + 2]),
          ],
      ],
  };

  /// The farthest any point is from the middle, so the avatar can turn all
  /// the way round without leaving the screen.
  late final double radius = () {
    var far = 0.0;
    for (var i = 0; i < positions.length; i += 3) {
      far = math.max(far, positions[i] * positions[i] + positions[i + 2] * positions[i + 2]);
    }
    return math.sqrt(far);
  }();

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

  /// The body fitted to [s], from the cache after the first time.
  static BodyFit fit(AvatarShape s) => _fits.get(
      s,
      () => BodyFit.build(
          height: s.heightCm, chest: s.chest, waist: s.waist, hip: s.hip, shoulder: s.shoulder, inseam: s.inseam));

  /// Builds the avatar, posed (US-076) and dressed. For try-on, [garment]
  /// takes the place of the matching piece of its own clothes (US-077).
  /// Needs BodyModel.load() to have finished.
  static AvatarMesh build(
    AvatarShape s, {
    HairStyle hair = HairStyle.short,
    AvatarPose pose = AvatarPose.standing,
    GarmentLayer? garment,
  }) {
    final outfit = _outfits.get((s, hair, garment), () => AvatarOutfit.build(fit(s), hair, garment));
    return _bend(outfit, pose, null);
  }

  /// The same person and clothes in another pose. [reuse] is an avatar no
  /// longer on screen whose lists can be written over, so moving into a pose
  /// makes no garbage.
  AvatarMesh withPose(AvatarPose pose, {AvatarMesh? reuse}) =>
      _bend(outfit, pose, reuse != null && !identical(reuse, this) && identical(reuse.outfit, outfit) ? reuse : null);

  /// Pushes the lower part of a loose shirt out round the swinging legs.
  /// O(points of the shirt + leg triangles).
  static void _drape(BodyFit fit, OutfitPiece piece, Float32List body, Float32List out) {
    final from = 3 * piece.at, to = 3 * (piece.at + piece.count);
    var low = double.infinity;
    for (var i = from; i < to; i += 3) {
      low = math.min(low, out[i + 1]);
    }
    final high = fit.waistY;
    if (low >= high - 2) return;
    final legs = Outline(body, BodyModel.instance.torsoTriangles, low - 0.5, high, fit.cz, rows: 12);
    for (var i = from; i < to; i += 3) {
      final y = out[i + 1];
      if (y >= high || piece.arm[(i - from) ~/ 3] > 0.3) continue;
      final x = out[i], z = out[i + 2] - fit.cz;
      final r = math.sqrt(x * x + z * z);
      final need = legs.at(y, math.atan2(x, z)) + 0.8 * smooth01((high - y) / 6);
      if (r >= need || r < 1e-6) continue;
      out[i] = x * need / r;
      out[i + 2] = fit.cz + z * need / r;
    }
  }

  static AvatarMesh _bend(AvatarOutfit o, AvatarPose pose, AvatarMesh? reuse) {
    final m = BodyModel.instance;
    final n = m.pointCount;
    if (_body.length != n * 3) {
      _body = Float32List(n * 3);
      _bodyNormals = Float32List(n * 3);
    }
    final body = _body, bodyNormals = _bodyNormals;
    final bones = o.fit.bones(
        raise: pose.armRaise, armSwing: pose.armSwing, legSwing: pose.legSwing, spread: o.armSpread);
    o.bodyBones.bend(o.fit.points, bones, body);
    computeNormals(body, m.triangles, bodyNormals);
    var floor = double.infinity;
    for (var i = 1; i < body.length; i += 3) {
      if (body[i] < floor) floor = body[i];
    }

    final p = reuse?.positions ?? Float32List(o.pointCount * 3);
    final d = reuse?.normals ?? Float32List(o.pointCount * 3);
    for (final piece in o.pieces) {
      final cuts = piece.cuts;
      if (cuts != null) {
        var at = 3 * piece.at;
        for (final c in cuts) {
          for (var k = 0; k < 3; k++, at++) {
            final a = 3 * c.a + k, b = 3 * c.b + k;
            p[at] = body[a] + (body[b] - body[a]) * c.t;
            d[at] = bodyNormals[a] + (bodyNormals[b] - bodyNormals[a]) * c.t;
          }
        }
        continue;
      }
      if (identical(piece, o.skirt?.piece)) {
        o.skirt!.shape(body, floor, p);
      } else if (piece.bones != null) {
        piece.bones!.bend(piece.rest, bones, p, piece.at);
        if (piece.hangs && pose.legSwing != 0) _drape(o.fit, piece, body, p);
      } else {
        p.setAll(3 * piece.at, piece.rest);
        d.setAll(3 * piece.at, piece.normals!);
        continue;
      }
      computeNormals(p, piece.triangles, d, at: piece.at, count: piece.count);
    }
    for (var i = 1; i < p.length; i += 3) {
      p[i] -= floor;
    }

    Uint8List? hidden;
    final skirt = o.skirt;
    if (skirt != null) {
      hidden = reuse?.hidden ?? Uint8List(o.parts.length);
      final line = skirt.hem + 3.5;
      final t = o.triangles;
      for (var i = 0; i < hidden.length; i++) {
        final under = o.underSkirt[i];
        hidden[i] = under == 2 ||
                under == 1 &&
                    p[3 * t[3 * i] + 1] > line &&
                    p[3 * t[3 * i + 1] + 1] > line &&
                    p[3 * t[3 * i + 2] + 1] > line
            ? 1
            : 0;
      }
    }
    return AvatarMesh._(o, pose, p, d, hidden, floor);
  }
}

/// Turns the avatar and flattens it onto the screen (US-070), seen from a
/// little over four body heights away so nearer parts look slightly larger.
class AvatarProjector {
  /// Turn round the vertical axis, in radians.
  final double yaw;
  final double width;
  final double height;
  final double heightCm;

  /// Space kept free at the right for labels.
  final double labelSpace;

  /// How high and how wide the avatar reaches in its pose, in cm.
  final double reachCm;
  final double? radiusCm;

  AvatarProjector({
    required this.yaw,
    required this.width,
    required this.height,
    required this.heightCm,
    this.labelSpace = 0,
    double? reachCm,
    this.radiusCm,
  }) : reachCm = reachCm ?? heightCm * 1.02;

  /// The view of [mesh] on a canvas of this size. The avatar and everything
  /// drawn over it use this, so they always line up.
  factory AvatarProjector.of(AvatarMesh mesh, double yaw, double width, double height, {double labelSpace = 0}) {
    final up = smooth01(mesh.pose.armRaise / AvatarPose.armsRaised.armRaise);
    return AvatarProjector(
      yaw: yaw,
      width: width,
      height: height,
      heightCm: mesh.heightCm,
      labelSpace: labelSpace,
      reachCm: mesh.heightCm * (1.02 + 0.24 * up),
      radiusCm: mesh.radius,
    );
  }

  /// The room labels need beside the avatar on a view this wide.
  static double labelSpaceFor(double width) => math.min(116, width * 0.3);

  late final double _cos = math.cos(yaw);
  late final double _sin = math.sin(yaw);

  /// Pixels per cm: as tall as fits, and never wider than the free space.
  late final double scale = () {
    final tall = height * 0.90 / reachCm;
    final r = radiusCm;
    return r == null ? tall : math.min(tall, (width - labelSpace) * 0.48 / (r * 1.06));
  }();

  late final double centreX = (width - labelSpace) / 2;
  late final double floorY = height * 0.955;

  /// How far away the viewer is, and at what height, in cm.
  late final double distance = heightCm * 4.2;
  late final double eye = heightCm * 0.55;

  /// The point turned by [yaw]. O(1).
  Vec3 turn(Vec3 p) => Vec3(p.x * _cos + p.z * _sin, p.y, -p.x * _sin + p.z * _cos);

  /// Screen position of an already turned point: (x, y).
  (double, double) screen(Vec3 t) {
    final k = scale * distance / (distance - t.z);
    return (centreX + t.x * k, floorY - (t.y - eye) * k - eye * scale);
  }
}
