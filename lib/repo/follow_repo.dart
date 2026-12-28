import 'package:cloud_firestore/cloud_firestore.dart';

import 'firebase_repo.dart';

/// Following shops (US-053).
///
///   users/{uid}/following/{shopId}     the shops I follow, with their name
///   shops/{shopId}/followers/{uid}     who follows a shop
///   shops/{shopId}.followers           the count, changed by one each time
///
/// Each follow or unfollow is one batch of three writes: O(1). The count is
/// never worked out by counting documents.
class FollowRepo {
  FollowRepo._();
  static final FollowRepo instance = FollowRepo._();

  CollectionReference<Map<String, dynamic>>? get _mine => FirebaseRepo.userDoc()?.collection('following');

  /// Every shop I follow, newest first, as {id, shopName, since}.
  /// [fresh] asks the server, for pull down to refresh on Profile (US-018).
  /// A fresh read that comes back empty may just mean the phone is offline,
  /// so it checks the phone's copy before trusting it. After a server answer
  /// that copy is up to date too, so a list that really is empty stays empty.
  /// One query either way: O(shops I follow).
  Future<List<Map<String, dynamic>>> list({bool fresh = false}) async {
    final col = _mine;
    if (col == null) return [];
    final q = col.orderBy('since', descending: true);
    var docs = await FirebaseRepo.query(q, key: col.path, fresh: fresh);
    if (fresh && docs.isEmpty) docs = await FirebaseRepo.query(q, key: col.path);
    return [for (final d in docs) {...d.data(), 'id': d.id}];
  }

  void follow(String shopId, String shopName) => _change(shopId, shopName, follow: true);

  void unfollow(String shopId) => _change(shopId, '', follow: false);

  void _change(String shopId, String shopName, {required bool follow}) {
    final uid = FirebaseRepo.uid;
    final mine = _mine;
    if (uid == null || mine == null) return;
    final shop = FirebaseRepo.db.collection('shops').doc(shopId);
    final batch = FirebaseRepo.db.batch();
    if (follow) {
      final now = DateTime.now().millisecondsSinceEpoch;
      batch.set(mine.doc(shopId), {'shopName': shopName, 'since': now});
      batch.set(shop.collection('followers').doc(uid), {'since': now});
    } else {
      batch.delete(mine.doc(shopId));
      batch.delete(shop.collection('followers').doc(uid));
    }
    batch.update(shop, {'followers': FieldValue.increment(follow ? 1 : -1)});
    FirebaseRepo.write(batch.commit(), follow ? 'follow' : 'unfollow');
  }
}
