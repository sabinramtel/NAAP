/// One line in my bag (US-084, US-085): a product in one size, saved at
/// users/{uid}/bag/{postId_size}. The id joins the post and the size, so
/// adding the same item and size again finds the line in O(1) and raises its
/// quantity instead of adding a second line (US-084 AC4).
class BagItem {
  final String postId;
  final String shopId;
  final String shopName;
  final String title;
  final String size;
  final int priceNpr;
  final int qty;

  /// My recommended size when the line was added or changed, or null when I
  /// had no measurements. Used for the "Not your best size" badge.
  final String? bestSize;
  final DateTime addedAt;

  const BagItem({
    required this.postId,
    required this.shopId,
    required this.shopName,
    required this.title,
    required this.size,
    required this.priceNpr,
    this.qty = 1,
    this.bestSize,
    required this.addedAt,
  });

  static String idFor(String postId, String size) => '${postId}_$size';

  String get id => idFor(postId, size);

  int get lineTotal => priceNpr * qty;

  /// US-084 AC3: a size that isn't the one we recommend.
  bool get notBestSize => bestSize != null && bestSize != size;

  BagItem copyWith({String? size, int? qty, String? bestSize, bool clearBest = false}) => BagItem(
    postId: postId,
    shopId: shopId,
    shopName: shopName,
    title: title,
    size: size ?? this.size,
    priceNpr: priceNpr,
    qty: qty ?? this.qty,
    bestSize: clearBest ? null : (bestSize ?? this.bestSize),
    addedAt: addedAt,
  );

  Map<String, dynamic> toJson() => {
    'postId': postId,
    'shopId': shopId,
    'shopName': shopName,
    'title': title,
    'size': size,
    'priceNpr': priceNpr,
    'qty': qty,
    'bestSize': bestSize,
    'addedAt': addedAt.millisecondsSinceEpoch,
  };

  factory BagItem.fromJson(Map<String, dynamic> json) => BagItem(
    postId: json['postId'] as String? ?? '',
    shopId: json['shopId'] as String? ?? '',
    shopName: json['shopName'] as String? ?? '',
    title: json['title'] as String? ?? '',
    size: json['size'] as String? ?? '',
    priceNpr: (json['priceNpr'] as num?)?.toInt() ?? 0,
    qty: (json['qty'] as num?)?.toInt() ?? 1,
    bestSize: json['bestSize'] as String?,
    addedAt: DateTime.fromMillisecondsSinceEpoch((json['addedAt'] as num?)?.toInt() ?? 0),
  );
}