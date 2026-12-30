import 'package:cloud_firestore/cloud_firestore.dart';

import 'firebase_repo.dart';

/// Saved try-on looks (US-083), at users/{uid}/looks/{postId_size}. Only the
/// garment's shape and colour are stored, never a picture (US-082), and the
/// folder is private to me under the existing rules.
class LookRepo {
  LookRepo._();
  static final LookRepo instance = LookRepo._();

  CollectionReference<Map<String, dynamic>>? get _col => FirebaseRepo.userDoc()?.collection('looks');

  /// Every saved look, newest first: O(looks).
  Future<List<Map<String, dynamic>>> list() async {
    final col = _col;
    if (col == null) return [];
    final docs = await FirebaseRepo.query(col.orderBy('savedAt', descending: true), key: col.path);
    return [for (final d in docs) d.data()];
  }

  void save(String id, Map<String, dynamic> look) {
    final col = _col;
    if (col == null) return;
    FirebaseRepo.write(col.doc(id).set(look), 'save look');
  }

  void delete(String id) {
    final col = _col;
    if (col == null) return;
    FirebaseRepo.write(col.doc(id).delete(), 'delete look');
  }

  /// US-082: every saved look in one batch, from Privacy and data.
  void deleteAll(Iterable<String> ids) {
    final col = _col;
    if (col == null) return;
    final batch = FirebaseRepo.db.batch();
    for (final id in ids) {
      batch.delete(col.doc(id));
    }
    FirebaseRepo.write(batch.commit(), 'delete looks');
  }
}