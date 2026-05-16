import 'package:hive_flutter/hive_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class OfflineCache {
  static const _boxName = 'passes_cache';
  static const _ridesBoxName = 'offline_rides';

  late Box _box;
  late Box _ridesBox;

  Future<void> init() async {
    _box = await Hive.openBox(_boxName);
    _ridesBox = await Hive.openBox(_ridesBoxName);
  }

  Future<void> syncDailyPasses() async {
    try {
      final now = DateTime.now();
      final snap = await FirebaseFirestore.instance
          .collection('passes')
          .where('status', isEqualTo: 'active')
          .where('valid_until', isGreaterThan: Timestamp.fromDate(now))
          .limit(500)
          .get();

      for (final doc in snap.docs) {
        final d = doc.data();
        await _box.put(doc.id, {
          'pass_name': d['pass_type_id'],
          'valid_until': (d['valid_until'] as Timestamp).toDate().toIso8601String(),
          'max_rides': d['max_rides'],
          'rides_used': d['rides_used'],
          'cached_at': now.toIso8601String(),
        });
      }
      await _box.put('last_synced', now.toIso8601String());
    } catch (_) {}
  }

  Map<String, dynamic>? getPass(String passId) {
    final data = _box.get(passId);
    if (data == null) return null;
    return Map<String, dynamic>.from(data as Map);
  }

  Future<void> cachePass(String passId, Map<String, dynamic> data) async {
    await _box.put(passId, data);
  }

  Future<void> saveOfflineRide(String passId, DateTime scannedAt) async {
    final key = 'ride_${DateTime.now().millisecondsSinceEpoch}';
    await _ridesBox.put(key, {
      'pass_id': passId,
      'scanned_at': scannedAt.toIso8601String(),
    });
  }

  List<Map<String, dynamic>> getPendingOfflineRides() {
    return _ridesBox.values
        .map((v) => Map<String, dynamic>.from(v as Map))
        .toList();
  }

  Future<void> clearOfflineRides() async {
    await _ridesBox.clear();
  }

  String? get lastSynced => _box.get('last_synced') as String?;
}
