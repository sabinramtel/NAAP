import 'package:cloud_firestore/cloud_firestore.dart';

import 'firebase_repo.dart';

/// The account record and profile in Firestore, at users/{uid}
/// (US-001, US-011 to US-016). One document: O(1).
class ProfileRepo {
  ProfileRepo._();
  static final ProfileRepo instance = ProfileRepo._();

  /// Name and email, written at sign up and every login.
  void saveAccount({required String name, required String email}) {
    final doc = FirebaseRepo.userDoc();
    if (doc == null) return;
    FirebaseRepo.write(
      doc.set({'name': name, 'email': email, 'lastLogin': DateTime.now().millisecondsSinceEpoch},
          SetOptions(merge: true)),
      'account',
    );
  }

  /// The profile as saved by setup, or null before setup.
  /// [fresh] asks the server, for pull down to refresh on Profile (US-018),
  /// and uses the phone's copy when offline. One document: O(1).
  Future<Map<String, dynamic>?> readProfile({bool fresh = false}) async {
    final doc = FirebaseRepo.userDoc();
    final data = fresh && doc != null ? await FirebaseRepo.readFresh(doc) : await FirebaseRepo.read(doc);
    final map = data?['profile'];
    return map is Map ? Map<String, dynamic>.from(map) : null;
  }

  void saveProfile(String name, Map<String, dynamic> profile) {
    final doc = FirebaseRepo.userDoc();
    if (doc == null) return;
    FirebaseRepo.write(doc.set({'name': name, 'profile': profile}, SetOptions(merge: true)), 'profile');
  }
}
