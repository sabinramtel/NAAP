import 'dart:math' as math;
import 'dart:typed_data';

import 'avatar_mesh.dart';
import 'body_fit.dart';
import 'body_model.dart';
import 'cloth_mesh.dart';
import 'size_recommender.dart';

/// One piece of the avatar: the skin, a garment or the hair.
class OutfitPiece {
  final MeshPart part;
  final int count;
  final Uint16List triangles;

  /// At rest, in cm. Unused for the skin, which follows the whole body.
  final Float32List rest;

  /// How the piece bends with the joints, or null when it never does (hair).
  final BoneWeights? bones;
  final Float32List shadow;

  /// How far each triangle is brought forward when sorting, in cm, so cloth
  /// is drawn over the skin just under it.
  final double Function(int triangle)? biasOf;
  final double bias;

  /// Whether the inside can be seen too: a top at the collar and sleeves,
  /// and hair where it stands away from the head.
  final bool twoSided;

  /// Directions that never change, for hair.
  final Float32List? normals;

  /// A shirt worn loose, whose hem goes round the legs.
  final bool hangs;

  /// How much each point belongs to an arm.
  final Float32List arm;

  /// The skin's points as cuts of the whole body.
  final List<Cut>? cuts;

  /// Where the piece starts in the avatar's lists.
  int at = 0;

  OutfitPiece({
    required this.part,
    required this.count,
    required this.triangles,
    required this.rest,
    required this.shadow,
    required this.arm,
    required this.bias,
    this.bones,
    this.biasOf,
    this.twoSided = false,
    this.normals,
    this.hangs = false,
    this.cuts,
  });
}

/// The skirt of a dress. It hangs from the waist round both legs, so it is
/// shaped again for each pose: O(rows x (leg triangles + angles)).
class Skirt {
  static const int angles = 64;
  static const int rows = 20;

  final OutfitPiece piece;
  final BodyFit fit;

  /// Where it joins the top, where the hips are widest and the hem, in cm
  /// above the floor when standing.
  final double top;
  final double hem;

  /// The outline of the dress's top at the join, and just above it.
  final Float64List join;
  final Float64List above;
  final double hipLift;
  final double waistLift;

  late final Float64List _angle =
      Float64List.fromList([for (var j = 0; j < angles; j++) -math.pi + 2 * math.pi * j / angles]);

  Skirt(this.piece, this.fit, this.top, this.hem, this.join, this.above, this.hipLift, this.waistLift);

  static Uint16List grid() {
    final out = <int>[];
    for (var i = 0; i + 1 < rows; i++) {
      for (var j = 0; j < angles; j++) {
        final a = i * angles + j, b = i * angles + (j + 1) % angles;
        final c = a + angles, d = b + angles;
        out.addAll([a, c, b, b, c, d]);
      }
    }
    return Uint16List.fromList(out);
  }

  /// The height of row [i] on the body. Rows 0 and 1 lie on the top, so the
  /// shading runs on without a seam. The hem keeps its height above the
  /// floor, which is at [floor] in this pose.
  double _rowY(int i, double floor) =>
      i == 0 ? top + 3 : top + 1.5 + (hem + floor - top - 1.5) * (i - 1) / (rows - 2);

  void shape(Float32List body, double floor, Float32List out) {
    final o = fit.outline;
    final cz = fit.cz;
    final reach = List.generate(rows, (_) => Float64List(angles));
    final legs = BodyModel.instance.torsoTriangles;
    final hipRow = Float64List(angles);
    for (var j = 0; j < angles; j++) {
      hipRow[j] = o.at(fit.hipY, _angle[j]) + hipLift;
    }
    for (var i = 0; i < rows; i++) {
      final y = _rowY(i, floor);
      if (i < 2) {
        reach[i].setAll(0, i == 0 ? above : join);
        continue;
      }
      final posed = Slice.reach(Slice.hull(Slice.cut(body, legs, y)), angles, cz);
      final u = ((fit.hipY - y) / math.max(1.0, fit.hipY - hem - floor)).clamp(0.0, 1.0).toDouble();
      final down = smooth01((top + 1.5 - y) / 9);
      final hipShare = ((top - y) / math.max(1.0, top - fit.hipY)).clamp(0.0, 1.0).toDouble();
      final lift = waistLift + (hipLift - waistLift) * hipShare;
      for (var j = 0; j < angles; j++) {
        final a = _angle[j];
        double hang;
        if (y >= fit.hipY) {
          hang = o.at(y, a) + lift;
        } else {
          hang = hipRow[j] * (1 + 0.20 * u) * (1 + 0.03 * u * math.cos(a * 9));
        }
        final r = math.max(hang, posed[j] + 1.4 * down);
        reach[i][j] = join[j] * (1 - down) + r * down;
      }
    }
    // Pulled tight from the hip to a leg swung out: no row may jut out more
    // than its height lets it, so the cloth makes a tent and not a spike.
    for (var i = rows - 2; i > 2; i--) {
      final drop = (_rowY(i, floor) - _rowY(i + 1, floor)) * 0.62;
      for (var j = 0; j < angles; j++) {
        reach[i][j] = math.max(reach[i][j], reach[i + 1][j] - drop);
      }
    }
    // Rounds off corners between the legs without cutting into them.
    final soft = Float64List(angles);
    for (var i = 2; i < rows; i++) {
      final ring = reach[i];
      for (var pass = 0; pass < 10; pass++) {
        for (var j = 0; j < angles; j++) {
          final next = ring[(j + 1) % angles], last = ring[(j + angles - 1) % angles];
          soft[j] = math.max(ring[j] - 0.08, 0.5 * ring[j] + 0.25 * (next + last));
        }
        ring.setAll(0, soft);
      }
    }
    for (var i = 0; i < rows; i++) {
      final y = _rowY(i, floor);
      for (var j = 0; j < angles; j++) {
        final at = 3 * (piece.at + i * angles + j);
        out[at] = math.sin(_angle[j]) * reach[i][j];
        out[at + 1] = y;
        out[at + 2] = cz + math.cos(_angle[j]) * reach[i][j];
      }
    }
  }
}

/// A person dressed: the skin that shows, the clothes and the hair, all at
/// rest. Made once for each body, garment and hair style and then cached; a
/// pose only bends it.
///
/// The avatar always wears something. It has a pale T-shirt and navy shorts,
/// and a garment being tried on takes the place of the matching piece.
class AvatarOutfit {
  final BodyFit fit;
  final List<OutfitPiece> pieces;
  final Skirt? skirt;

  /// 1 for skin and shorts triangles a skirt can hide, and 2 for the band at
  /// the top of the skirt that is only there to shade the join.
  final Uint8List underSkirt;

  final int pointCount;
  final Uint16List triangles;
  final List<MeshPart> parts;
  final Float32List bias;
  final Float32List shadow;
  final Float32List arm;

  /// 1 for points on the avatar's left, -1 on its right.
  final Int8List armSide;

  /// How much each point shows the chest, waist and hip colours of a fit
  /// map, three numbers a point, blended where the areas meet.
  final Float32List areas;

  /// How much each point opens up to the light when the arms are raised:
  /// the armpits and the sides of the chest.
  final Float32List opens;

  /// How much farther the arms hang from the sides than usual, in radians,
  /// so they stay clear of a wide body or a full skirt.
  late final double armSpread = _spread();

  double _spread() {
    final cz = fit.cz;
    final torso = <int>[];
    for (var t = 0; t < triangles.length; t += 3) {
      if (parts[t ~/ 3] == MeshPart.hair) continue;
      if (arm[triangles[t]] < 0.3 && arm[triangles[t + 1]] < 0.3 && arm[triangles[t + 2]] < 0.3) {
        torso.addAll([triangles[t], triangles[t + 1], triangles[t + 2]]);
      }
    }
    final rest = Float32List(pointCount * 3);
    for (final p in pieces) {
      rest.setAll(3 * p.at, p.rest);
    }
    skirt?.shape(Float32List.fromList(fit.points), 0, rest);
    final around = Outline(rest, torso, 0.36 * fit.height, 0.74 * fit.height, cz, rows: 24);
    final j = fit.joints;
    // How thick the arm is at the elbow.
    var thick = 0.0, count = 0;
    final m = BodyModel.instance;
    for (var i = 0; i < m.pointCount; i++) {
      final x = fit.points[3 * i], y = fit.points[3 * i + 1], z = fit.points[3 * i + 2];
      if (m.arm[i] < 0.9 || x < 0) continue;
      final dx = j[18] - j[12], dy = j[19] - j[13], dz = j[20] - j[14];
      final len = math.sqrt(dx * dx + dy * dy + dz * dz);
      final ex = x - j[18], ey = y - j[19], ez = z - j[20];
      final along = (ex * dx + ey * dy + ez * dz) / len;
      if (along.abs() > 2.5) continue;
      thick += math.sqrt(math.max(0, ex * ex + ey * ey + ez * ez - along * along));
      count++;
    }
    final needed = count == 0 ? 5.0 : 1.1 * thick / count;
    for (var angle = 0.0; angle < 0.7; angle += 0.02) {
      final b = fit.bones(raise: 0, armSwing: 0, legSwing: 0, spread: angle);
      var clear = true;
      // Down the forearm, from the elbow to the knuckles.
      for (var k = 0; k <= 6; k++) {
        final t = 1.4 * k / 6;
        final x = j[18] + (j[36] - j[18]) * t, y = j[19] + (j[37] - j[19]) * t, z = j[20] + (j[38] - j[20]) * t;
        const o = 6 * 12;
        final px = b[o] * x + b[o + 1] * y + b[o + 2] * z + b[o + 9];
        final py = b[o + 3] * x + b[o + 4] * y + b[o + 5] * z + b[o + 10];
        final pz = b[o + 6] * x + b[o + 7] * y + b[o + 8] * z + b[o + 11] - cz;
        if (math.sqrt(px * px + pz * pz) < around.at(py, math.atan2(px, pz)) + needed) clear = false;
      }
      if (clear) return angle;
    }
    return 0.7;
  }

  /// Points of the two-sided pieces are listed last, from here, so their
  /// inside can reuse them.
  final int insideStart;

  AvatarOutfit._(this.fit, this.pieces, this.skirt, this.underSkirt, this.pointCount, this.triangles, this.parts,
      this.bias, this.shadow, this.arm, this.armSide, this.areas, this.opens, this.insideStart);

  late final BoneWeights bodyBones = BoneWeights.from(BodyModel.instance.weights);

  static const double _layer = 0.9;

  /// How wide the fit map's colours blend, in cm, and where a sleeve starts,
  /// as a share of the arm.
  static const double _blend = 1.2;
  static const double _armLine = 0.42;
  static const double _armBlend = 0.12;

  factory AvatarOutfit.build(BodyFit fit, HairStyle hair, GarmentLayer? garment) {
    final m = BodyModel.instance;
    final n = m.pointCount;
    final h = fit.height;
    final v = fit.points;
    final kind = garment?.garment;
    final shoulderY = 0.815 * h;
    final isDress = kind == Garment.dress;
    final isJeans = kind == Garment.jeans;

    // Distances along the arm and from the neck opening.
    final along = Float64List(n)..fillRange(0, n, -99);
    final j = fit.joints;
    double alongArm(double x, double y, double z) {
      final a = 3 * (x > 0 ? 4 : 5), b = a + 6;
      final dx = j[b] - j[a], dy = j[b + 1] - j[a + 1], dz = j[b + 2] - j[a + 2];
      final len = math.sqrt(dx * dx + dy * dy + dz * dz);
      return ((x - j[a]) * dx + (y - j[a + 1]) * dy + (z - j[a + 2]) * dz) / len;
    }

    // Forearms and hands hang in front of the clothes beside them.
    double forward(double along) => 5 * smooth01((along - 0.14 * h) / (0.1 * h));
    final neck = Float64List(n);
    for (var i = 0; i < n; i++) {
      final x = v[3 * i], y = v[3 * i + 1], z = v[3 * i + 2];
      if (m.arm[i] > 0.02 && x != 0) along[i] = alongArm(x, y, z);
      final rx = x / (h * 0.043), rz = (z - h * 0.008) / (h * 0.05);
      final r = math.sqrt(rx * rx + rz * rz);
      neck[i] = m.head[i] > 0.6 ? -1 : math.max(0.822 * h - y, math.min((r - 1) * h * 0.043, 0.868 * h - y));
    }

    // The top: the T-shirt, the garment, or the upper half of a dress.
    final wornTop = garment != null && !isJeans;
    final wrist = alongArm(j[36], j[37], j[38]);
    final sleeve = math.min(wrist, !wornTop ? 21.0 * h / 170 : (garment.sleeveCm > 0 ? garment.sleeveCm : 2.5));
    final waistband = fit.waistY * 0.985;
    final skirtTop = waistband - 0.02 * h;
    final dressHem = isDress ? (shoulderY - garment!.lengthCm).clamp(0.05 * h, skirtTop - 0.08 * h).toDouble() : 0.0;
    final double topHem;
    if (isDress) {
      topHem = skirtTop;
    } else if (isJeans) {
      topHem = waistband - 0.03 * h; // tucked in, so the waist and hip show
    } else {
      final length = wornTop ? garment.lengthCm : 58 * h / 170;
      topHem = math.max(shoulderY - length, fit.crotch + 2.5);
    }
    final top = Float64List(n), bottom = Float64List(n);
    final shortsHem = fit.crotch * 0.66;
    final bottomHem = isJeans ? math.max(0.03 * h, fit.crotch - garment!.lengthCm) : shortsHem;
    // A short dress is worn over the shorts.
    final hasBottom = !isDress || dressHem > shortsHem - 2;
    for (var i = 0; i < n; i++) {
      final y = v[3 * i + 1];
      top[i] = math.min(math.min(y - topHem, math.max(sleeve - along[i], (0.45 - m.arm[i]) * 10)), neck[i]);
      bottom[i] = !hasBottom || m.arm[i] > 0.3 ? -1 : math.min(waistband - y, y - bottomHem);
    }

    // Hair starts at the hairline.
    final cap = Float64List(n);
    const lineZ = [-0.055, -0.02, 0.012, 0.03, 0.055], lineY = [0.888, 0.906, 0.936, 0.956, 0.968];
    for (var i = 0; i < n; i++) {
      final z = (v[3 * i + 2] - 0.006 * h) / h;
      cap[i] = m.head[i] > 0.5 ? v[3 * i + 1] - interp(z, lineZ, lineY) * h : -1;
    }

    final pieces = <OutfitPiece>[];

    // The skin, left out where clothes and hair cover it.
    final shows = Float64List(n);
    for (var i = 0; i < n; i++) {
      final covered = math.max(top[i], bottom[i]);
      shows[i] = math.min(1.0 - covered, hair == HairStyle.none ? 99.0 : 6 - cap[i]);
    }
    final skin = ClippedMesh(m.triangles, shows);
    final skinShadow = skin.carry(m.shadow, 1);
    if (hair != HairStyle.none) {
      final hh = skin.carry(cap, 1);
      for (var i = 0; i < skin.count; i++) {
        skinShadow[i] *= 1 - 0.55 * (1 + hh[i] / (0.012 * h)).clamp(0.0, 1.0);
      }
    }
    final hand = skin.carry(along, 1);
    pieces.add(OutfitPiece(
      part: MeshPart.skin,
      count: skin.count,
      triangles: skin.triangles,
      rest: skin.carry(v, 3),
      shadow: skinShadow,
      arm: skin.carry(m.arm, 1),
      bias: 0,
      biasOf: (t) =>
          forward([for (var k = 0; k < 3; k++) hand[skin.triangles[3 * t + k]]].reduce(math.min)),
      cuts: skin.points,
    ));

    if (hair != HairStyle.none) _hair(pieces, fit, cap, hair, garment);

    // Room between the body and the cloth, as a distance out from the skin.
    final double Function(double) baseRoom = _room(fit, const {'chest': 7, 'waist': 10, 'hip': 5});
    final double Function(double) wornRoom = garment == null ? baseRoom : _room(fit, garment.roomCm);
    final topRoom = wornTop ? wornRoom : baseRoom;

    OutfitPiece cloth(Float64List phi, MeshPart part, double Function(int) liftOf, int rounds, double bias,
        double Function(double y, double arm) stretch, int softness,
        {bool hangs = false}) {
      final cut = ClippedMesh(m.triangles, phi);
      final lifts = Float64List(n);
      for (var i = 0; i < n; i++) {
        lifts[i] = liftOf(i);
      }
      var x = cut.carry(v, 3);
      final out = cut.carry(fit.normals, 3);
      final lift = cut.carry(lifts, 1);
      var arm = cut.carry(m.arm, 1);
      var weights = cut.carry(m.weights, 12);
      var shadow = cut.carry(m.shadow, 1);
      final links = Neighbours(cut.triangles, cut.count);
      // Cloth bends more gently than skin, so a hem stays a smooth line.
      links.smooth(weights, 12, softness);
      if (hangs) {
        // A shirt hangs from the chest, so most of a thigh's swing is left
        // out here; AvatarMesh then pushes the hem out round the legs.
        for (var i = 0; i < cut.count; i++) {
          for (var b = 8; b < 12; b++) {
            final moved = weights[12 * i + b] * 0.9;
            weights[12 * i + b] -= moved;
            weights[12 * i] += moved;
          }
        }
      }
      // The body's baked shadow has creases that cloth would hide.
      links.smooth(shadow, 1, hangs ? 30 : 4);
      links.smooth(x, 3, rounds);
      for (var i = 0; i < cut.count; i++) {
        bridge(x, i, fit.outline, stretch(x[3 * i + 1], arm[i]));
      }
      // Below the waist cloth stands out sideways, never down between the legs.
      for (var i = 0; i < cut.count; i++) {
        if (arm[i] < 0.3) out[3 * i + 1] *= smooth01((x[3 * i + 1] - fit.waistY) / (0.06 * h));
      }
      links.smooth(out, 3, 6);
      normalise(out, 0, cut.count);
      for (var i = 0; i < cut.count; i++) {
        final l = math.max(lift[i], 0.35);
        for (var k = 0; k < 3; k++) {
          x[3 * i + k] += out[3 * i + k] * l;
        }
        shadow[i] = math.pow(shadow[i], 0.7).toDouble();
      }
      // Pulls the cloth taut over creases left in the body under it.
      links.smooth(x, 3, 4);
      var triangles = cut.triangles;
      if (part == MeshPart.garment) {
        // Cut where the fit map's colours meet, for clean lines.
        void split(double Function(int i) phi) {
          final parted = ClippedMesh.split(triangles, Float64List.fromList([for (var i = 0; i < arm.length; i++) phi(i)]));
          triangles = parted.triangles;
          x = parted.carry(x, 3);
          weights = parted.carry(weights, 12);
          shadow = parted.carry(shadow, 1);
          arm = parted.carry(arm, 1);
        }

        for (final line in [(fit.chestY + fit.waistY) / 2, (fit.waistY + fit.hipY) / 2]) {
          split((i) => x[3 * i + 1] - line + _blend / 2);
          split((i) => x[3 * i + 1] - line - _blend / 2);
        }
        if (!isJeans) {
          split((i) => arm[i] - _armLine);
          split((i) => arm[i] - _armLine - _armBlend);
        }
      }
      return OutfitPiece(
        part: part,
        count: arm.length,
        triangles: triangles,
        rest: x,
        bones: BoneWeights.from(weights),
        shadow: shadow,
        arm: arm,
        bias: bias * _layer,
        biasOf: (t) {
          final i = triangles[3 * t];
          if (arm[i] < 0.6) return bias * _layer;
          return bias * _layer + forward(alongArm(x[3 * i], x[3 * i + 1], x[3 * i + 2]));
        },
        twoSided: !isJeans && part == MeshPart.garment || part == MeshPart.shirt,
        hangs: hangs,
      );
    }

    double hollow(double y, double arm) => smooth01((0.3 - arm) / 0.3) * smooth01((0.80 * h - y) / (0.05 * h));

    if (hasBottom) {
      final phi = Float64List(n);
      for (var i = 0; i < n; i++) {
        phi[i] = isJeans ? bottom[i] : math.min(bottom[i], 7 - top[i]);
      }
      final legRoom = math.max(0.0, wornRoom(fit.hipY)) * 0.6;
      pieces.add(cloth(
        phi,
        isJeans ? MeshPart.garment : MeshPart.shorts,
        (i) {
          if (!isJeans) return m.leg[i] > 0.4 ? 0.9 : 0.7;
          return m.leg[i] > 0.4 ? 0.9 + legRoom : 0.9 + math.max(0.0, wornRoom(v[3 * i + 1]));
        },
        4,
        isJeans ? 3 : 1.6,
        (y, arm) => isJeans ? hollow(y, arm) * smooth01((y - fit.crotch - 3) / 8) : 0,
        2,
      ));
    }
    final body = cloth(
      top,
      wornTop ? MeshPart.garment : MeshPart.shirt,
      (i) {
        if (m.arm[i] > 0.3) return 1;
        final y = v[3 * i + 1];
        // Even a tight top goes over the shorts.
        final room = math.max(0.8 + topRoom(y), 1.3 * smooth01((fit.waistY + 2 - y) / 4));
        // Gathered in under the waistband of jeans.
        return isJeans ? 0.4 + (room - 0.4) * smooth01((y - waistband - 0.5) / (0.06 * h)) : room;
      },
      8,
      isJeans ? 1.6 : 3,
      hollow,
      24,
      hangs: !isDress && !isJeans,
    );
    pieces.add(body);

    Skirt? skirt;
    if (isDress) {
      final torso = <int>[];
      for (var i = 0; i < body.triangles.length; i += 3) {
        final t = body.triangles;
        if (body.arm[t[i]] < 0.3 && body.arm[t[i + 1]] < 0.3 && body.arm[t[i + 2]] < 0.3) {
          torso.addAll([t[i], t[i + 1], t[i + 2]]);
        }
      }
      Float64List ring(double y) =>
          Slice.reach(Slice.hull(Slice.cut(body.rest, torso, y)), Skirt.angles, fit.cz);
      final join = ring(skirtTop + 1.5), above = ring(skirtTop + 3);
      // The top's lower edge tucks in behind the skirt.
      for (var i = 0; i < body.count; i++) {
        if (body.arm[i] > 0.3) continue;
        final tuck = 1 - 0.05 * smooth01((skirtTop + 1.4 - body.rest[3 * i + 1]) / 1.2);
        body.rest[3 * i] *= tuck;
        body.rest[3 * i + 2] = fit.cz + (body.rest[3 * i + 2] - fit.cz) * tuck;
      }
      const count = Skirt.rows * Skirt.angles;
      final dark = Float32List(count);
      for (var i = 0; i < count; i++) {
        dark[i] = 0.97 - 0.25 * (i ~/ Skirt.angles) / (Skirt.rows - 1);
      }
      // At the join the skirt takes the shade of the top, then fades to its own.
      for (var j = 0; j < Skirt.angles; j++) {
        final a = -math.pi + 2 * math.pi * j / Skirt.angles;
        var best = double.infinity, shade = dark[j];
        for (final i in torso) {
          final dy = body.rest[3 * i + 1] - skirtTop - 1.5;
          if (dy.abs() > 4) continue;
          final turn = math.atan2(body.rest[3 * i], body.rest[3 * i + 2] - fit.cz) - a;
          final off = (1 - math.cos(turn)) * 200 + dy * dy * 0.1;
          if (off < best) {
            best = off;
            shade = body.shadow[i];
          }
        }
        for (var row = 0; row < 8; row++) {
          final i = row * Skirt.angles + j;
          dark[i] = shade + (dark[i] - shade) * smooth01((row - 1) / 6);
        }
      }
      final piece = OutfitPiece(
        part: MeshPart.garment,
        count: count,
        triangles: Skirt.grid(),
        rest: Float32List(count * 3),
        shadow: dark,
        arm: Float32List(count),
        bias: 4 * _layer,
      );
      pieces.add(piece);
      skirt = Skirt(piece, fit, skirtTop, dressHem, join, above,
          0.8 + math.max(0.0, wornRoom(fit.hipY)), 0.8 + math.max(0.0, wornRoom(skirtTop)));
    }

    return _join(fit, pieces, skirt);
  }

  /// Puts the pieces in one list each of points and triangles, once.
  static AvatarOutfit _join(BodyFit fit, List<OutfitPiece> pieces, Skirt? skirt) {
    // The skin first, then the pieces seen from one side, then the rest.
    pieces = [...pieces.where((p) => !p.twoSided), ...pieces.where((p) => p.twoSided)];
    var points = 0, corners = 0, insideStart = -1;
    for (final p in pieces) {
      if (p.twoSided && insideStart < 0) insideStart = points;
      p.at = points;
      points += p.count;
      corners += p.triangles.length;
    }
    final triangles = Uint16List(corners);
    final parts = List<MeshPart>.filled(corners ~/ 3, MeshPart.skin);
    final bias = Float32List(corners ~/ 3);
    final under = Uint8List(corners ~/ 3);
    final shadow = Float32List(points), arm = Float32List(points), areas = Float32List(points * 3);
    final side = Int8List(points), opens = Float32List(points);
    final armX = fit.joints[12];

    // The fit map's areas meet half way between the measured lines.
    final upper = (fit.chestY + fit.waistY) / 2, lower = (fit.waistY + fit.hipY) / 2;
    const soft = _blend;
    var c = 0;
    for (final p in pieces) {
      shadow.setAll(p.at, p.shadow);
      arm.setAll(p.at, p.arm);
      for (var i = 0; i < p.count; i++) {
        side[p.at + i] = p.rest[3 * i] >= 0 ? 1 : -1;
        if (p.part != MeshPart.hair) {
          opens[p.at + i] = smooth01((p.rest[3 * i].abs() / armX - 0.45) / 0.35) *
              smooth01((p.rest[3 * i + 1] - fit.crotch - 5) / 10);
        }
      }
      if (p.part == MeshPart.garment) {
        for (var i = 0; i < p.count; i++) {
          final y = identical(p, skirt?.piece) ? skirt!._rowY(i ~/ Skirt.angles, 0) : p.rest[3 * i + 1];
          final torso = smooth01((_armLine + _armBlend - p.arm[i]) / _armBlend);
          final chest = smooth01((y - upper) / soft + 0.5);
          final hip = 1 - smooth01((y - lower) / soft + 0.5);
          final leg = smooth01((fit.crotch - 3 - y) / soft + 0.5);
          final o = 3 * (p.at + i);
          areas[o] = torso * chest;
          areas[o + 1] = torso * (1 - chest) * (1 - hip);
          areas[o + 2] = torso * hip * (1 - leg);
        }
      }
      for (var t = 0; t < p.triangles.length; t += 3, c += 3) {
        final i = p.at + p.triangles[t], j = p.at + p.triangles[t + 1], k = p.at + p.triangles[t + 2];
        triangles[c] = i;
        triangles[c + 1] = j;
        triangles[c + 2] = k;
        bias[c ~/ 3] = p.biasOf?.call(t ~/ 3) ?? p.bias;
        var part = p.part;
        if (part == MeshPart.garment) {
          double share(int a) => areas[3 * i + a] + areas[3 * j + a] + areas[3 * k + a];
          final chest = share(0), waist = share(1), hip = share(2);
          if (chest + waist + hip > 1.5) {
            part = chest >= waist && chest >= hip
                ? MeshPart.garmentChest
                : (waist >= hip ? MeshPart.garmentWaist : MeshPart.garmentHip);
          }
        } else if (skirt != null && (part == MeshPart.skin || part == MeshPart.shorts)) {
          bool low(int a) => p.arm[a] < 0.3 && p.rest[3 * a + 1] < skirt.top + 4;
          if (low(p.triangles[t]) && low(p.triangles[t + 1]) && low(p.triangles[t + 2])) under[c ~/ 3] = 1;
        }
        if (skirt != null && identical(p, skirt.piece) && t < Skirt.angles * 6) under[c ~/ 3] = 2;
        parts[c ~/ 3] = part;
      }
    }
    return AvatarOutfit._(fit, pieces, skirt, under, points, triangles, parts, bias, shadow, arm, side, areas, opens, insideStart);
  }

  /// The room at each height as a distance out from the body, blended
  /// between the areas the shop's chart gives. An area it leaves out takes
  /// its neighbour's room, or a little ease.
  static double Function(double) _room(BodyFit fit, Map<String, double> room) {
    final hip = room['hip'], waist = room['waist'], chest = room['chest'];
    final h = hip ?? waist ?? chest ?? 4.0;
    final w = waist ?? ((hip != null && chest != null) ? (hip + chest) / 2 : (hip ?? chest ?? 4.0));
    final c = chest ?? waist ?? hip ?? 4.0;
    final ys = [fit.hipY, fit.waistY, fit.chestY], rooms = [h, w, c];
    return (y) => interp(y, ys, rooms) / (2 * math.pi);
  }

  static void _hair(List<OutfitPiece> pieces, BodyFit fit, Float64List cap, HairStyle style, GarmentLayer? garment) {
    final m = BodyModel.instance;
    final h = fit.height;
    final cut = ClippedMesh(m.triangles, cap);
    final p = cut.carry(fit.points, 3);
    final out = cut.carry(fit.normals, 3);
    final over = cut.carry(cap, 1);
    final shadow = cut.carry(m.shadow, 1);
    final links = Neighbours(cut.triangles, cut.count);
    links.smooth(p, 3, 3);
    for (var i = 0; i < cut.count; i++) {
      final thick = smooth01(over[i] / (h * 0.03)) * h * 0.007 +
          0.22 +
          out[3 * i + 1].clamp(0.0, 1.0) * h * 0.0135 * smooth01(over[i] / (h * 0.045));
      for (var k = 0; k < 3; k++) {
        p[3 * i + k] += out[3 * i + k] * thick;
      }
      shadow[i] = math.min(1, shadow[i] * 0.5 + 0.5);
    }
    links.smooth(p, 3, 2);
    pieces.add(OutfitPiece(
      part: MeshPart.hair,
      count: cut.count,
      triangles: cut.triangles,
      rest: p,
      shadow: shadow,
      arm: Float32List(cut.count),
      bias: 3 * _layer,
      twoSided: true,
      normals: _facing(p, cut.triangles),
    ));
    if (style == HairStyle.long) pieces.add(_longHair(fit, garment, pieces.last));
    if (style == HairStyle.bun) pieces.add(_bun(h));
  }

  /// A sheet of hair with an outside, an inside and closed edges, lying on
  /// the back over the shirt.
  static OutfitPiece _longHair(BodyFit fit, GarmentLayer? garment, OutfitPiece cap) {
    final h = fit.height;
    const n = 31, rows = 22;
    const size = n * rows;
    final o = fit.outline;
    final cz = fit.cz;
    double back(double a) {
      final x = a + 2 * math.pi;
      return x % (2 * math.pi) - math.pi; // a from the back of the head
    }

    final chestRoom = garment != null && garment.garment != Garment.jeans ? _room(fit, garment.roomCm)(fit.chestY) : 7 / (2 * math.pi);
    final shirt = 0.8 + math.max(0.0, chestRoom) + 1.0;
    final p = Float32List(size * 2 * 3);
    for (var layer = 0; layer < 2; layer++) {
      for (var i = 0; i < rows; i++) {
        final u = i / (rows - 1);
        final y = (0.965 - 0.2 * u) * h;
        // Drawn in as it reaches the shoulders, so it falls down the back.
        final narrow = 1 - 0.62 * smooth01((u - 0.2) / 0.5);
        for (var j = 0; j < n; j++) {
          final wide = -1.75 + 3.5 * j / (n - 1);
          final a = wide * narrow;
          var head = 0.0;
          for (var k = 0; k < 6; k++) {
            head = math.max(head, o.at((0.965 - 0.2 * k / 15) * h, back(wide)));
          }
          if (y > 0.935 * h) head = math.min(head, o.at(y, back(wide)));
          var r = head * (1 + 0.02 * u) + 0.2 + 1.3 * smooth01(u * 4);
          final on = smooth01((0.875 * h - y) / (0.03 * h));
          if (on > 0) r = math.max(r, r + (o.at(y, back(a)) + shirt - r) * on);
          r *= 1 + 0.022 * math.sin(wide * 8 + u * 2.5) * u;
          r *= 0.96 + 0.04 * smooth01(u * 4);
          if (layer == 1) r -= 0.3 + 1.1 * smooth01(u * 4);
          final at = 3 * (layer * size + i * n + j);
          p[at] = math.sin(a + math.pi) * r;
          p[at + 1] = y - 0.045 * h * smooth01((u - 0.4) / 0.6) * math.cos(wide * 0.9);
          p[at + 2] = cz + math.cos(a + math.pi) * r;
        }
      }
    }
    final t = <int>[];
    var outside = 0;
    for (var layer = 0; layer < 2; layer++) {
      for (var i = 0; i + 1 < rows; i++) {
        for (var j = 0; j + 1 < n; j++) {
          final a = layer * size + i * n + j, b = a + 1, c = a + n, d = c + 1;
          t.addAll(layer == 0 ? [a, b, c, b, d, c] : [c, b, a, c, d, b]);
        }
      }
      if (layer == 0) outside = t.length ~/ 3;
    }
    for (var i = 0; i + 1 < rows; i++) {
      final a = i * n, c = a + size;
      t.addAll([a, a + n, c, a + n, c + n, c]);
      final e = a + n - 1, g = e + size;
      t.addAll([e, g, e + n, e + n, g, g + n]);
    }
    for (var j = 0; j + 1 < n; j++) {
      final a = (rows - 1) * n + j, c = a + size;
      t.addAll([a, a + 1, c, a + 1, c + 1, c]);
    }
    var triangles = Uint16List.fromList(t);
    final links = Neighbours(triangles, size * 2);
    links.smooth(p, 3, 2);
    // Faces outwards: on the back that is away from the viewer.
    final normals = Float32List(p.length);
    computeNormals(p, triangles, normals);
    var outwards = 0.0;
    for (var i = 0; i < size; i++) {
      outwards += normals[3 * i] * p[3 * i] + normals[3 * i + 2] * (p[3 * i + 2] - cz);
    }
    if (outwards < 0) {
      triangles = Uint16List.fromList([
        for (var i = 0; i < t.length; i += 3) ...[t[i], t[i + 2], t[i + 1]],
      ]);
    }
    // The top is shaded like the hair it lies on, so it joins without a
    // ridge: each point takes the direction of the nearest one there.
    final facing = _facing(p, triangles);
    for (var i = 0; i < size; i++) {
      final own = smooth01(((i ~/ n) / (rows - 1) - 0.08) / 0.4);
      if (own == 1) break;
      var best = double.infinity, near = 0;
      for (var k = 0; k < cap.count; k++) {
        final dx = cap.rest[3 * k] - p[3 * i];
        final dy = cap.rest[3 * k + 1] - p[3 * i + 1];
        final dz = cap.rest[3 * k + 2] - p[3 * i + 2];
        final d = dx * dx + dy * dy + dz * dz;
        if (d < best) {
          best = d;
          near = k;
        }
      }
      for (var k = 0; k < 3; k++) {
        facing[3 * i + k] = facing[3 * i + k] * own + cap.normals![3 * near + k] * (1 - own);
      }
    }
    normalise(facing, 0, size);
    return OutfitPiece(
      part: MeshPart.hair,
      count: size * 2,
      triangles: triangles,
      rest: p,
      shadow: Float32List(size * 2)..fillRange(0, size * 2, 0.85),
      arm: Float32List(size * 2),
      bias: 0,
      // The outside is only seen from behind and the sides, where it lies on
      // top of the shirt. The inside is seen from the front, behind the neck.
      biasOf: (i) => i < outside ? 9 : (i < 2 * outside ? 0.5 : 4),
      normals: facing,
    );
  }

  static Float32List _facing(Float32List p, List<int> triangles) {
    final out = Float32List(p.length);
    computeNormals(p, triangles, out);
    return out;
  }

  static OutfitPiece _bun(double h) {
    const n = 20, rows = 13;
    final r = 0.024 * h;
    final p = Float32List(n * rows * 3);
    for (var i = 0; i < rows; i++) {
      final b = math.pi * i / (rows - 1);
      for (var j = 0; j < n; j++) {
        final a = 2 * math.pi * j / n;
        final at = 3 * (i * n + j);
        p[at] = r * math.sin(b) * math.cos(a) * 1.1;
        p[at + 1] = 0.975 * h + r * math.cos(b);
        p[at + 2] = -0.052 * h + r * math.sin(b) * math.sin(a);
      }
    }
    final t = <int>[];
    for (var i = 0; i + 1 < rows; i++) {
      for (var j = 0; j < n; j++) {
        final a = i * n + j, b = i * n + (j + 1) % n;
        // The rows at the two ends are single points: no empty triangles.
        if (i > 0) t.addAll([a, b, a + n]);
        if (i + 2 < rows) t.addAll([b, b + n, a + n]);
      }
    }
    return OutfitPiece(
      part: MeshPart.hair,
      count: n * rows,
      triangles: Uint16List.fromList(t),
      rest: p,
      shadow: Float32List(n * rows)..fillRange(0, n * rows, 0.9),
      arm: Float32List(n * rows),
      bias: 3 * _layer,
      normals: _facing(p, t),
    );
  }
}
