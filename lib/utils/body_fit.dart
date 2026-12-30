import 'dart:math' as math;
import 'dart:typed_data';

import 'body_model.dart';

/// 0 below 0, 1 above 1, and a soft S between.
double smooth01(double t) {
  final x = t < 0 ? 0.0 : (t > 1 ? 1.0 : t);
  return x * x * (3 - 2 * x);
}

/// Straight lines between points, flat beyond the ends. O(points).
double interp(double x, List<double> xs, List<double> ys) {
  if (x <= xs.first) return ys.first;
  for (var i = 1; i < xs.length; i++) {
    if (x <= xs[i]) return ys[i - 1] + (ys[i] - ys[i - 1]) * (x - xs[i - 1]) / (xs[i] - xs[i - 1]);
  }
  return ys.last;
}

/// Level cuts through a mesh: what a tape measure round the body touches.
class Slice {
  Slice._();

  /// Where the triangles cross height [y], as x, z pairs. O(triangles).
  static List<double> cut(List<double> v, List<int> triangles, double y) {
    final out = <double>[];
    void edge(int a, int b) {
      final ya = v[3 * a + 1], yb = v[3 * b + 1];
      if ((ya - y) * (yb - y) >= 0) return;
      final t = (y - ya) / (yb - ya);
      out
        ..add(v[3 * a] + (v[3 * b] - v[3 * a]) * t)
        ..add(v[3 * a + 2] + (v[3 * b + 2] - v[3 * a + 2]) * t);
    }

    for (var i = 0; i + 2 < triangles.length; i += 3) {
      final a = triangles[i], b = triangles[i + 1], c = triangles[i + 2];
      edge(a, b);
      edge(b, c);
      edge(c, a);
    }
    return out;
  }

  /// The convex outline of x, z pairs, like a tape pulled tight.
  /// O(p log p) for p points.
  static List<double> hull(List<double> p) {
    final n = p.length ~/ 2;
    if (n < 3) return List.of(p);
    final order = List<int>.generate(n, (i) => i)
      ..sort((a, b) {
        final d = p[2 * a].compareTo(p[2 * b]);
        return d != 0 ? d : p[2 * a + 1].compareTo(p[2 * b + 1]);
      });
    double turn(int o, int a, int b) =>
        (p[2 * a] - p[2 * o]) * (p[2 * b + 1] - p[2 * o + 1]) - (p[2 * a + 1] - p[2 * o + 1]) * (p[2 * b] - p[2 * o]);
    List<int> half(Iterable<int> points) {
      final h = <int>[];
      for (final i in points) {
        while (h.length > 1 && turn(h[h.length - 2], h.last, i) <= 0) {
          h.removeLast();
        }
        h.add(i);
      }
      return h..removeLast();
    }

    return [
      for (final i in [...half(order), ...half(order.reversed)]) ...[p[2 * i], p[2 * i + 1]],
    ];
  }

  /// The distance round the body at height [y].
  static double girth(List<double> v, List<int> triangles, double y) {
    final h = hull(cut(v, triangles, y));
    var total = 0.0;
    for (var i = 0; i < h.length; i += 2) {
      final j = (i + 2) % h.length;
      final dx = h[j] - h[i], dz = h[j + 1] - h[i + 1];
      total += math.sqrt(dx * dx + dz * dz);
    }
    return total;
  }

  /// How far the outline [hull] reaches from (0, [cz]) in [count] directions,
  /// starting behind the body and going round. O(count x outline).
  static Float64List reach(List<double> hull, int count, double cz) {
    final out = Float64List(count);
    final n = hull.length ~/ 2;
    for (var k = 0; k < count; k++) {
      final angle = -math.pi + 2 * math.pi * k / count;
      final ux = math.sin(angle), uz = math.cos(angle);
      var far = 0.0;
      for (var i = 0; i < n; i++) {
        final j = (i + 1) % n;
        final ax = hull[2 * i], az = hull[2 * i + 1] - cz;
        final ex = hull[2 * j] - ax, ez = hull[2 * j + 1] - cz - az;
        final den = ux * ez - uz * ex;
        if (den.abs() < 1e-12) continue;
        final t = (ax * ez - az * ex) / den;
        final q = (ax * uz - az * ux) / den;
        if (t > far && q >= -1e-6 && q <= 1 + 1e-6) far = t;
      }
      out[k] = far;
    }
    return out;
  }
}

/// The outline of the torso at every height and angle, so cloth can bridge
/// hollows and hair can lie on the back. A lookup is O(1).
class Outline {
  static const int angles = 48;

  final int rows;
  final double low;
  final double high;
  final double cz;
  final List<Float64List> _reach;

  Outline(List<double> v, List<int> triangles, this.low, this.high, this.cz, {this.rows = 40})
      : _reach = [
          for (var i = 0; i < rows; i++)
            Slice.reach(Slice.hull(Slice.cut(v, triangles, low + (high - low) * i / (rows - 1))), angles, cz),
        ];

  double at(double y, double angle) {
    final i = ((y - low) / (high - low) * (rows - 1)).clamp(0.0, rows - 1.001).toDouble();
    final i0 = i.floor();
    return around(_reach[i0], angle) * (1 - (i - i0)) + around(_reach[i0 + 1], angle) * (i - i0);
  }

  /// One ring of [Slice.reach] read at any angle.
  static double around(Float64List ring, double angle) {
    final n = ring.length;
    final j = (angle + math.pi) / (2 * math.pi) * n;
    final j0 = j.floor();
    return ring[j0 % n] * (1 - (j - j0)) + ring[(j0 + 1) % n] * (j - j0);
  }
}

/// One person's body: the six shapes blended and scaled until the chest,
/// waist and hip match the measurements. O(points + triangles) with a small
/// constant (six rounds), done once per person and cached; turning or posing
/// never runs it again.
class BodyFit {
  final double height;

  /// 0 is the straight shape, 1 the curved one.
  final double shape;

  /// Below 0 is lighter than average for the height, above 0 heavier.
  final double weight;

  /// Points and joints at rest, in cm: x, y, z.
  final Float64List points;
  final Float64List joints;

  /// Heights of the measured lines, and of the crotch, in cm.
  final double chestY;
  final double waistY;
  final double hipY;
  final double crotch;

  BodyFit._(this.height, this.shape, this.weight, this.points, this.joints, this.chestY, this.waistY, this.hipY,
      this.crotch);

  double get cz => 0.012 * height;

  late final Outline outline = Outline(points, BodyModel.instance.torsoTriangles, crotch - 7, 0.985 * height, cz);

  late final Float32List normals = () {
    final out = Float32List(points.length);
    computeNormals(points, BodyModel.instance.triangles, out);
    return out;
  }();

  static BodyFit build({
    required double height,
    required double chest,
    required double waist,
    required double hip,
    required double shoulder,
    required double inseam,
  }) {
    final m = BodyModel.instance;
    final g = m.shapeGirths;
    final want = [chest / height, waist / height, hip / height];

    // Straight or curved, from how the hip compares with the chest.
    final straight = g[2] / g[0], curved = g[5] / g[3];
    final s = ((want[2] / want[0] - straight) / (curved - straight)).clamp(0.0, 1.0).toDouble();
    // Lighter or heavier, from the waist.
    double blend(int a, int b) => (1 - s) * g[a * 3 + 1] + s * g[b * 3 + 1];
    final average = blend(0, 1), heavy = blend(2, 4), light = blend(3, 5);
    final raw = want[1] > average ? (want[1] - average) / (heavy - average) : -(want[1] - average) / (light - average);
    final k = raw.clamp(-1.2, 1.5).toDouble();

    final u = k.abs();
    final mix = Float64List(6);
    mix[0] = (1 - s) * (1 - u);
    mix[1] = s * (1 - u);
    final to = k > 0 ? 2 : 3;
    mix[to] = (1 - s) * u;
    mix[to + 2] = s * u;

    final n3 = m.pointCount * 3;
    const j3 = BodyModel.jointCount * 3;
    final v = Float64List(n3), pv = Float64List(j3);
    for (var a = 0; a < 6; a++) {
      final f = mix[a];
      if (f == 0) continue;
      for (var i = 0; i < n3; i++) {
        v[i] += f * m.shapes[a * n3 + i] / 30000;
      }
      for (var i = 0; i < j3; i++) {
        pv[i] += f * m.joints[a * j3 + i];
      }
    }

    // Six rounds bring the three girths to within a hair of the tape.
    final f = [1.0, 1.0, 1.0];
    final x = Float64List(n3), q = Float64List(j3);
    for (var round = 0; round < 6; round++) {
      _radial(m, v, pv, f, shoulder / height, x, q);
      for (var l = 0; l < 3; l++) {
        f[l] *= want[l] / Slice.girth(x, m.torsoTriangles, BodyModel.levels[l]);
      }
    }
    _radial(m, v, pv, f, shoulder / height, x, q);

    // Longer or shorter legs, keeping the whole height.
    const cr = 0.47;
    final t = (inseam / height).clamp(cr - 0.035, cr + 0.035).toDouble();
    double lift(double y) => y < cr ? y * t / cr : t + (y - cr) * (1 - t) / (1 - cr);
    for (final list in [x, q]) {
      for (var i = 0; i < list.length; i += 3) {
        list[i] *= height;
        list[i + 1] = lift(list[i + 1]) * height;
        list[i + 2] *= height;
      }
    }
    return BodyFit._(height, s, k, x, q, lift(BodyModel.chestLevel) * height, lift(BodyModel.waistLevel) * height,
        lift(BodyModel.hipLevel) * height, t * height);
  }

  static double _curve(double y, List<double> ys, List<double> vs) {
    var out = vs[0];
    for (var i = 0; i + 1 < ys.length; i++) {
      if (y >= ys[i]) out = vs[i] + (vs[i + 1] - vs[i]) * smooth01((y - ys[i]) / (ys[i + 1] - ys[i]));
    }
    return out;
  }

  /// Widens or narrows the body round its middle by the factors [f] (chest,
  /// waist, hip), each leg round its own middle and each arm along itself.
  static void _radial(
      BodyModel m, Float64List v, Float64List pv, List<double> f, double shoulder, Float64List out, Float64List joints) {
    final c = f[0], w = f[1], p = f[2];
    const lowY = [0.04, 0.28], highY = [0.28, 0.478, 0.62, 0.745, 0.87];
    final low = [1 + (p - 1) * 0.15, 1 + (p - 1) * 0.45];
    final high = [1 + (p - 1) * 0.45, p, w, c, 1.0];
    const zy = [0.45, 0.62, 0.75, 0.85], zz = [0.02, 0.028, 0.02, 0.01];
    final legY = [pv[31], pv[25]], legX = [pv[30], pv[24]];
    final js = (shoulder / 0.258).clamp(0.93, 1.1).toDouble();
    final k = math.max(js, 1 + (c - 1) * 0.8);
    final thick = 1 + (c - 1) * 0.55;

    // The direction of each upper arm.
    final dir = Float64List(6);
    for (var side = 0; side < 2; side++) {
      final a = 3 * (4 + side), b = 3 * (6 + side);
      final dx = pv[b] - pv[a], dy = pv[b + 1] - pv[a + 1], dz = pv[b + 2] - pv[a + 2];
      final len = math.sqrt(dx * dx + dy * dy + dz * dz);
      dir[3 * side] = dx / len;
      dir[3 * side + 1] = dy / len;
      dir[3 * side + 2] = dz / len;
    }

    for (var i = 0; i < m.pointCount; i++) {
      final x = v[3 * i], y = v[3 * i + 1], z = v[3 * i + 2];
      final scale = y < 0.28 ? _curve(y, lowY, low) : _curve(y, highY, high);
      final zc = interp(y, zy, zz);
      var ox = x * scale, oy = y, oz = zc + (z - zc) * scale;
      if (m.leg[i] > 0.3) {
        final lx = x.sign * interp(y, legY, legX);
        final t = smooth01((0.47 - y) / 0.06);
        ox = ox * (1 - t) + (lx * p + (x - lx) * scale) * t;
      }
      final a = smooth01(m.arm[i]);
      if (a > 0) {
        var ax = 0.0, ay = 0.0, az = 0.0;
        if (x != 0) {
          final side = x > 0 ? 0 : 1;
          final j = 3 * (4 + side), d = 3 * side;
          final rx = x - pv[j], ry = y - pv[j + 1], rz = z - pv[j + 2];
          final along = rx * dir[d] + ry * dir[d + 1] + rz * dir[d + 2];
          final lx = along * dir[d], ly = along * dir[d + 1], lz = along * dir[d + 2];
          ax = pv[j] * k + lx + (rx - lx) * thick;
          ay = pv[j + 1] + ly + (ry - ly) * thick;
          az = pv[j + 2] + lz + (rz - lz) * thick;
        }
        ox = ox * (1 - a) + ax * a;
        oy = oy * (1 - a) + ay * a;
        oz = oz * (1 - a) + az * a;
      }
      final head = m.head[i];
      if (head > 0.5) {
        ox = x * head + ox * (1 - head);
        oy = y * head + oy * (1 - head);
        oz = z * head + oz * (1 - head);
      }
      out[3 * i] = ox;
      out[3 * i + 1] = oy;
      out[3 * i + 2] = oz;
    }

    joints.setAll(0, pv);
    for (final j in const [2, 3, 4, 5, 6, 7, 12, 13]) {
      joints[3 * j] *= k;
    }
    for (final j in const [8, 9, 10, 11]) {
      joints[3 * j] *= p;
    }
  }

  /// Where each of the 12 bones moves to for a pose: a 3 x 3 turn (by rows)
  /// and a shift, 12 numbers a bone. [spread] holds hanging arms farther from
  /// the sides. O(bones).
  Float64List bones({required double raise, required double armSwing, required double legSwing, double spread = 0}) {
    const id = [1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0];
    const deg = math.pi / 180;
    final rot = List<List<double>>.filled(12, id);
    final shift = List<List<double>>.filled(12, const [0.0, 0.0, 0.0]);
    List<double> joint(int j) => [joints[3 * j], joints[3 * j + 1], joints[3 * j + 2]];
    void child(int parent, int j, List<double> r) {
      final pivot = joint(j);
      final at = _apply(rot[parent], pivot);
      final turned = _times(rot[parent], r);
      final back = _apply(turned, pivot);
      rot[j] = turned;
      shift[j] = [for (var i = 0; i < 3; i++) at[i] + shift[parent][i] - back[i]];
    }

    final up = math.min(1.0, raise);
    child(0, 1, id);
    for (var i = 0; i < 2; i++) {
      final sd = i == 0 ? 1.0 : -1.0;
      final shoulder = joint(4 + i), elbow = joint(6 + i), wrist = joint(12 + i);
      final hang = math.atan2((elbow[0] - shoulder[0]).abs(), shoulder[1] - elbow[1]);
      final total = 9 * deg + spread * (1 - up) + raise - hang;
      final blade = math.max(0.0, raise - 0.5) * 0.33;
      child(0, 2 + i, _turnZ(sd * blade));
      child(2 + i, 4 + i, _times(_turnX(-sd * armSwing), _turnZ(sd * (total - blade))));
      final along = [for (var a = 0; a < 3; a++) wrist[a] - elbow[a]];
      child(
          4 + i,
          6 + i,
          _times(_times(_turnX(0.20 - armSwing.abs() * 0.75), _turnZ(-sd * 4 * deg * (1 - up))),
              _twist(along, sd * 0.55 * (1 - 0.6 * up))));
      final hip = joint(8 + i), knee = joint(10 + i);
      final splay = math.atan2((knee[0] - hip[0]).abs(), hip[1] - knee[1]) - 2.5 * deg;
      final swing = sd * legSwing;
      child(0, 8 + i, _times(_turnX(-swing), _turnZ(-sd * splay)));
      child(8 + i, 10 + i, _turnX(math.max(0.0, -swing) * 1.1 + legSwing.abs() * 0.15));
    }
    final out = Float64List(144);
    for (var b = 0; b < 12; b++) {
      out.setAll(b * 12, rot[b]);
      out.setAll(b * 12 + 9, shift[b]);
    }
    return out;
  }

  static List<double> _turnX(double a) {
    final c = math.cos(a), s = math.sin(a);
    return [1, 0, 0, 0, c, -s, 0, s, c];
  }

  static List<double> _turnZ(double a) {
    final c = math.cos(a), s = math.sin(a);
    return [c, -s, 0, s, c, 0, 0, 0, 1];
  }

  /// A turn by [a] about the direction [d].
  static List<double> _twist(List<double> d, double a) {
    final len = math.sqrt(d[0] * d[0] + d[1] * d[1] + d[2] * d[2]);
    final x = d[0] / len, y = d[1] / len, z = d[2] / len;
    final c = math.cos(a), s = math.sin(a), t = 1 - c;
    return [
      c + t * x * x, t * x * y - s * z, t * x * z + s * y, //
      t * x * y + s * z, c + t * y * y, t * y * z - s * x,
      t * x * z - s * y, t * y * z + s * x, c + t * z * z,
    ];
  }

  static List<double> _times(List<double> a, List<double> b) => [
        for (var i = 0; i < 3; i++)
          for (var j = 0; j < 3; j++) a[3 * i] * b[j] + a[3 * i + 1] * b[3 + j] + a[3 * i + 2] * b[6 + j],
      ];

  static List<double> _apply(List<double> a, List<double> p) =>
      [for (var i = 0; i < 3; i++) a[3 * i] * p[0] + a[3 * i + 1] * p[1] + a[3 * i + 2] * p[2]];
}

/// Each point's bones and weights with the zeros left out, so bending the
/// joints costs O(points x bones used), about two bones a point.
class BoneWeights {
  final Uint32List start;
  final Uint8List bone;
  final Float32List weight;

  BoneWeights._(this.start, this.bone, this.weight);

  /// From 12 weights a point.
  factory BoneWeights.from(Float32List dense) {
    final n = dense.length ~/ 12;
    final start = Uint32List(n + 1);
    final bone = <int>[], weight = <double>[];
    for (var i = 0; i < n; i++) {
      for (var b = 0; b < 12; b++) {
        final w = dense[12 * i + b];
        if (w > 0) {
          bone.add(b);
          weight.add(w);
        }
      }
      start[i + 1] = bone.length;
    }
    return BoneWeights._(start, Uint8List.fromList(bone), Float32List.fromList(weight));
  }

  /// Bends [rest] with [bones] into [out], starting at point [at].
  void bend(List<double> rest, Float64List bones, Float32List out, [int at = 0]) {
    final n = start.length - 1;
    for (var i = 0; i < n; i++) {
      final x = rest[3 * i], y = rest[3 * i + 1], z = rest[3 * i + 2];
      var ox = 0.0, oy = 0.0, oz = 0.0;
      for (var k = start[i]; k < start[i + 1]; k++) {
        final b = bone[k] * 12;
        final w = weight[k];
        ox += w * (bones[b] * x + bones[b + 1] * y + bones[b + 2] * z + bones[b + 9]);
        oy += w * (bones[b + 3] * x + bones[b + 4] * y + bones[b + 5] * z + bones[b + 10]);
        oz += w * (bones[b + 6] * x + bones[b + 7] * y + bones[b + 8] * z + bones[b + 11]);
      }
      final o = 3 * (at + i);
      out[o] = ox;
      out[o + 1] = oy;
      out[o + 2] = oz;
    }
  }
}

/// A soft direction for every point: the average of its triangles, larger
/// ones counting more. O(points + triangles). [pointAt] and [at] shift the
/// points read and written, for a part inside a larger list.
void computeNormals(List<double> v, List<int> triangles, Float32List out, {int at = 0, int? count}) {
  final n = count ?? v.length ~/ 3 - at;
  out.fillRange(3 * at, 3 * (at + n), 0);
  for (var i = 0; i + 2 < triangles.length; i += 3) {
    final a = 3 * (at + triangles[i]), b = 3 * (at + triangles[i + 1]), c = 3 * (at + triangles[i + 2]);
    final ux = v[b] - v[a], uy = v[b + 1] - v[a + 1], uz = v[b + 2] - v[a + 2];
    final wx = v[c] - v[a], wy = v[c + 1] - v[a + 1], wz = v[c + 2] - v[a + 2];
    final nx = uy * wz - uz * wy, ny = uz * wx - ux * wz, nz = ux * wy - uy * wx;
    for (final p in [a, b, c]) {
      out[p] += nx;
      out[p + 1] += ny;
      out[p + 2] += nz;
    }
  }
  normalise(out, at, n);
}

void normalise(Float32List v, int at, int count) {
  for (var o = 3 * at; o < 3 * (at + count); o += 3) {
    final len = math.sqrt(v[o] * v[o] + v[o + 1] * v[o + 1] + v[o + 2] * v[o + 2]);
    if (len > 1e-12) {
      v[o] /= len;
      v[o + 1] /= len;
      v[o + 2] /= len;
    }
  }
}
