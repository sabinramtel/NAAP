import 'dart:ui' as ui;

import '../models/avatar.dart';
import '../models/post.dart';
import '../utils/avatar_mesh.dart';
import '../utils/fit_map.dart';
import '../utils/try_on.dart';
import 'avatar_store.dart';
import 'connectivity_check.dart';
import 'size_advice.dart';
import 'size_chart_store.dart';

/// Why a try-on couldn't be made (US-078, US-081).
enum TryOnProblem {
  /// No measurements yet: scan first (US-078 AC2).
  noMeasurements,

  /// Measurements but no avatar, or it was deleted (US-074 AC3).
  noAvatar,

  /// The shop hasn't scanned this garment (US-078 AC4).
  notScanned,

  /// No internet and the shop's chart isn't on the phone (US-081 AC2).
  offline,

  /// Anything else went wrong (US-081 AC1).
  unavailable,
}

class TryOnFailure implements Exception {
  final TryOnProblem problem;
  const TryOnFailure(this.problem);

  @override
  String toString() => 'TryOnFailure(${problem.name})';
}

/// One try-on: a product in one size on my avatar (US-077).
class TryOnResult {
  final Post post;
  final String size;

  /// My recommended size, marked "Best fit" on the size buttons (US-080 AC4).
  final String? bestSize;
  final Avatar avatar;
  final AvatarShape shape;
  final GarmentLayer layer;

  /// How this size fits each area, for the fit map (US-079).
  final List<AreaResult> areas;
  final int garmentColour;

  const TryOnResult({
    required this.post,
    required this.size,
    required this.bestSize,
    required this.avatar,
    required this.shape,
    required this.layer,
    required this.areas,
    required this.garmentColour,
  });
}

/// Makes try-ons on the phone (US-077, US-080, US-081).
///
/// Nothing is uploaded: the garment is drawn from the shop's size chart and
/// garment scan over the avatar built from my measurements, so there is no
/// photo to keep or delete (US-082) and changing size takes well under a
/// second (US-080 AC3). Garment colours are worked out once per post and
/// kept in a Map: O(1) after the first time.
class TryOnService {
  TryOnService._();
  static final TryOnService instance = TryOnService._();

  /// Any try-on taking longer than this is treated as failed (US-081 AC1).
  static const Duration limit = Duration(seconds: 30);

  final Map<String, int> _colours = {};

  /// The try-on for [post] in [size], or in my recommended size when [size]
  /// is null. Throws [TryOnFailure].
  Future<TryOnResult> create(Post post, {String? size}) async {
    try {
      return await _create(post, size).timeout(limit);
    } on TryOnFailure {
      rethrow;
    } catch (_) {
      throw const TryOnFailure(TryOnProblem.unavailable);
    }
  }

  Future<TryOnResult> _create(Post post, String? size) async {
    if (post.garmentCm.isEmpty) throw const TryOnFailure(TryOnProblem.notScanned);
    final (avatar, shape) = await (AvatarStore.instance.load(), AvatarStore.instance.shape()).wait;
    if (shape == null) throw const TryOnFailure(TryOnProblem.noMeasurements);
    if (avatar == null) throw const TryOnFailure(TryOnProblem.noAvatar);
    if (!SizeChartStore.instance.isLoaded(post.shopId) && !await ConnectivityCheck.isOnline()) {
      throw const TryOnFailure(TryOnProblem.offline);
    }
    final advice = await SizeAdvice.instance.forPostLoaded(post);
    final chosen = size ?? advice?.size ?? (post.sizes.isEmpty ? null : post.sizes.first);
    if (chosen == null) throw const TryOnFailure(TryOnProblem.unavailable);
    final areas = SizeAdvice.instance.areasFor(post, chosen);
    final colour = await _colourOf(post);
    return TryOnResult(
      post: post,
      size: chosen,
      bestSize: advice?.size,
      avatar: avatar,
      shape: shape,
      layer: TryOn.layer(garment: post.garment, areas: areas, garmentCm: post.garmentCm, heightCm: shape.heightCm),
      areas: areas,
      garmentColour: colour,
    );
  }

  /// The cover photo shrunk to 12 pixels wide and averaged (TryOn.averageColour).
  Future<int> _colourOf(Post post) async {
    final known = _colours[post.id];
    if (known != null) return known;
    var colour = 0xFF8A8F99;
    final bytes = post.coverBytes;
    if (bytes != null) {
      try {
        final codec = await ui.instantiateImageCodec(bytes, targetWidth: 12);
        final frame = await codec.getNextFrame();
        final data = await frame.image.toByteData(format: ui.ImageByteFormat.rawRgba);
        frame.image.dispose();
        codec.dispose();
        if (data != null) colour = TryOn.averageColour(data.buffer.asUint8List());
      } catch (_) {
        // Keep grey; the try-on still works.
      }
    }
    _colours[post.id] = colour;
    return colour;
  }

  void clear() => _colours.clear();
}
