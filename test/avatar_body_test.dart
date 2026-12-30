import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:naap/utils/avatar_mesh.dart';
import 'package:naap/utils/avatar_renderer.dart';
import 'package:naap/utils/body_fit.dart';
import 'package:naap/utils/body_model.dart';
import 'package:naap/utils/size_recommender.dart';

/// US-069: the real body, checked against the numbers of the reference it
/// was ported from (avatar_reference.py).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(BodyModel.load);

  const me = AvatarShape(heightCm: 170, chest: 98, waist: 84, hip: 100, shoulder: 44, inseam: 78);
  const her = AvatarShape(heightCm: 160, chest: 88, waist: 70, hip: 96, shoulder: 38, inseam: 73);
  const slim = AvatarShape(heightCm: 145, chest: 68, waist: 52, hip: 72, shoulder: 32, inseam: 62);
  const large = AvatarShape(heightCm: 195, chest: 150, waist: 150, hip: 150, shoulder: 56, inseam: 92);

  double top(AvatarMesh m) => m.points.map((p) => p.y).reduce(math.max);

  test('the file holds the whole body', () {
    final m = BodyModel.instance;
    expect(m.pointCount, 5200);
    expect(m.triangles.length, 10398 * 3);
    expect(m.triangles.every((i) => i < 5200), isTrue);
  });

  for (final (name, shape, curve, weight, lines, raised) in [
    ('170 cm', me, 0.257, 1.003, [125.7, 104.0, 79.4], 201.7),
    ('160 cm', her, 0.747, 0.161, [118.1, 97.6, 74.3], 187.2),
  ]) {
    test('$name matches the reference', () {
      final fit = AvatarMesh.fit(shape);
      expect(fit.shape, closeTo(curve, 0.001));
      expect(fit.weight, closeTo(weight, 0.001));
      expect(fit.chestY, closeTo(lines[0], 0.06));
      expect(fit.waistY, closeTo(lines[1], 0.06));
      expect(fit.hipY, closeTo(lines[2], 0.06));

      final torso = BodyModel.instance.torsoTriangles;
      expect(Slice.girth(fit.points, torso, fit.chestY), closeTo(shape.chest, 0.05));
      expect(Slice.girth(fit.points, torso, fit.waistY), closeTo(shape.waist, 0.05));
      expect(Slice.girth(fit.points, torso, fit.hipY), closeTo(shape.hip, 0.05));

      // The app also puts the feet on the floor, which moves it under 0.5 cm.
      final up = AvatarMesh.build(shape, hair: HairStyle.none, pose: AvatarPose.armsRaised);
      expect(top(up) + up.floor, closeTo(raised, 0.05));
      expect(top(up), closeTo(raised, 0.5));
      expect(up.lineHeights['chest'], closeTo(lines[0], 0.5));
    });
  }

  test('points land where the reference puts them, in every pose', () {
    // Points 1000 (a hand) and 4000 (a hip) of the 170 cm body.
    const expected = [
      (AvatarPose.standing, [-20.3268, 92.3296, 12.3078], [10.3442, 93.4560, -7.0848]),
      (AvatarPose.walking, [-21.8934, 92.4842, 2.4926], [10.3442, 92.7720, -7.4528]),
      (AvatarPose.armsRaised, [-35.0931, 182.6805, 13.1527], [10.3442, 93.4560, -7.0848]),
    ];
    final fit = AvatarMesh.fit(me);
    final weights = BoneWeights.from(BodyModel.instance.weights);
    for (final (pose, hand, hip) in expected) {
      final p = bend(fit, weights, pose);
      for (var k = 0; k < 3; k++) {
        expect(p[3000 + k], closeTo(hand[k], 0.01));
        expect(p[12000 + k], closeTo(hip[k], 0.01));
      }
    }
  });

  test('the feet stay on the floor all the way into a pose', () {
    var mesh = AvatarMesh.build(me);
    AvatarMesh? spare;
    for (final target in [AvatarPose.walking, AvatarPose.armsRaised]) {
      for (var t = 0.0; t <= 1; t += 0.1) {
        final next = mesh.withPose(AvatarPose.lerp(AvatarPose.standing, target, t), reuse: spare);
        spare = mesh;
        mesh = next;
        expect(mesh.points.map((p) => p.y).reduce(math.min), closeTo(0, 0.01));
      }
    }
  });

  test('a pose or a turn never fits the body or cuts the clothes again', () {
    final a = AvatarMesh.build(me);
    const same = AvatarShape(heightCm: 170, chest: 98, waist: 84, hip: 100, shoulder: 44, inseam: 78);
    final b = AvatarMesh.build(same, pose: AvatarPose.walking);
    expect(identical(a.outfit, b.outfit), isTrue);
    expect(identical(a.outfit, a.withPose(AvatarPose.armsRaised).outfit), isTrue);
  });

  test('the avatar is always dressed', () {
    const layers = [
      null,
      GarmentLayer(garment: Garment.top, roomCm: {'chest': -4, 'waist': -6}, lengthCm: 34),
      GarmentLayer(garment: Garment.jeans, roomCm: {}, lengthCm: 9),
      GarmentLayer(garment: Garment.dress, roomCm: {'hip': -5}, lengthCm: 51),
      GarmentLayer(garment: Garment.dress, roomCm: {}, lengthCm: 110),
    ];
    for (final shape in [me, her, slim, large]) {
      for (final layer in layers) {
        final o = AvatarMesh.build(shape, garment: layer).outfit;
        final fit = o.fit;
        // The heights that cloth covers on the torso, to the nearest cm.
        final covered = <int>{};
        for (final p in o.pieces.where((p) => isCloth(p.part) && !identical(p, o.skirt?.piece))) {
          for (var i = 0; i < p.count; i++) {
            if (p.arm[i] < 0.02) covered.add(p.rest[3 * i + 1].round());
          }
        }
        final skirt = o.skirt;
        if (skirt != null) covered.addAll([for (var y = skirt.hem.ceil(); y <= skirt.top; y++) y]);
        for (var y = fit.crotch.ceil(); y <= fit.chestY; y++) {
          expect([for (var d = -3; d <= 3; d++) y + d].any(covered.contains), isTrue,
              reason: '${shape.heightCm} cm, ${layer?.garment.name}: bare at $y cm');
        }
      }
    }
  });

  test('very small and very large bodies have no broken points or triangles', () {
    final renderer = AvatarRenderer();
    const colours = AvatarColours(skin: 0xFFD09A72, hair: 0xFF2B1D14, garment: 0xFFAA3454);
    const dress = GarmentLayer(garment: Garment.dress, roomCm: {'chest': 4, 'hip': 6}, lengthCm: 95, sleeveCm: 16);
    for (final shape in [slim, large]) {
      for (final hair in HairStyle.values) {
        for (final layer in [null, dress]) {
          for (final pose in PoseName.values) {
            final m = AvatarMesh.build(shape, hair: hair, pose: pose.pose, garment: layer);
            expect(m.positions.every((x) => x.isFinite && x.abs() < 300), isTrue);
            expect(m.normals.every((x) => x.isFinite), isTrue);
            expect(m.triangles.every((i) => i < m.outfit.pointCount), isTrue);
            expect(m.outfit.pointCount * 2, lessThan(65536));
            for (var t = 0; t < m.triangles.length; t += 3) {
              final a = m.points[m.triangles[t]], b = m.points[m.triangles[t + 1]], c = m.points[m.triangles[t + 2]];
              expect(math.max((a - b).length, (b - c).length), lessThan(shape.heightCm * 0.12));
            }
            for (final yaw in [0.0, 1.3, 3.0]) {
              final v = renderer.render(m, colours, AvatarProjector.of(m, yaw, 400, 600));
              expect(v, isNotNull);
              v!.dispose();
            }
          }
        }
      }
      expect(top(AvatarMesh.build(shape, hair: HairStyle.none)), closeTo(shape.heightCm, 3));
    }
  });

  test('the lines sit outside the clothes', () {
    final m = AvatarMesh.build(me);
    for (final name in ['chest', 'waist', 'hip']) {
      final body = m.rings[name]!, line = m.lines[name]!;
      for (var i = 0; i < line.length; i++) {
        double far(Vec3 p) => math.sqrt(p.x * p.x + (p.z - 2.04) * (p.z - 2.04));
        expect(far(line[i]), greaterThan(far(body[i]) / 1.04));
      }
    }
  });
}

bool isCloth(MeshPart p) => p != MeshPart.skin && p != MeshPart.hair;

/// The whole body bent into [pose], before it is moved to the floor.
List<double> bend(BodyFit fit, BoneWeights weights, AvatarPose pose) {
  final out = Float32List(5200 * 3);
  weights.bend(
      fit.points, fit.bones(raise: pose.armRaise, armSwing: pose.armSwing, legSwing: pose.legSwing), out);
  return out;
}
