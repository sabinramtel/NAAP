import 'package:flutter/foundation.dart';

import '../models/order.dart';
import '../models/post.dart';
import '../repo/firebase_repo.dart';
import '../repo/order_repo.dart';
import 'bag_store.dart';
import 'post_store.dart';
import 'profile_store.dart';

/// Orders for shoppers and for shops (US-087 to US-090), through OrderRepo.
///
/// Every change also adds a notification to the other side's list in the
/// same batch: the shop hears about a new order, a cancel or a return, and
/// the shopper hears about each step and the return answer (US-089 AC3).
/// The kinds are written as names here, so this file doesn't depend on the
/// notification screen.
///
/// Stock (US-088 AC4): only a shop may change its posts, so the shop's phone
/// takes the stock off for new orders, and puts it back for cancelled ones,
/// each time it opens its orders. Each post is read once per run and written
/// once: O(order lines).
class OrderStore {
  OrderStore._();
  static final OrderStore instance = OrderStore._();

  final ValueNotifier<int> revision = ValueNotifier<int>(0);

  List<ShopOrder>? _mine;
  List<ShopOrder>? _shop;

  Map<String, dynamic> _notice(String kind, ShopOrder o, String status) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return {
      'id': '${kind}_${o.id}_${status}_$now',
      'kind': kind,
      'productId': o.id,
      'orderNumber': o.number,
      'status': status,
      'createdAt': now,
      'read': false,
      'from': FirebaseRepo.uid,
    };
  }

  /// US-087, US-088 AC1: turns the bag into one order per shop, saves them,
  /// tells each shop and empties the bag. Returns the new orders.
  Future<List<ShopOrder>> place({required DeliveryAddress address, required PaymentMethod payment}) async {
    final uid = FirebaseRepo.uid;
    final bag = await BagStore.instance.load();
    if (uid == null || bag.isEmpty) return const [];
    final profile = await ProfileStore.instance.loadCurrent();
    final orders = ShopOrder.split(
      bag: bag,
      buyerUid: uid,
      buyerName: (profile?.name.isNotEmpty ?? false) ? profile!.name : address.name,
      address: address,
      payment: payment,
      now: DateTime.now(),
      newId: OrderRepo.instance.newId,
    );
    OrderRepo.instance.create(
      {for (final o in orders) o.id: o.toJson()},
      {for (final o in orders) o.shopId: _notice('newOrder', o, OrderStatus.placed.name)},
    );
    BagStore.instance.clearAfterOrder();
    _mine = [...orders, ...?_mine];
    revision.value++;
    return orders;
  }

  /// US-089 AC2: my orders, newest first. Fresh from the server when asked,
  /// since the shop moves them along.
  Future<List<ShopOrder>> mine({bool fresh = false}) async {
    final cached = _mine;
    if (cached != null && !fresh) return cached;
    final uid = FirebaseRepo.uid;
    if (uid == null) return const [];
    final docs = await OrderRepo.instance.mine(uid);
    return _mine = [for (final d in docs) ShopOrder.fromJson(d.id, d.data())];
  }

  Future<ShopOrder?> byId(String id) async {
    final json = await OrderRepo.instance.byId(id);
    return json == null ? null : ShopOrder.fromJson(id, json);
  }

  /// US-088 AC2: my shop's orders only, newest first. Also brings the stock
  /// up to date for new and cancelled orders (AC4).
  Future<List<ShopOrder>> forShop({bool fresh = true}) async {
    final cached = _shop;
    if (cached != null && !fresh) return cached;
    final uid = FirebaseRepo.uid;
    if (uid == null) return const [];
    final docs = await OrderRepo.instance.forShop(uid);
    final list = [for (final d in docs) ShopOrder.fromJson(d.id, d.data())];
    return _shop = await _reconcileStock(list);
  }

  static ShopOrder _with(ShopOrder o, Map<String, dynamic> fields) => ShopOrder.fromJson(o.id, {...o.toJson(), ...fields});

  Future<List<ShopOrder>> _reconcileStock(List<ShopOrder> list) async {
    final take = [for (final o in list) if (o.status != OrderStatus.cancelled && !o.stockTaken) o];
    final giveBack = [for (final o in list) if (o.status == OrderStatus.cancelled && o.stockTaken && !o.stockRestored) o];
    if (take.isEmpty && giveBack.isEmpty) return list;

    // Each post read once, then every change applied to it in memory.
    final posts = <String, Post?>{};
    final stock = <String, Map<String, int>>{};
    Future<void> apply(ShopOrder o, int sign) async {
      for (final item in o.items) {
        if (!posts.containsKey(item.postId)) {
          final p = await PostStore.instance.byId(item.postId, fresh: true);
          posts[item.postId] = p;
          if (p != null && p.stock.isNotEmpty) stock[item.postId] = Map.of(p.stock);
        }
        final s = stock[item.postId];
        if (s == null || !s.containsKey(item.size)) continue; // stock not tracked
        final left = s[item.size]! + sign * item.qty;
        s[item.size] = left < 0 ? 0 : left;
      }
    }

    final done = <String, ShopOrder>{};
    for (final o in take) {
      await apply(o, -1);
      OrderRepo.instance.update(o.id, {'stockTaken': true});
      done[o.id] = _with(o, {'stockTaken': true});
    }
    for (final o in giveBack) {
      await apply(o, 1);
      OrderRepo.instance.update(o.id, {'stockRestored': true});
      done[o.id] = _with(o, {'stockRestored': true});
    }
    for (final e in stock.entries) {
      final p = posts[e.key];
      if (p != null) PostStore.instance.setStock(p, e.value);
    }
    return [for (final o in list) done[o.id] ?? o];
  }

  void _replace(ShopOrder o) {
    List<ShopOrder>? swap(List<ShopOrder>? list) => list == null ? null : [for (final x in list) x.id == o.id ? o : x];
    _mine = swap(_mine);
    _shop = swap(_shop);
    revision.value++;
  }

  /// US-088 AC4: the shopper cancels; the shop is told, and its phone puts
  /// the stock back the next time it opens its orders.
  ShopOrder cancel(ShopOrder o) {
    if (!o.canCancel) return o;
    final now = DateTime.now().millisecondsSinceEpoch;
    final name = OrderStatus.cancelled.name;
    final changed = _with(o, {'status': name, 'statusAt': {...o.statusAt, name: now}});
    OrderRepo.instance.update(o.id, {'status': name, 'statusAt.$name': now},
        notifyUid: o.shopId, notice: _notice('orderUpdate', changed, name));
    _replace(changed);
    return changed;
  }

  /// The shop moves the order one step on: Packed, On the way, Delivered
  /// (US-089 AC2), and the shopper is told (AC3).
  ShopOrder advance(ShopOrder o) {
    final next = o.nextStatus;
    if (next == null) return o;
    final now = DateTime.now().millisecondsSinceEpoch;
    final changed = _with(o, {'status': next.name, 'statusAt': {...o.statusAt, next.name: now}});
    OrderRepo.instance.update(o.id, {'status': next.name, 'statusAt.${next.name}': now},
        notifyUid: o.buyerUid, notice: _notice('orderUpdate', changed, next.name));
    _replace(changed);
    return changed;
  }

  /// US-090: the shopper asks to return a delivered order.
  ShopOrder requestReturn(ShopOrder o, {required String reason, String? fitIssue}) {
    if (!o.canReturn(DateTime.now())) return o;
    final request = ReturnRequest(reason: reason, fitIssue: fitIssue, askedAt: DateTime.now());
    final changed = _with(o, {'returnRequest': request.toJson()});
    OrderRepo.instance.update(o.id, {'returnRequest': request.toJson()},
        notifyUid: o.shopId, notice: _notice('returnUpdate', changed, request.status));
    _replace(changed);
    return changed;
  }

  /// US-090 AC3: the shop accepts, with the pickup details, or declines.
  ShopOrder answerReturn(ShopOrder o, {required bool accept, String? pickup}) {
    final request = o.returnRequest;
    if (request == null) return o;
    final answer = request.answered(accept: accept, pickup: pickup);
    final changed = _with(o, {'returnRequest': answer.toJson()});
    OrderRepo.instance.update(o.id, {'returnRequest': answer.toJson()},
        notifyUid: o.buyerUid, notice: _notice('returnUpdate', changed, answer.status));
    _replace(changed);
    return changed;
  }

  void clear() {
    _mine = null;
    _shop = null;
  }
}
