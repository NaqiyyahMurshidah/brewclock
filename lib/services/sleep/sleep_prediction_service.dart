// Turns the user's coffee logs into a sleep prediction for the
// "Quality Score" card on the Statistics screen.
//
//   coffee logs  ->  cups/day + mg/day  ->  SleepPredictor  ->  hours
//   hours vs sleep goal  ->  score /100  ->  stars + label

import 'dart:async';

import '../../models/coffee_log.dart';
import '../../models/sleep_prediction_log.dart';
import '../firestore/sleep_prediction_firestore_service.dart';
import 'sleep_api_service.dart';
import 'sleep_predictor.dart';

// The parts of the model's input that come from the user's profile.
class SleepProfile {
  final double age;
  final Gender gender;
  final double bmi;
  final StressLevel stressLevel;
  final double activityHours;
  final bool smoker;
  final SleepQuality sleepQuality;

  const SleepProfile({
    required this.age,
    required this.gender,
    required this.bmi,
    required this.stressLevel,
    required this.activityHours,
    required this.smoker,
    required this.sleepQuality,
  });

  // TODO(Step 4): replace with the user's real answers from their profile.
  // The app doesn't ask for these yet, so these are typical survey values.
  static const placeholder = SleepProfile(
    age: 22,
    gender: Gender.female,
    bmi: 22,
    stressLevel: StressLevel.medium,
    activityHours: 3,
    smoker: false,
    sleepQuality: SleepQuality.good,
  );
}

class SleepPrediction {
  final double predictedHours;
  final int score; // 0 - 100
  final double stars; // 0 - 5, in half stars
  final String label;
  final bool fromServer; // true = Flask API answered, false = built-in formula
  final Map<String, double> inputs; // the 9 inputs the model used, by name

  const SleepPrediction({
    required this.predictedHours,
    required this.score,
    required this.stars,
    required this.label,
    this.fromServer = false,
    this.inputs = const {},
  });

  /// e.g. "6h 57m"
  String get predictedText {
    final int totalMinutes = (predictedHours * 60).round();
    return "${totalMinutes ~/ 60}h ${totalMinutes % 60}m";
  }
}

class SleepPredictionService {
  /// [coffeeLogs] = the logs for the selected period (today / week / month).
  /// [sleepGoalHours] = the user's sleep goal in hours (e.g. 8).
  ///
  /// Uses the built-in formula on the phone (instant, works offline).
  static SleepPrediction predict({
    required List<CaffeineLog> coffeeLogs,
    required double sleepGoalHours,
    SleepProfile profile = SleepProfile.placeholder,
  }) {
    final input = buildInput(coffeeLogs: coffeeLogs, profile: profile);
    final double hours = SleepPredictor.predictHours(input);
    return _result(input, hours, sleepGoalHours, fromServer: false);
  }

  /// Same as [predict], but asks the Flask server first.
  /// If the server can't be reached, it falls back to the built-in formula.
  ///
  /// [saveForDay]: if given, the prediction is also saved to Firestore
  /// (users/{uid}/sleep_predictions/{that day}).
  static Future<SleepPrediction> predictOnline({
    required List<CaffeineLog> coffeeLogs,
    required double sleepGoalHours,
    SleepProfile profile = SleepProfile.placeholder,
    DateTime? saveForDay,
  }) async {
    final input = buildInput(coffeeLogs: coffeeLogs, profile: profile);
    final double? serverHours = await SleepApiService.predictHours(input);

    final SleepPrediction result = serverHours != null
        ? _result(input, serverHours, sleepGoalHours, fromServer: true)
        : _result(
            input,
            SleepPredictor.predictHours(input),
            sleepGoalHours,
            fromServer: false,
          );

    if (saveForDay != null) {
      // Save in the background; the card doesn't wait for Firestore.
      unawaited(
        SleepPredictionFirestoreService.savePrediction(
          SleepPredictionLog(
            date: SleepPredictionLog.dateKey(saveForDay),
            predictedHours: result.predictedHours,
            fromServer: result.fromServer,
            inputs: result.inputs,
          ),
        ),
      );
    }

    return result;
  }

  /// Turns coffee logs + profile into the model's 9 inputs.
  static SleepPredictionInput buildInput({
    required List<CaffeineLog> coffeeLogs,
    SleepProfile profile = SleepProfile.placeholder,
  }) {
    // The model was trained on "per day" numbers, so average per day.
    final daysWithCoffee = coffeeLogs
        .map((log) => DateTime(
              log.consumedAt.year,
              log.consumedAt.month,
              log.consumedAt.day,
            ))
        .toSet()
        .length;

    final double cupsPerDay =
        daysWithCoffee == 0 ? 0 : coffeeLogs.length / daysWithCoffee;

    final int totalMg = coffeeLogs.fold(0, (sum, log) => sum + log.caffeineMg);
    final double mgPerDay = daysWithCoffee == 0 ? 0 : totalMg / daysWithCoffee;

    return SleepPredictionInput(
      age: profile.age,
      gender: profile.gender,
      coffeeCups: cupsPerDay,
      caffeineMg: mgPerDay,
      sleepQuality: profile.sleepQuality,
      bmi: profile.bmi,
      stressLevel: profile.stressLevel,
      activityHours: profile.activityHours,
      smoker: profile.smoker,
    );
  }

  // Score = how close the predicted sleep is to the goal.
  static SleepPrediction _result(
    SleepPredictionInput input,
    double hours,
    double sleepGoalHours, {
    required bool fromServer,
  }) {
    final int score = scoreFor(hours, sleepGoalHours);
    final List<double> features = SleepPredictor.clampedFeatures(input);
    return SleepPrediction(
      predictedHours: hours,
      score: score,
      stars: starsFor(score),
      label: labelFor(score),
      fromServer: fromServer,
      inputs: {
        for (int i = 0; i < features.length; i++)
          SleepPredictor.featureNames[i]: features[i],
      },
    );
  }

  static int scoreFor(double predictedHours, double goalHours) {
    if (goalHours <= 0) return 0;
    return (predictedHours / goalHours * 100).round().clamp(0, 100);
  }

  /// 100 -> 5 stars, 87 -> 4.5 stars, 50 -> 2.5 stars
  static double starsFor(int score) => (score / 20 * 2).round() / 2;

  static String labelFor(int score) {
    if (score >= 90) return "Deeply restful";
    if (score >= 75) return "Restful";
    if (score >= 60) return "Light sleep";
    return "Restless";
  }

  /// Firestore stores the goal in hours (Goals screen, e.g. 8), but the
  /// stream's default is in minutes (480). Accept both.
  static double goalToHours(int storedGoal) =>
      storedGoal > 24 ? storedGoal / 60 : storedGoal.toDouble();
}
