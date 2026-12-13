import 'package:flutter/foundation.dart';

import '../models/measurements.dart';
import '../models/scan_record.dart';
import 'family_store.dart';
import 'measurement_store.dart';

class ScanRepo {
  ScanRepo._();
  static final ScanRepo instance = ScanRepo._();

  Future<List<Map<String, dynamic>>> list(String owner) async => [];

  void add(String owner, String id, Map<String, dynamic> json) {}

  void delete(String owner, String id) {}
}

/// Every body scan for one account (US-036), saved in Firestore through
/// ScanRepo (users/{uid}/people/{owner}/scans). Only the numbers are saved,
/// never the photos. US-043: [owner] is 'me' or the family member being
/// shopped for, so each person has their own history.
class ScanHistoryStore {
  ScanHistoryStore._();
  static final ScanHistoryStore instance = ScanHistoryStore._();

  final ValueNotifier<int> revision = ValueNotifier<int>(0);

  Future<String> _owner(String email) => FamilyStore.instance.ownerId(email);

  Future<List<ScanRecord>> loadAll(String email) async {
    final list = await ScanRepo.instance.list(await _owner(email));
    return [for (final json in list) ScanRecord.fromJson(json)];
  }

  Future<void> save(String email, Measurements measurements) async {
    final now = DateTime.now();
    final record = ScanRecord(
      id: now.millisecondsSinceEpoch.toString(),
      scannedAt: now,
      measurements: measurements,
    );
    ScanRepo.instance.add(await _owner(email), record.id, record.toJson());
    await MeasurementStore.instance.save(email, measurements);
    revision.value++;
  }

  Future<bool> delete(String email, String id) async {
    final existing = await loadAll(email);
    final before = existing.length;
    existing.removeWhere((r) => r.id == id);
    if (existing.length == before) return false;

    ScanRepo.instance.delete(await _owner(email), id);

    if (existing.isNotEmpty) {
      await MeasurementStore.instance.save(email, existing.first.measurements);
    } else {
      await MeasurementStore.instance.clear(email);
    }
    revision.value++;
    return true;
  }
}
