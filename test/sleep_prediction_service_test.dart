import 'package:flutter_test/flutter_test.dart';

import 'package:brewclock/models/coffee_log.dart';
import 'package:brewclock/services/sleep/sleep_predictor.dart';
import 'package:brewclock/services/sleep/sleep_prediction_service.dart';

CaffeineLog _cafe(int mg, DateTime at) => CaffeineLog.cafe(
  drinkName: "Latte",
  size: "M",
  sizeOz: 12,
  shots: 1,
  caffeineMg: mg,
  consumedAt: at,
);

void main() {
  test('score, stars and label follow the predicted hours vs goal', () {
    expect(SleepPredictionService.scoreFor(8, 8), 100);
    expect(SleepPredictionService.scoreFor(6.96, 8), 87);
    expect(SleepPredictionService.scoreFor(10, 8), 100); // never above 100
    expect(SleepPredictionService.starsFor(87), 4.5);
    expect(SleepPredictionService.starsFor(50), 2.5);
    expect(SleepPredictionService.labelFor(92), "Deeply restful");
    expect(SleepPredictionService.labelFor(80), "Restful");
    expect(SleepPredictionService.labelFor(65), "Light sleep");
    expect(SleepPredictionService.labelFor(40), "Restless");
  });

  test('sleep goal works in hours (Goals screen) or minutes (default)', () {
    expect(SleepPredictionService.goalToHours(8), 8);
    expect(SleepPredictionService.goalToHours(480), 8);
  });

  test('coffee logs are averaged per day before asking the model', () {
    // 2 days: day 1 has 2 cups (100 + 120 mg), day 2 has 2 cups (100 + 120 mg)
    // -> 2 cups/day and 220 mg/day
    final logs = [
      _cafe(100, DateTime(2026, 12, 14, 8)),
      _cafe(120, DateTime(2026, 12, 14, 14)),
      _cafe(100, DateTime(2026, 12, 15, 8)),
      _cafe(120, DateTime(2026, 12, 15, 14)),
    ];
    const profile = SleepProfile.placeholder;

    final result = SleepPredictionService.predict(
      coffeeLogs: logs,
      sleepGoalHours: 8,
      profile: profile,
    );

    final expected = SleepPredictor.predictHours(
      SleepPredictionInput(
        age: profile.age,
        gender: profile.gender,
        coffeeCups: 2,
        caffeineMg: 220,
        sleepQuality: profile.sleepQuality,
        bmi: profile.bmi,
        stressLevel: profile.stressLevel,
        activityHours: profile.activityHours,
        smoker: profile.smoker,
      ),
    );
    expect(result.predictedHours, closeTo(expected, 1e-9));
  });

  test('no coffee logged still gives a prediction', () {
    final result = SleepPredictionService.predict(
      coffeeLogs: const [],
      sleepGoalHours: 8,
    );
    expect(result.predictedHours, greaterThan(0));
    expect(result.score, inInclusiveRange(0, 100));
  });
}
