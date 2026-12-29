import 'package:cloud_firestore/cloud_firestore.dart';

import 'firebase_repo.dart';

/// Orders (US-087 to US-090), at orders/{id}: one document per shop in a
/// checkout (US-088 AC1). The buyer and that shop can read it; the rules in
/// firestore.rules say which fields each of them may change.
///
/// Lists are read fresh from the server, because the other side changes them
/// (the shop packs, the shopper cancels), and 30 at a time, newest first,
/// using the two indexes in firestore.indexes.json.
class OrderRepo {
  OrderRepo._();
  static final OrderRepo instance = OrderRepo._();

  static const int page = 30;

  CollectionReference<Map<String, dynamic>> get _orders => FirebaseRepo.db.collection('orders');

  /// A new, empty id for an order: made on the phone, no read.
  String newId() => _orders.doc().id;

  /// Saves every shop's order and tells each shop, in one batch: O(shops).
  /// [notices] maps a user id to the notification to add to their list.
  void create(Map<String, Map<String, dynamic>> orders, Map<String, Map<String, dynamic>> notices) {
    final batch = FirebaseRepo.db.batch();
    for (final e in orders.entries) {
      batch.set(_orders.doc(e.key), e.value);
    }
    for (final e in notices.entries) {
      final n = e.value;
      batch.set(FirebaseRepo.db.collection('users').doc(e.key).collection('notifications').doc(n['id'] as String), n);
    }
    FirebaseRepo.write(batch.commit(), 'place order');
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> mine(String uid) => FirebaseRepo.query(
        _orders.where('buyerUid', isEqualTo: uid).orderBy('createdAt', descending: true).limit(page),
        key: 'orders-buyer-$uid',
        fresh: true,
      );

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> forShop(String shopId) => FirebaseRepo.query(
        _orders.where('shopId', isEqualTo: shopId).orderBy('createdAt', descending: true).limit(page),
        key: 'orders-shop-$shopId',
        fresh: true,
      );

  Future<Map<String, dynamic>?> byId(String id) => FirebaseRepo.readFresh(_orders.doc(id));

  /// Changes some fields and, when [notifyUid] is given, adds a notification
  /// to that person's list in the same batch, so they can't get out of step.
  void update(String id, Map<String, dynamic> fields, {String? notifyUid, Map<String, dynamic>? notice}) {
    final batch = FirebaseRepo.db.batch();
    batch.update(_orders.doc(id), fields);
    if (notifyUid != null && notice != null) {
      batch.set(
        FirebaseRepo.db.collection('users').doc(notifyUid).collection('notifications').doc(notice['id'] as String),
        notice,
      );
    }
    FirebaseRepo.write(batch.commit(), 'order update');
  }
}
