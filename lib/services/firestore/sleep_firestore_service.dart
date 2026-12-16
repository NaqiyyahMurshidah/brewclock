import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../models/sleep_log.dart';
import '../../models/sleep_prediction_log.dart';

class SleepFirestoreService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static User? get currentUser => FirebaseAuth.instance.currentUser;

  static CollectionReference<Map<String, dynamic>> get sleepLogsCollection {
    final user = currentUser;

    if (user == null) {
      throw Exception('No user is currently signed in');
    }

    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('sleep_logs');
  }

  /// Saves last night's sleep. One document per wake-up day
  /// (e.g. sleep_logs/2026-12-17), so logging the same night again
  /// (the card's "Edit") replaces it instead of adding a duplicate.
  static Future<void> addSleepLog(SleepLog log) async {
    await sleepLogsCollection
        .doc(SleepPredictionLog.dateKey(log.wakeTime))
        .set(log.toMap());
  }

  // The day the user closed the morning check-in without saving, stored on
  // users/{uid} so the app doesn't ask again that day.
  static const String _skippedKey = 'sleepCheckInSkippedOn';

  static Future<String?> getCheckInSkippedOn() async {
    final user = currentUser;
    if (user == null) return null;

    final doc = await _firestore.collection('users').doc(user.uid).get();
    return doc.data()?[_skippedKey] as String?;
  }

  static Future<void> skipCheckIn(DateTime day) async {
    final user = currentUser;
    if (user == null) return;

    await _firestore.collection('users').doc(user.uid).set({
      _skippedKey: SleepPredictionLog.dateKey(day),
    }, SetOptions(merge: true));
  }

  static Stream<List<SleepLog>> getSleepLogs() {
    final user = currentUser;

    if (user == null) {
      return Stream.value([]);
    }

    return sleepLogsCollection
        .orderBy('wakeTime', descending: false)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return SleepLog.fromMap(doc.data());
          }).toList();
        });
  }
}
