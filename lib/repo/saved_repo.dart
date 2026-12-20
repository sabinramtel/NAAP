import 'firebase_repo.dart';

/// Saved items (US-055, US-056), at users/{uid}/saved/{postId}. Each record
/// keeps the price when it was saved, so Saved can show a price drop.
class SavedRepo {
  SavedRepo._();
  static final SavedRepo instance = SavedRepo._();

  /// Every saved item, newest first, as {id, priceNpr, savedAt}.
  /// [fresh] asks the server, for pull down to refresh on Profile (US-018).
  /// An empty fresh answer may mean the phone is offline, so it checks the
  /// phone's copy before trusting it, the same as FollowRepo.list.
  /// One query either way: O(saved items).
  Future<List<Map<String, dynamic>>> list({bool fresh = false}) async {
    final col = FirebaseRepo.userDoc()?.collection('saved');
    if (col == null) return [];
    final q = col.orderBy('savedAt', descending: true);
    var docs = await FirebaseRepo.query(q, key: col.path, fresh: fresh);
    if (fresh && docs.isEmpty) docs = await FirebaseRepo.query(q, key: col.path);
    return [for (final d in docs) {...d.data(), 'id': d.id}];
  }

  void save(String postId, int priceNpr) {
    final doc = FirebaseRepo.userDoc()?.collection('saved').doc(postId);
    if (doc == null) return;
    FirebaseRepo.write(doc.set({'priceNpr': priceNpr, 'savedAt': DateTime.now().millisecondsSinceEpoch}), 'save');
  }

  void remove(String postId) {
    final doc = FirebaseRepo.userDoc()?.collection('saved').doc(postId);
    if (doc == null) return;
    FirebaseRepo.write(doc.delete(), 'unsave');
  }
}
