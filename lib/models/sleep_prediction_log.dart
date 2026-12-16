import 'package:cloud_firestore/cloud_firestore.dart';

/// One saved sleep prediction (one per day) in Firestore:
///   users/{uid}/sleep_predictions/{yyyy-MM-dd}
class SleepPredictionLog {
  final String date; // "2026-12-16" = the day the coffee was drunk (tonight's sleep)
  final double predictedHours;
  final bool fromServer; // true = Flask API on Render, false = built-in formula
  final Map<String, double> inputs; // the 9 model inputs that were used
  final DateTime? updatedAt;

  const SleepPredictionLog({
    required this.date,
    required this.predictedHours,
    required this.fromServer,
    required this.inputs,
    this.updatedAt,
  });

  /// "2026-12-16" for the given day. Used as the document id.
  static String dateKey(DateTime day) =>
      "${day.year.toString().padLeft(4, '0')}-"
      "${day.month.toString().padLeft(2, '0')}-"
      "${day.day.toString().padLeft(2, '0')}";

  Map<String, dynamic> toMap() {
    return {
      'date': date,
      'predictedHours': predictedHours,
      'source': fromServer ? 'server' : 'app',
      'inputs': inputs,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory SleepPredictionLog.fromMap(Map<String, dynamic> map) {
    final rawInputs = (map['inputs'] as Map<String, dynamic>?) ?? {};
    return SleepPredictionLog(
      date: map['date'] as String,
      predictedHours: (map['predictedHours'] as num).toDouble(),
      fromServer: map['source'] == 'server',
      inputs: rawInputs.map(
        (key, value) => MapEntry(key, (value as num).toDouble()),
      ),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}
