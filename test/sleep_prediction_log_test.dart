import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:brewclock/models/sleep_prediction_log.dart';
import 'package:brewclock/services/sleep/sleep_prediction_service.dart';
import 'package:brewclock/services/sleep/sleep_predictor.dart';

void main() {
  test('one document per day: the date is the document id', () {
    expect(SleepPredictionLog.dateKey(DateTime(2026, 12, 16, 22, 30)), '2026-12-16');
    expect(SleepPredictionLog.dateKey(DateTime(2027, 1, 5)), '2027-01-05');
  });

  test('what gets saved to Firestore', () {
    const log = SleepPredictionLog(
      date: '2026-12-16',
      predictedHours: 6.95,
      fromServer: true,
      inputs: {'Age': 37, 'Caffeine_mg': 220},
    );
    final map = log.toMap();

    expect(map['date'], '2026-12-16');
    expect(map['predictedHours'], 6.95);
    expect(map['source'], 'server');
    expect(map['inputs'], {'Age': 37, 'Caffeine_mg': 220});
    expect(map['updatedAt'], isA<FieldValue>()); // set by Firestore's clock
  });

  test('reading a saved document back', () {
    final log = SleepPredictionLog.fromMap({
      'date': '2026-12-16',
      'predictedHours': 7,
      'source': 'app',
      'inputs': {'Age': 22, 'Smoking': 0},
      'updatedAt': Timestamp.fromDate(DateTime(2026, 12, 16, 20)),
    });

    expect(log.predictedHours, 7.0);
    expect(log.fromServer, isFalse);
    expect(log.inputs, {'Age': 22.0, 'Smoking': 0.0});
    expect(log.updatedAt, DateTime(2026, 12, 16, 20));
  });

  test('a prediction carries all 9 inputs by name', () {
    final prediction = SleepPredictionService.predict(
      coffeeLogs: const [],
      sleepGoalHours: 8,
    );
    expect(prediction.inputs.keys.toList(), SleepPredictor.featureNames);
    expect(prediction.inputs['Caffeine_mg'], 0);
  });
}
