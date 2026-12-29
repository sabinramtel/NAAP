import 'avatar_mesh.dart';
import 'fit_map.dart';
import 'size_recommender.dart';

/// US-077, US-079, US-080: turns a product in one size into the garment drawn
/// on my avatar. No Flutter imports, so the tests run as plain Dart.
///
/// The cloth is drawn from two things the app already has: the shop's size
/// chart, which says how much room each size leaves at the chest, waist and
/// hip (FitMap), and the shop's garment scan, which gives the length and the
/// sleeve (US-049). Everything here is O(areas), at most three.
class TryOn {
  TryOn._();

  /// The garment for one size. [areas] is FitMap.areas for that size, and
  /// [garmentCm] the post's garment scan ('chest', 'length', 'sleeve').
  static GarmentLayer layer({
    required Garment garment,
    required List<AreaResult> areas,
    required Map<String, double> garmentCm,
    required double heightCm,
  }) {
    final h = heightCm;
    final scannedLength = garmentCm['length'];
    final double length = switch (garment) {
      // Shoulder to hem.
      Garment.top => (scannedLength ?? h * 0.4).clamp(h * 0.2, h * 0.5).toDouble(),
      Garment.dress => (scannedLength ?? h * 0.55).clamp(h * 0.3, h * 0.78).toDouble(),
      // A jeans scan runs from the waistband to the hem; the leg starts
      // about 14% of height lower, at the crotch.
      Garment.jeans => ((scannedLength ?? h * 0.6) - h * 0.14).clamp(h * 0.05, h * 0.5).toDouble(),
    };
    final double sleeve = switch (garment) {
      Garment.jeans => 0.0,
      Garment.top => garmentCm['sleeve'] ?? h * 0.12,
      Garment.dress => garmentCm['sleeve'] ?? 0.0,
    };
    return GarmentLayer(
      garment: garment,
      roomCm: {for (final a in areas) a.area: a.roomCm},
      lengthCm: length,
      // Under 3 cm is a cap sleeve: nothing to draw.
      sleeveCm: sleeve < 3 ? 0 : sleeve.clamp(3, h * 0.36).toDouble(),
    );
  }

  /// US-079: one colour per fit, as ARGB. The screen always writes the word
  /// next to the colour, so nobody has to tell the colours apart (AC2, AC3).
  static int fitColour(AreaFit fit) => switch (fit) {
        AreaFit.tight => 0xFFD64545,
        AreaFit.snug => 0xFFE8A33D,
        AreaFit.good => 0xFF2E9E6A,
        AreaFit.loose => 0xFF4A7FD9,
      };

  /// The fit map's colour for each area: O(areas).
  static Map<String, int> fitColours(List<AreaResult> areas) => {for (final a in areas) a.area: fitColour(a.fit)};

  /// The garment's colour from its cover photo, shrunk to a few pixels:
  /// the average of the pixels that aren't near white, so a white studio
  /// background doesn't wash the colour out. [rgba] is 4 bytes per pixel.
  /// O(pixels). Grey when nothing is left.
  static int averageColour(List<int> rgba) {
    var r = 0, g = 0, b = 0, n = 0;
    for (var i = 0; i + 3 < rgba.length; i += 4) {
      final pr = rgba[i], pg = rgba[i + 1], pb = rgba[i + 2];
      if (pr > 235 && pg > 235 && pb > 235) continue; // background
      r += pr;
      g += pg;
      b += pb;
      n++;
    }
    if (n == 0) return 0xFF8A8F99;
    return 0xFF000000 | ((r ~/ n) << 16) | ((g ~/ n) << 8) | (b ~/ n);
  }
}
