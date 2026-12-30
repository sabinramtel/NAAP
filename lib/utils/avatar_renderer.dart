import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'avatar_mesh.dart';
import 'body_fit.dart';

/// The avatar's colours, as ARGB.
class AvatarColours {
  /// The clothes the avatar owns: a pale T-shirt and navy shorts.
  static const int shirt = 0xFFDBE2EF;
  static const int shorts = 0xFF1E2A52;

  final int skin;
  final int hair;
  final int? garment;

  /// Fit map colours for 'chest', 'waist' and 'hip', or null when it is off.
  final Map<String, int>? areas;

  const AvatarColours({required this.skin, required this.hair, this.garment, this.areas});

  @override
  bool operator ==(Object other) =>
      other is AvatarColours &&
      other.skin == skin &&
      other.hair == hair &&
      other.garment == garment &&
      other.areas?['chest'] == areas?['chest'] &&
      other.areas?['waist'] == areas?['waist'] &&
      other.areas?['hip'] == areas?['hip'];

  @override
  int get hashCode => Object.hash(skin, hair, garment, areas?['chest'], areas?['waist'], areas?['hip']);
}

/// Draws the avatar at any angle (US-070, US-073).
///
/// Each frame costs O(points + triangles): the points are turned and
/// flattened, triangles facing away are skipped, only the points still
/// needed are lit, and the rest are put in order from far to near with a
/// bucket sort, O(triangles + buckets), in place of an O(t log t) sort. All
/// lists are kept between frames, so turning makes no garbage in Dart.
class AvatarRenderer {
  static const int _buckets = 2048;
  static const int _steps = 1024;

  // Powers used by the lighting, looked up instead of worked out: O(1).
  static Float32List _table(double power) =>
      Float32List.fromList([for (var i = 0; i <= _steps + 1; i++) math.pow(math.min(1, i / _steps), power).toDouble()]);
  static final Float32List _soft = _table(1.15);
  static final Float32List _skinShine = _table(28);
  static final Float32List _clothShine = _table(12);
  static final Float32List _hairShine = _table(22);

  // Light directions, seen from the viewer: a key light from the upper left,
  // a cool fill from the right.
  static const double _kx = -0.4997, _ky = 0.5497, _kz = 0.6696;
  static const double _fx = 0.8452, _fy = 0.1690, _fz = 0.5071;
  static const double _hx = -0.2734, _hy = 0.3008, _hz = 0.9136;

  AvatarMesh? _mesh;
  AvatarColours? _colours;
  Object? _outfit;
  int _inside = 0; // the first inside-of-cloth point
  int _frame = 0;

  Float32List _base = Float32List(0); // r, g, b a point
  Uint8List _isHair = Uint8List(0);
  Float32List _xy = Float32List(0);
  Float32List _depth = Float32List(0);
  Int32List _argb = Int32List(0);
  Uint32List _lit = Uint32List(0); // the frame each point was last lit in
  Uint16List _kept = Uint16List(0);
  Uint16List _sorted = Uint16List(0);
  Float32List _keptDepth = Float32List(0);
  final Uint32List _counts = Uint32List(_buckets + 1);

  double _cos = 1, _sin = 0, _raised = 0;

  /// Triangles drawn in the last frame.
  int drawn = 0;

  void _prepare(AvatarMesh mesh, AvatarColours colours) {
    final o = mesh.outfit;
    if (!identical(o, _outfit)) {
      _outfit = o;
      _colours = null;
      final cloth = o.pointCount - o.insideStart;
      _inside = o.pointCount;
      final total = o.pointCount + cloth;
      assert(total < 65536);
      if (_depth.length < total) {
        _base = Float32List(o.pointCount * 3);
        _xy = Float32List(total * 2);
        _depth = Float32List(total);
        _argb = Int32List(total);
        _lit = Uint32List(total);
      }
      _isHair = Uint8List(o.pointCount);
      for (final p in o.pieces) {
        if (p.part == MeshPart.hair) _isHair.fillRange(p.at, p.at + p.count, 1);
      }
      if (_base.length < o.pointCount * 3) _base = Float32List(o.pointCount * 3);
      if (_kept.length < o.triangles.length) {
        _kept = Uint16List(o.triangles.length);
        _sorted = Uint16List(o.triangles.length);
        _keptDepth = Float32List(o.triangles.length ~/ 3);
      }
    }
    _mesh = mesh;
    if (colours == _colours) return;
    _colours = colours;
    // The plain colour of every point: O(points), only when a colour changes.
    for (final p in o.pieces) {
      final plain = switch (p.part) {
        MeshPart.skin => colours.skin,
        MeshPart.hair => colours.hair,
        MeshPart.shirt => AvatarColours.shirt,
        MeshPart.shorts => AvatarColours.shorts,
        _ => colours.garment ?? AvatarColours.shirt,
      };
      final areas = p.part == MeshPart.garment ? colours.areas : null;
      for (var i = p.at; i < p.at + p.count; i++) {
        for (var k = 0; k < 3; k++) {
          double channel(int argb) => ((argb >> (16 - 8 * k)) & 0xFF) / 255;
          var c = channel(plain);
          if (areas != null) {
            var rest = 1.0;
            var sum = 0.0;
            for (final (a, name) in const [(0, 'chest'), (1, 'waist'), (2, 'hip')]) {
              final fit = areas[name];
              if (fit == null) continue;
              final share = o.areas[3 * i + a];
              sum += share * channel(fit);
              rest -= share;
            }
            c = sum + math.max(0, rest) * c;
          }
          _base[3 * i + k] = c;
        }
      }
    }
  }

  /// Lights one point: soft key and fill lights, a rim of sky light and a
  /// small shine. [inside] is the darker inner face of cloth.
  void _light(int i, bool inside) {
    final mesh = _mesh!;
    final o = mesh.outfit;
    final n = mesh.normals;
    final flip = inside ? -1.0 : 1.0;
    final ax = n[3 * i], az = n[3 * i + 2];
    final nx = (ax * _cos + az * _sin) * flip;
    final ny = n[3 * i + 1] * flip;
    final nz = (-ax * _sin + az * _cos) * flip;
    final skin = i < o.pieces.first.count;
    final hair = _isHair[i] == 1;
    var ao = o.shadow[i];
    ao += (1 - ao) * 0.8 * _raised * o.opens[i];
    if (inside) ao = 0.75 + 0.2 * ao;

    double unit(double x) => x < 0 ? 0 : (x > 1 ? 1 : x);
    final d = _soft[(unit((nx * _kx + ny * _ky + nz * _kz + 0.25) / 1.25) * _steps).round()];
    final f = unit(nx * _fx + ny * _fy + nz * _fz);
    final up = 0.5 + 0.5 * ny;
    final edge = unit(1 - nz);
    final rim = edge * edge * edge * unit(ny * 0.5 + 0.6) * 0.13;
    final h = (unit(nx * _hx + ny * _hy + nz * _hz) * _steps).round();
    final shine = skin ? _skinShine[h] * 0.10 : _clothShine[h] * 0.035;
    final key = d * (skin ? 1.0 : 0.86) * (0.55 + 0.45 * ao);

    var r = _base[3 * i] * ((0.33 + 0.03 * up) * ao + key * 0.80 + f * 0.13 * ao) + shine + rim * 0.75;
    var g = _base[3 * i + 1] * ((0.33 + 0.05 * up) * ao + key * 0.76 + f * 0.15 * ao) + shine + rim * 0.85;
    var b = _base[3 * i + 2] * ((0.36 + 0.07 * up) * ao + key * 0.70 + f * 0.19 * ao) + shine + rim;
    if (skin) {
      // A little warmth where light turns to shade, as in real skin.
      final warm = unit(0.35 - (d - 0.28).abs()) * ao * _base[3 * i];
      r += warm * 0.055;
      g += warm * 0.018;
      b += warm * 0.004;
    } else if (hair) {
      // A band of shine across the strands, which run down the head.
      var tx = nx * ny, ty = ny * ny - 1, tz = nz * ny;
      final len = math.sqrt(tx * tx + ty * ty + tz * tz);
      if (len > 1e-6) {
        tx /= len;
        ty /= len;
        tz /= len;
      }
      final t = (tx * -0.25 + ty * 0.45 + tz * 0.86) / 1.0023;
      final s = _hairShine[(unit(1 - t * t) * _steps).round()] * unit(nz + 0.3) * ao;
      r += s * 70 / 255;
      g += s * 58 / 255;
      b += s * 50 / 255;
    }
    int byte(double x) => x <= 0 ? 0 : (x >= 1 ? 255 : (x * 255).round());
    final to = inside ? i - o.insideStart + _inside : i;
    _argb[to] = 0xFF000000 | byte(r) << 16 | byte(g) << 8 | byte(b);
  }

  /// The avatar as triangles ready to draw, or null if none face the viewer.
  ui.Vertices? render(AvatarMesh mesh, AvatarColours colours, AvatarProjector view) {
    _prepare(mesh, colours);
    final o = mesh.outfit;
    final n = o.pointCount;
    final p = mesh.positions;
    _frame++;
    _cos = math.cos(view.yaw);
    _sin = math.sin(view.yaw);
    _raised = smooth01(mesh.pose.armRaise / AvatarPose.armsRaised.armRaise);
    final far = view.distance, eye = view.eye;
    final cx = view.centreX, cy = view.floorY - eye * view.scale, scale = view.scale;
    final cloth = o.insideStart, shift = _inside - o.insideStart;

    for (var i = 0; i < n; i++) {
      final x = p[3 * i], y = p[3 * i + 1], z = p[3 * i + 2];
      final tz = -x * _sin + z * _cos;
      final k = scale * far / (far - tz);
      final sx = cx + (x * _cos + z * _sin) * k, sy = cy - (y - eye) * k;
      _depth[i] = tz;
      _xy[2 * i] = sx;
      _xy[2 * i + 1] = sy;
      if (i >= cloth) {
        _xy[2 * (i + shift)] = sx;
        _xy[2 * (i + shift) + 1] = sy;
      }
    }

    // Keep what faces the viewer. Two-sided pieces facing away show
    // their inside.
    final t = o.triangles, hidden = mesh.hidden;
    var kept = 0;
    var low = double.infinity, high = double.negativeInfinity;
    for (var i = 0; i < o.parts.length; i++) {
      if (hidden != null && hidden[i] == 1) continue;
      var a = t[3 * i], b = t[3 * i + 1], c = t[3 * i + 2];
      final area = (_xy[2 * b] - _xy[2 * a]) * (_xy[2 * c + 1] - _xy[2 * a + 1]) -
          (_xy[2 * b + 1] - _xy[2 * a + 1]) * (_xy[2 * c] - _xy[2 * a]);
      if (area == 0 || (area > 0 && a < cloth)) continue;
      final inside = area > 0;
      var depth = (_depth[a] + _depth[b] + _depth[c]) / 3 + o.bias[i];
      if (inside) depth -= 1.44;
      final add = inside ? shift : 0;
      for (final q in [a, b, c]) {
        if (_lit[q + add] != _frame) {
          _lit[q + add] = _frame;
          _light(q, inside);
        }
      }
      a += add;
      b += add;
      c += add;
      _kept[3 * kept] = a;
      _kept[3 * kept + 1] = b;
      _kept[3 * kept + 2] = c;
      _keptDepth[kept] = depth;
      if (depth < low) low = depth;
      if (depth > high) high = depth;
      kept++;
    }
    drawn = kept;
    if (kept == 0) return null;

    // Bucket sort, far to near: count, add up, then place.
    _counts.fillRange(0, _counts.length, 0);
    final per = (_buckets - 1) / math.max(1e-6, high - low);
    for (var i = 0; i < kept; i++) {
      _counts[((_keptDepth[i] - low) * per).toInt() + 1]++;
    }
    for (var i = 1; i <= _buckets; i++) {
      _counts[i] += _counts[i - 1];
    }
    for (var i = 0; i < kept; i++) {
      final to = 3 * _counts[((_keptDepth[i] - low) * per).toInt()]++;
      _sorted[to] = _kept[3 * i];
      _sorted[to + 1] = _kept[3 * i + 1];
      _sorted[to + 2] = _kept[3 * i + 2];
    }
    final total = n + (n - cloth);
    return ui.Vertices.raw(
      ui.VertexMode.triangles,
      Float32List.sublistView(_xy, 0, total * 2),
      colors: Int32List.sublistView(_argb, 0, total),
      indices: Uint16List.sublistView(_sorted, 0, kept * 3),
    );
  }
}
