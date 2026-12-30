import 'dart:math' as math;
import 'dart:typed_data';

import 'body_fit.dart';

/// A new point part way along a triangle's side: a + (b - a) x t.
class Cut {
  final int a;
  final int b;
  final double t;
  const Cut(this.a, this.b, this.t);
}

/// A piece cut from a mesh along a smooth line, so a hem is a clean edge and
/// not a zigzag of whole triangles.
class ClippedMesh {
  /// The source of each point: a whole point (a == b, t == 0) or a cut one.
  final List<Cut> points;
  final Uint16List triangles;

  ClippedMesh._(this.points, this.triangles);

  int get count => points.length;

  /// Keeps the part where [phi] is above 0. O(points + triangles).
  factory ClippedMesh(List<int> source, Float64List phi) {
    final ids = Int32List(phi.length)..fillRange(0, phi.length, -1);
    final cutIds = <int, int>{};
    final points = <Cut>[];
    final triangles = <int>[];
    int whole(int i) {
      if (ids[i] < 0) {
        ids[i] = points.length;
        points.add(Cut(i, i, 0));
      }
      return ids[i];
    }

    int cut(int p, int q) {
      final a = math.min(p, q), b = math.max(p, q);
      return cutIds.putIfAbsent(a * phi.length + b, () {
        points.add(Cut(a, b, phi[a] / (phi[a] - phi[b])));
        return points.length - 1;
      });
    }

    final poly = <int>[];
    for (var i = 0; i + 2 < source.length; i += 3) {
      poly.clear();
      for (var k = 0; k < 3; k++) {
        final a = source[i + k], b = source[i + (k + 1) % 3];
        final ina = phi[a] > 0, inb = phi[b] > 0;
        if (ina) poly.add(whole(a));
        if (ina != inb) poly.add(cut(a, b));
      }
      for (var k = 1; k + 1 < poly.length; k++) {
        triangles
          ..add(poly[0])
          ..add(poly[k])
          ..add(poly[k + 1]);
      }
    }
    return ClippedMesh._(points, Uint16List.fromList(triangles));
  }

  /// Keeps everything, but cuts the triangles along the line where [phi] is
  /// 0, so a colour can change along a clean line. O(points + triangles).
  factory ClippedMesh.split(List<int> source, Float64List phi) {
    final points = [for (var i = 0; i < phi.length; i++) Cut(i, i, 0)];
    final cutIds = <int, int>{};
    final triangles = <int>[];
    final above = <int>[], below = <int>[];
    for (var i = 0; i + 2 < source.length; i += 3) {
      above.clear();
      below.clear();
      for (var k = 0; k < 3; k++) {
        final a = source[i + k], b = source[i + (k + 1) % 3];
        (phi[a] > 0 ? above : below).add(a);
        if ((phi[a] > 0) == (phi[b] > 0)) continue;
        final p = math.min(a, b), q = math.max(a, b);
        final id = cutIds.putIfAbsent(p * phi.length + q, () {
          points.add(Cut(p, q, phi[p] / (phi[p] - phi[q])));
          return points.length - 1;
        });
        above.add(id);
        below.add(id);
      }
      for (final poly in [above, below]) {
        for (var k = 1; k + 1 < poly.length; k++) {
          triangles.addAll([poly[0], poly[k], poly[k + 1]]);
        }
      }
    }
    return ClippedMesh._(points, Uint16List.fromList(triangles));
  }

  /// A value for every point, [size] numbers each, carried onto the cuts.
  Float32List carry(List<double> source, int size) {
    final out = Float32List(points.length * size);
    for (var i = 0; i < points.length; i++) {
      final c = points[i];
      for (var k = 0; k < size; k++) {
        final a = source[c.a * size + k];
        out[i * size + k] = c.t == 0 ? a : a + (source[c.b * size + k] - a) * c.t;
      }
    }
    return out;
  }
}

/// Each point's neighbours, for smoothing. A point on an open edge only
/// follows the edge, so hems stay clean.
class Neighbours {
  final Uint32List start;
  final Uint16List list;

  /// The points on an open edge.
  final Uint8List edge;

  Neighbours._(this.start, this.list, this.edge);

  /// O(triangles).
  factory Neighbours(List<int> triangles, int n) {
    final sides = <int>{};
    for (var i = 0; i + 2 < triangles.length; i += 3) {
      for (var k = 0; k < 3; k++) {
        sides.add(triangles[i + k] * n + triangles[i + (k + 1) % 3]);
      }
    }
    bool open(int s) => !sides.contains((s % n) * n + s ~/ n);
    final edge = Uint8List(n);
    for (final s in sides) {
      if (open(s)) edge[s ~/ n] = edge[s % n] = 1;
    }
    final links = List.generate(n, (_) => <int>{});
    for (final s in sides) {
      final a = s ~/ n, b = s % n;
      final along = open(s);
      if (edge[a] == 0 || along) links[a].add(b);
      if (edge[b] == 0 || along) links[b].add(a);
    }
    final start = Uint32List(n + 1);
    final list = <int>[];
    for (var i = 0; i < n; i++) {
      list.addAll(links[i]);
      start[i + 1] = list.length;
    }
    return Neighbours._(start, Uint16List.fromList(list), edge);
  }

  /// Moves every point part of the way to the average of its neighbours,
  /// [rounds] times. [size] is the numbers per point. O(rounds x sides).
  void smooth(Float32List v, int size, int rounds, {double by = 0.5}) {
    final n = start.length - 1;
    var from = Float32List.fromList(v);
    for (var r = 0; r < rounds; r++) {
      for (var i = 0; i < n; i++) {
        final s = start[i], e = start[i + 1];
        if (s == e) continue;
        for (var k = 0; k < size; k++) {
          var sum = 0.0;
          for (var j = s; j < e; j++) {
            sum += from[list[j] * size + k];
          }
          final old = from[i * size + k];
          v[i * size + k] = old + (sum / (e - s) - old) * by;
        }
      }
      from.setAll(0, v);
    }
  }
}

/// Moves cloth points outside the convex outline of the body, so a shirt
/// hangs across a hollow instead of clinging to it. [amount] is 0 to 1.
void bridge(Float32List v, int i, Outline outline, double amount) {
  if (amount <= 0) return;
  final x = v[3 * i], z = v[3 * i + 2] - outline.cz;
  final r = math.sqrt(x * x + z * z);
  final far = outline.at(v[3 * i + 1], math.atan2(x, z));
  final k = 1 + amount * (math.max(1.0, far / math.max(r, 1e-6)) - 1);
  v[3 * i] = x * k;
  v[3 * i + 2] = outline.cz + z * k;
}
