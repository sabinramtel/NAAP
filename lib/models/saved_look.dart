import '../utils/avatar_mesh.dart';
import '../utils/size_recommender.dart';

/// A try-on look I saved (US-083), at users/{uid}/looks/{postId_size}.
///
/// No picture is stored (US-082): only the garment's shape and colour, so
/// the look is drawn again on my avatar when I open it. The id joins the
/// post and size, so saving the same look twice is found in O(1) (AC3).
class SavedLook {
  final String postId;
  final String shopId;
  final String title;
  final String shopName;
  final String size;
  final Garment garment;
  final int colour; // ARGB
  final Map<String, double> roomCm;
  final double lengthCm;
  final double sleeveCm;
  final DateTime savedAt;

  const SavedLook({
    required this.postId,
    required this.shopId,
    required this.title,
    required this.shopName,
    required this.size,
    required this.garment,
    required this.colour,
    required this.roomCm,
    required this.lengthCm,
    required this.sleeveCm,
    required this.savedAt,
  });

  static String idFor(String postId, String size) => '${postId}_$size';

  String get id => idFor(postId, size);

  GarmentLayer get layer => GarmentLayer(garment: garment, roomCm: roomCm, lengthCm: lengthCm, sleeveCm: sleeveCm);

  Map<String, dynamic> toJson() => {
    'postId': postId,
    'shopId': shopId,
    'title': title,
    'shopName': shopName,
    'size': size,
    'garment': garment.name,
    'colour': colour,
    'roomCm': roomCm,
    'lengthCm': lengthCm,
    'sleeveCm': sleeveCm,
    'savedAt': savedAt.millisecondsSinceEpoch,
  };

  factory SavedLook.fromJson(Map<String, dynamic> json) => SavedLook(
    postId: json['postId'] as String? ?? '',
    shopId: json['shopId'] as String? ?? '',
    title: json['title'] as String? ?? '',
    shopName: json['shopName'] as String? ?? '',
    size: json['size'] as String? ?? '',
    garment: Garment.values.firstWhere((g) => g.name == json['garment'], orElse: () => Garment.top),
    colour: (json['colour'] as num?)?.toInt() ?? 0xFF8A8F99,
    roomCm: {
      for (final e in ((json['roomCm'] as Map?) ?? const {}).entries) e.key.toString(): (e.value as num).toDouble(),
    },
    lengthCm: (json['lengthCm'] as num?)?.toDouble() ?? 60,
    sleeveCm: (json['sleeveCm'] as num?)?.toDouble() ?? 0,
    savedAt: DateTime.fromMillisecondsSinceEpoch((json['savedAt'] as num?)?.toInt() ?? 0),
  );
}