import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;

import 'body_fit.dart';

/// The 3D body the avatar is built from (US-069): 5,200 points and 10,398
/// triangles in six body shapes, with 12 bones and a baked soft shadow. The
/// data is CC0, from MakeHuman, and has no face. It ships inside the app, so
/// nothing is downloaded.
///
/// The file is read once, O(points + triangles), and kept for the life of
/// the app. AvatarStore.shape() waits for [load], so no screen can build an
/// avatar before it is ready.
///
/// Layout, little endian: "NAAPBDY1", five uint32 (points, triangles,
/// shapes, bones, joints), then the joints (float32), points (int16, a share
/// of height times 30000), triangles (uint16), four bones and four weights a
/// point (uint8), and the shadow (uint8).
class BodyModel {
  static const String asset = 'assets/avatar/naap_body.bin';
  static const int boneCount = 12;
  static const int jointCount = 14;

  /// The heights the girths are matched at, as a share of the whole height.
  static const double chestLevel = 0.745;
  static const double waistLevel = 0.62;
  static const double hipLevel = 0.478;
  static const List<double> levels = [chestLevel, waistLevel, hipLevel];

  final int pointCount;
  final int shapeCount;

  /// Joints for each shape: shape x joint x (x, y, z).
  final Float32List joints;

  /// Points for each shape: shape x point x (x, y, z), times 30000.
  final Int16List shapes;

  /// Three points per triangle, counter-clockwise seen from outside.
  final Uint16List triangles;

  /// Each point's share of each bone, 12 per point.
  final Float32List weights;

  /// The baked soft shadow, 0 to 1.
  final Float32List shadow;

  /// How much of each point belongs to the arms, the legs and the head.
  final Float32List arm;
  final Float32List leg;
  final Float32List head;

  /// The triangles that aren't on the arms, for measuring round the torso.
  final Uint16List torsoTriangles;

  /// The chest, waist and hip of each shape before fitting, as a share of
  /// height: shape x 3.
  late final Float64List shapeGirths = _measureShapes();

  BodyModel._({
    required this.pointCount,
    required this.shapeCount,
    required this.joints,
    required this.shapes,
    required this.triangles,
    required this.weights,
    required this.shadow,
    required this.arm,
    required this.leg,
    required this.head,
    required this.torsoTriangles,
  });

  static BodyModel? _instance;
  static Future<BodyModel>? _loading;

  static bool get isLoaded => _instance != null;

  /// The body, once [load] has finished.
  static BodyModel get instance {
    final body = _instance;
    if (body == null) throw StateError('Await BodyModel.load() before building an avatar.');
    return body;
  }

  /// Reads the body the first time; later calls return the same one. A
  /// failed read is forgotten, so trying again can work.
  static Future<BodyModel> load() => _loading ??= _read();

  static Future<BodyModel> _read() async {
    try {
      final data = await rootBundle.load(asset);
      return _instance = parse(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
    } catch (_) {
      _loading = null;
      rethrow;
    }
  }

  /// Splits the file into typed lists: O(points + triangles).
  static BodyModel parse(Uint8List source) {
    // A copy, so the views below always start on an aligned address.
    final bytes = Uint8List.fromList(source);
    if (bytes.length < 28 || String.fromCharCodes(bytes, 0, 8) != 'NAAPBDY1') {
      throw const FormatException('Not a NAAP body file');
    }
    final header = ByteData.sublistView(bytes, 8, 28);
    int word(int i) => header.getUint32(4 * i, Endian.little);
    final n = word(0), t = word(1), s = word(2), bones = word(3), pivots = word(4);
    final size = 28 + s * pivots * 12 + s * n * 6 + t * 6 + n * 9;
    if (bones != boneCount || pivots != jointCount || s != 6 || bytes.length != size) {
      throw const FormatException('Unexpected NAAP body layout');
    }
    var at = 28;
    final joints = Float32List.sublistView(bytes, at, at += s * pivots * 12);
    final shapes = Int16List.sublistView(bytes, at, at += s * n * 6);
    final triangles = Uint16List.sublistView(bytes, at, at += t * 6);
    final bone = Uint8List.sublistView(bytes, at, at += n * 4);
    final share = Uint8List.sublistView(bytes, at, at += n * 4);
    final dark = Uint8List.sublistView(bytes, at, at += n);

    final weights = Float32List(n * boneCount);
    final shadow = Float32List(n), arm = Float32List(n), leg = Float32List(n), head = Float32List(n);
    for (var i = 0; i < n; i++) {
      for (var k = 0; k < 4; k++) {
        // The last entry wins for a repeated bone, as in the reference.
        weights[i * boneCount + bone[4 * i + k]] = share[4 * i + k] / 255;
      }
      final w = i * boneCount;
      shadow[i] = dark[i] / 255;
      head[i] = weights[w + 1];
      arm[i] = weights[w + 4] + weights[w + 5] + weights[w + 6] + weights[w + 7];
      leg[i] = weights[w + 8] + weights[w + 9] + weights[w + 10] + weights[w + 11];
    }
    final torso = <int>[];
    for (var i = 0; i < triangles.length; i += 3) {
      final a = triangles[i], b = triangles[i + 1], c = triangles[i + 2];
      if (arm[a] < 0.35 && arm[b] < 0.35 && arm[c] < 0.35) torso.addAll([a, b, c]);
    }
    return BodyModel._(
      pointCount: n,
      shapeCount: s,
      joints: joints,
      shapes: shapes,
      triangles: triangles,
      weights: weights,
      shadow: shadow,
      arm: arm,
      leg: leg,
      head: head,
      torsoTriangles: Uint16List.fromList(torso),
    );
  }

  Float64List _measureShapes() {
    final out = Float64List(shapeCount * 3);
    final v = Float64List(pointCount * 3);
    for (var s = 0; s < shapeCount; s++) {
      final from = s * pointCount * 3;
      for (var i = 0; i < v.length; i++) {
        v[i] = shapes[from + i] / 30000;
      }
      for (var l = 0; l < 3; l++) {
        out[s * 3 + l] = Slice.girth(v, torsoTriangles, levels[l]);
      }
    }
    return out;
  }
}
