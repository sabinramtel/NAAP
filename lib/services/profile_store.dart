import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_profile.dart';
import '../repo/firebase_repo.dart';
import '../repo/profile_repo.dart';
import 'auth_service.dart';

/// The profile from setup (US-011 to US-016), saved in Firestore through
/// ProfileRepo (users/{uid}, field "profile"). Logging in on a new phone
/// brings it back.
///
/// The profile photo stays on this phone: only its file path is kept, in the
/// phone's settings, because a path means nothing on another phone and photos
/// are never uploaded. The onboarding flag also stays on the phone (US-009),
/// since it is about this device, not the account.
///
/// Load and save each touch one document: O(1).
///
/// The profile is also kept in memory for the signed-in account. Every setup
/// step reads it twice (once to update it, once to find the next step), so
/// after the first read those reads cost no network at all. The copy is
/// keyed by account id, so another account never sees it, and it is replaced
/// on every save, so it is never out of date on this phone.
class ProfileStore {
  ProfileStore._();
  static final ProfileStore instance = ProfileStore._();

  static const String _onboardingKey = 'naap_onboarding_done';

  /// Goes up by one on every save. Screens that show sizes (Home, product
  /// pages) listen to it, so a fit change in Profile updates them (US-013).
  final ValueNotifier<int> revision = ValueNotifier<int>(0);

  String _photoKey(String email) => 'naap_photo_${email.toLowerCase()}';

  // In-memory copy: one profile, O(1) space.
  String? _cachedUid;
  Map<String, dynamic>? _cached;

  /// [fresh] skips the copy in memory and asks the server (US-018 pull down
  /// to refresh). If the profile changed on another phone, [revision] goes
  /// up so Home and the size screens follow it.
  Future<Map<String, dynamic>?> _readProfile({bool fresh = false}) async {
    final uid = FirebaseRepo.uid;
    if (!fresh && uid != null && uid == _cachedUid && _cached != null) return Map<String, dynamic>.from(_cached!);
    final json = await ProfileRepo.instance.readProfile(fresh: fresh);
    if (uid != null && json != null) {
      final changed = fresh && uid == _cachedUid && !_same(_cached, json);
      _cachedUid = uid;
      _cached = Map<String, dynamic>.from(json);
      if (changed) revision.value++;
    }
    return json;
  }

  /// The profile holds a few plain values, so comparing them as text is
  /// O(profile size) and catches a change in any field, lists included.
  static bool _same(Map<String, dynamic>? a, Map<String, dynamic> b) {
    try {
      return jsonEncode(a) == jsonEncode(b);
    } catch (_) {
      return false; // a value that can't be written as text: treat as changed
    }
  }

  /// [email] picks the photo on this phone. The profile itself always comes
  /// from the signed-in account's folder. [fresh] asks the server.
  Future<UserProfile?> load(String email, {bool fresh = false}) async {
    final json = await _readProfile(fresh: fresh);
    if (json == null) return null;
    final prefs = await SharedPreferences.getInstance();
    json['photoPath'] = prefs.getString(_photoKey(email));
    return UserProfile.fromJson(json);
  }

  Future<void> save(String email, UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    final photo = profile.photoPath;
    if (photo == null) {
      await prefs.remove(_photoKey(email));
    } else {
      await prefs.setString(_photoKey(email), photo);
    }
    final json = profile.toJson()..remove('photoPath');
    ProfileRepo.instance.saveProfile(profile.name, json);
    _cachedUid = FirebaseRepo.uid;
    _cached = Map<String, dynamic>.from(json);
    revision.value++;
  }

  /// The signed-in user's profile, or null before setup starts.
  Future<UserProfile?> loadCurrent() => load(AuthService.instance.currentUser?.email ?? '');

  /// Reads the latest saved profile, applies [change] and saves it. Every setup
  /// step uses this, so no step can overwrite a field another step just saved.
  Future<void> updateCurrent(UserProfile Function(UserProfile profile) change) async {
    final user = AuthService.instance.currentUser;
    final email = user?.email ?? '';
    final current = await load(email) ?? UserProfile(name: user?.name ?? '');
    await save(email, change(current));
  }

  // US-009: welcome screens are shown only once on this phone.
  Future<bool> hasSeenOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_onboardingKey) ?? false;
  }

  Future<void> markOnboardingSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingKey, true);
  }
}
