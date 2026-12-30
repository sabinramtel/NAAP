import 'package:flutter_test/flutter_test.dart';
import 'package:naap/utils/avatar_mesh.dart';
import 'package:naap/utils/fit_map.dart';
import 'package:naap/utils/size_recommender.dart';
import 'package:naap/utils/try_on.dart';

/// US-076, US-077, US-079, US-080: poses, the garment on the avatar and
/// the fit map colours.
void main() {
  const shape = AvatarShape(heightCm: 170, chest: 96, waist: 82, hip: 98, shoulder: 44, inseam: 78);
  const areas = [
    AreaResult(area: 'chest', bodyCm: 96, sizeCm: 98, fit: AreaFit.good),
    AreaResult(area: 'waist', bodyCm: 82, sizeCm: 81, fit: AreaFit.tight),
  ];

  test('the garment takes its room from the chart and its length from the scan', () {
    final layer = TryOn.layer(
      garment: Garment.top,
      areas: areas,
      garmentCm: const {'chest': 50, 'length': 66, 'sleeve': 20},
      heightCm: 170,
    );
    expect(layer.roomCm['chest'], 2);
    expect(layer.roomCm['waist'], -1);
    expect(layer.lengthCm, 66);
    expect(layer.sleeveCm, 20);
  });

  test('jeans have no sleeves and a leg length below the crotch', () {
    final layer = TryOn.layer(garment: Garment.jeans, areas: const [], garmentCm: const {'length': 100}, heightCm: 170);
    expect(layer.sleeveCm, 0);
    expect(layer.lengthCm, closeTo(100 - 170 * 0.14, 0.01));
  });

  test('wearing a garment adds garment triangles for the fit map areas', () {
    final layer = TryOn.layer(garment: Garment.top, areas: areas, garmentCm: const {'length': 66, 'sleeve': 20}, heightCm: 170);
    final mesh = AvatarMesh.build(shape, garment: layer);
    expect(mesh.parts.contains(MeshPart.garmentChest), isTrue);
    expect(mesh.parts.contains(MeshPart.garmentWaist), isTrue);
    expect(mesh.parts.length, mesh.triangleCount);
    for (final i in mesh.triangles) {
      expect(i, inInclusiveRange(0, mesh.points.length - 1));
    }
  });

  test('jeans and dresses build too', () {
    for (final g in [Garment.jeans, Garment.dress]) {
      final layer = TryOn.layer(garment: g, areas: const [], garmentCm: const {'length': 95}, heightCm: 170);
      final mesh = AvatarMesh.build(shape, garment: layer);
      expect(mesh.parts.any((p) => p.isGarment), isTrue, reason: g.name);
    }
  });

  test('raising the arms lifts the hands above the head', () {
    double top(AvatarMesh m) => m.points.map((p) => p.y).reduce((a, b) => a > b ? a : b);
    expect(top(AvatarMesh.build(shape)), lessThan(175));
    expect(top(AvatarMesh.build(shape, pose: AvatarPose.armsRaised)), greaterThan(180));
  });

  test('walking swings the legs forward and back', () {
    final walking = AvatarMesh.build(shape, pose: AvatarPose.walking);
    final zs = [for (final p in walking.points) if (p.y < 20) p.z];
    expect(zs.reduce((a, b) => a > b ? a : b), greaterThan(10));
    expect(zs.reduce((a, b) => a < b ? a : b), lessThan(-8));
  });

  test('a pose half way is between the two', () {
    final half = AvatarPose.lerp(AvatarPose.standing, AvatarPose.armsRaised, 0.5);
    expect(half.armRaise, closeTo(1.3, 1e-9));
    expect(AvatarPose.lerp(AvatarPose.standing, AvatarPose.walking, 1), AvatarPose.walking);
  });

  test('every fit has its own colour', () {
    final colours = {for (final f in AreaFit.values) TryOn.fitColour(f)};
    expect(colours.length, AreaFit.values.length);
  });

  test('the garment colour ignores a white background', () {
    final red = [200, 30, 30, 255];
    final white = [250, 250, 250, 255];
    final colour = TryOn.averageColour([...red, ...white, ...red, ...white]);
    expect(colour, 0xFFC81E1E);
    expect(TryOn.averageColour([...white]), 0xFF8A8F99);
  });
}