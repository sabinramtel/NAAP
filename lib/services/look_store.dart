import 'package:flutter/foundation.dart';

import '../models/saved_look.dart';
import '../repo/look_repo.dart';

/// Saved try-on looks (US-083), through LookRepo. Kept in a Map by id
/// (post and size), newest first, so "is this look saved?" is O(1).
///
/// US-082: nothing about a try-on reaches the server unless I save the look,
/// and a saved look keeps no picture. Privacy and data shows the count and
/// can delete them all.
class LookStore {
  LookStore._();
  static final LookStore instance = LookStore._();

  final ValueNotifier<int> revision = ValueNotifier<int>(0);

  final Map<String, SavedLook> _looks = {};
  Future<void>? _loading;

  Future<List<SavedLook>> load() async {
    await (_loading ??= _read());
    return looks;
  }

  Future<void> _read() async {
    final saved = await LookRepo.instance.list();
    _looks
      ..clear()
      ..addEntries([for (final json in saved) SavedLook.fromJson(json)].map((l) => MapEntry(l.id, l)));
    revision.value++;
  }

  List<SavedLook> get looks {
    final list = _looks.values.toList()..sort((a, b) => b.savedAt.compareTo(a.savedAt)); // O(n log n), n small
    return list;
  }

  int get count => _looks.length;

  bool isSaved(String postId, String size) => _looks.containsKey(SavedLook.idFor(postId, size));

  /// AC1: saves the look. Returns false when it was already saved (AC3).
  Future<bool> save(SavedLook look) async {
    await load();
    if (_looks.containsKey(look.id)) return false;
    _looks[look.id] = look;
    LookRepo.instance.save(look.id, look.toJson());
    revision.value++;
    return true;
  }

  /// AC4: removes one saved look.
  void delete(String id) {
    if (_looks.remove(id) == null) return;
    LookRepo.instance.delete(id);
    revision.value++;
  }

  /// US-082: removes every saved look, from Privacy and data.
  Future<void> deleteAll() async {
    await load();
    LookRepo.instance.deleteAll(_looks.keys.toList());
    _looks.clear();
    revision.value++;
  }

  void clear() {
    _looks.clear();
    _loading = null;
  }
}