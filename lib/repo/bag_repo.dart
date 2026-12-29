import 'package:cloud_firestore/cloud_firestore.dart';

import 'firebase_repo.dart';

/// My bag (US-084, US-085), at users/{uid}/bag/{postId_size}. It lives in my
/// own folder, so the existing rules keep it private, and Firestore keeps a
/// copy on the phone, so the bag opens offline too.
class BagRepo {
  BagRepo._();
  static final BagRepo instance = BagRepo._();

  CollectionReference<Map<String, dynamic>>? get _col => FirebaseRepo.userDoc()?.collection('bag');

  /// Every line, oldest first, as saved JSON: O(lines).
  Future<List<Map<String, dynamic>>> list() async {
    final col = _col;
    if (col == null) return [];
    final docs = await FirebaseRepo.query(col.orderBy('addedAt'), key: col.path);
    return [for (final d in docs) d.data()];
  }

  void save(String id, Map<String, dynamic> line) {
    final col = _col;
    if (col == null) return;
    FirebaseRepo.write(col.doc(id).set(line), 'bag line');
  }

  void remove(String id) {
    final col = _col;
    if (col == null) return;
    FirebaseRepo.write(col.doc(id).delete(), 'bag remove');
  }

  /// After an order is placed: every line in one batch. O(lines).
  void clear(Iterable<String> ids) {
    final col = _col;
    if (col == null) return;
    final batch = FirebaseRepo.db.batch();
    for (final id in ids) {
      batch.delete(col.doc(id));
    }
    FirebaseRepo.write(batch.commit(), 'bag clear');
  }
}