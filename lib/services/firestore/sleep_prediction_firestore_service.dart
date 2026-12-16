import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../models/sleep_prediction_log.dart';

class SleepPredictionFirestoreService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static User? get currentUser => FirebaseAuth.instance.currentUser;

  static CollectionReference<Map<String, dynamic>> get predictionsCollection {
    final user = currentUser;

    if (user == null) {
      throw Exception('No user is currently signed in');
    }

    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('sleep_predictions');
  }

  // The screens rebuild often. Remember what was saved last, so the same
  // prediction isn't written to Firestore again and again.
  static String? _lastSaved;

  /// Saves (or updates) the prediction for [log.date].
  /// One document per day: a newer prediction for the same day replaces it.
  static Future<void> savePrediction(SleepPredictionLog log) async {
    if (currentUser == null) return;

    final String signature =
        '${currentUser!.uid}|${log.date}|${log.predictedHours}|${log.fromServer}';
    if (signature == _lastSaved) return;
    _lastSaved = signature;

    try {
      await predictionsCollection.doc(log.date).set(log.toMap());
    } catch (error) {
      _lastSaved = null; // try again next time
      debugPrint('Could not save sleep prediction: $error');
    }
  }

  /// The prediction saved for one night ("2026-12-16"), or null if none.
  static Future<SleepPredictionLog?> getPrediction(String date) async {
    if (currentUser == null) return null;

    final doc = await predictionsCollection.doc(date).get();
    final data = doc.data();
    return data == null ? null : SleepPredictionLog.fromMap(data);
  }

  /// All saved predictions, oldest first.
  static Stream<List<SleepPredictionLog>> getPredictions() {
    final user = currentUser;

    if (user == null) {
      return Stream.value([]);
    }

    return predictionsCollection
        .orderBy('date', descending: false)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return SleepPredictionLog.fromMap(doc.data());
          }).toList();
        });
  }
}
