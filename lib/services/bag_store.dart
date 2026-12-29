import 'package:flutter/foundation.dart';

import '../models/bag_item.dart';
import '../models/post.dart';
import '../repo/bag_repo.dart';
import '../utils/checkout_math.dart';

/// My bag (US-084, US-085, US-086), through BagRepo.
///
/// The lines sit in a Map by id (post and size), which keeps the order they
/// were added in, so adding the same item again, changing a quantity or
/// removing a line is O(1). [count] is the number of pieces for the bag
/// icon's badge, and [revision] goes up on every change so open screens
/// redraw.
class BagStore {
  BagStore._();
  static final BagStore instance = BagStore._();

  final ValueNotifier<int> count = ValueNotifier<int>(0);
  final ValueNotifier<int> revision = ValueNotifier<int>(0);

  /// US-086: the district the bag's delivery charge is worked out for. The
  /// checkout starts from it too.
  final ValueNotifier<String> district = ValueNotifier<String>(CheckoutMath.districts.first);

  final Map<String, BagItem> _lines = {};
  Future<void>? _loading;

  /// Reads the bag once per session; later calls return at once.
  Future<List<BagItem>> load() async {
    await (_loading ??= _read());
    return items;
  }

  Future<void> _read() async {
    final saved = await BagRepo.instance.list();
    _lines
      ..clear()
      ..addEntries([for (final json in saved) BagItem.fromJson(json)].map((b) => MapEntry(b.id, b)));
    _changed();
  }

  List<BagItem> get items => _lines.values.toList();

  bool get isEmpty => _lines.isEmpty;

  int get subtotal => CheckoutMath.subtotal([for (final b in _lines.values) (b.priceNpr, b.qty)]);

  /// How many shops the bag holds, since each sends its own parcel. O(lines).
  int get shopCount => {for (final b in _lines.values) b.shopId}.length;

  int get delivery => CheckoutMath.delivery(district.value, shops: shopCount);

  int get total => subtotal + delivery;

  void _changed() {
    var pieces = 0;
    for (final b in _lines.values) {
      pieces += b.qty;
    }
    count.value = pieces;
    revision.value++;
  }

  void _put(BagItem line) {
    _lines[line.id] = line;
    BagRepo.instance.save(line.id, line.toJson());
    _changed();
  }

  /// US-084: adds one piece of [post] in [size]. The same item and size
  /// already in the bag goes up by one instead (AC4). [bestSize] is my
  /// recommended size, for the "Not your best size" badge (AC3).
  Future<BagItem> add(Post post, String size, {String? bestSize}) async {
    await load();
    final old = _lines[BagItem.idFor(post.id, size)];
    final line = old == null
        ? BagItem(
      postId: post.id,
      shopId: post.shopId,
      shopName: post.shopName,
      title: post.title,
      size: size,
      priceNpr: post.priceNpr,
      bestSize: bestSize,
      addedAt: DateTime.now(),
    )
        : old.copyWith(qty: old.qty + 1, bestSize: bestSize);
    _put(line);
    return line;
  }

  /// US-085 AC1: + and −. Zero removes the line.
  void setQty(BagItem line, int qty) {
    if (qty <= 0) {
      remove(line.id);
      return;
    }
    _put(line.copyWith(qty: qty));
  }

  /// US-085 AC2: takes a line out and returns it, so Undo can put it back.
  BagItem? remove(String id) {
    final line = _lines.remove(id);
    if (line == null) return null;
    BagRepo.instance.remove(id);
    _changed();
    return line;
  }

  /// Undo: puts a removed line back as it was.
  void restore(BagItem line) => _put(line);

  /// US-085 AC3: the same item in another size. If that size is already in
  /// the bag, the two lines join up.
  void changeSize(BagItem line, String size, {String? bestSize}) {
    if (size == line.size) return;
    remove(line.id);
    final other = _lines[BagItem.idFor(line.postId, size)];
    _put(other == null
        ? line.copyWith(size: size, bestSize: bestSize, clearBest: bestSize == null)
        : other.copyWith(qty: other.qty + line.qty, bestSize: bestSize));
  }

  /// After an order is placed: empties the bag on the server and here.
  void clearAfterOrder() {
    BagRepo.instance.clear(_lines.keys.toList());
    _lines.clear();
    _changed();
  }

  /// Forgets the bag in memory, on log out.
  void clear() {
    _lines.clear();
    _loading = null;
    count.value = 0;
    district.value = CheckoutMath.districts.first;
  }
}