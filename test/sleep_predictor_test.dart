import 'package:flutter_test/flutter_test.dart';

import 'package:brewclock/services/sleep/sleep_predictor.dart';

void main() {
  // The worked example exported from Colab (ml/brewclock_model.json).
  const example = SleepPredictionInput(
    age: 37,
    gender: Gender.male,
    coffeeCups: 2.3,
    caffeineMg: 220,
    sleepQuality: SleepQuality.good,
    bmi: 27.2,
    stressLevel: StressLevel.low,
    activityHours: 11,
    smoker: false,
  );

  test('gives the same answer as the Python model', () {
    expect(
      SleepPredictor.predictHours(example),
      closeTo(6.9546215603811845, 1e-9),
    );
  });

  test('builds the inputs in the training order with the right codes', () {
    expect(example.toFeatures(), [37, 0, 2.3, 220, 2, 27.2, 0, 11, 0]);
  });

  test('keeps inputs inside the training range', () {
    const tooMuch = SleepPredictionInput(
      age: 37,
      gender: Gender.male,
      coffeeCups: 2.3,
      caffeineMg: 5000, // far above the 742.2 mg max
      sleepQuality: SleepQuality.good,
      bmi: 27.2,
      stressLevel: StressLevel.low,
      activityHours: 11,
      smoker: false,
    );
    const atMax = SleepPredictionInput(
      age: 37,
      gender: Gender.male,
      coffeeCups: 2.3,
      caffeineMg: 742.2,
      sleepQuality: SleepQuality.good,
      bmi: 27.2,
      stressLevel: StressLevel.low,
      activityHours: 11,
      smoker: false,
    );
    expect(
      SleepPredictor.predictHours(tooMuch),
      SleepPredictor.predictHours(atMax),
    );
  });
}
