// Compares the sleep the model PREDICTED with the sleep the user LOGGED.
//
//   sleep_predictions/2026-12-16  predictedHours 7.02   (made from Tue's coffee)
//   sleep_logs (woke Wed 17 Dec)  duration 6h 40m       (what really happened)
//   -> night of 16 Dec: slept 22 min less than predicted

import '../../models/sleep_log.dart';
import '../../models/sleep_prediction_log.dart';
import 'sleep_check_in.dart';

/// One night: the prediction next to what really happened.
class NightComparison {
  final String nightKey; // "2026-12-16" = the evening the user went to bed
  final SleepLog log;
  final double predictedHours;
  final bool predictionFromServer;

  const NightComparison({
    required this.nightKey,
    required this.log,
    required this.predictedHours,
    required this.predictionFromServer,
  });

  double get actualHours => log.duration.inMinutes / 60;

  /// Actual minus predicted, in minutes.
  /// Negative = slept less than predicted, positive = slept more.
  int get differenceMinutes => ((actualHours - predictedHours) * 60).round();
}

/// All compared nights plus how accurate the model was over them.
class SleepComparisonSummary {
  final List<NightComparison> nights; // newest first

  /// Logged nights that had no saved prediction (can't be compared).
  final int nightsWithoutPrediction;

  const SleepComparisonSummary({
    required this.nights,
    required this.nightsWithoutPrediction,
  });

  bool get isEmpty => nights.isEmpty;

  NightComparison? get latest => nights.isEmpty ? null : nights.first;

  /// Average size of the miss, ignoring direction (e.g. 32 = "±32 min").
  /// This is the same measure as the model's test error (MAE).
  double get averageErrorMinutes => nights.isEmpty
      ? 0
      : nights.fold<int>(0, (sum, n) => sum + n.differenceMinutes.abs()) /
            nights.length;

  /// Average miss WITH direction. Negative = the model usually predicts
  /// more sleep than the user really gets.
  double get averageDifferenceMinutes => nights.isEmpty
      ? 0
      : nights.fold<int>(0, (sum, n) => sum + n.differenceMinutes) /
            nights.length;
}

class SleepComparison {
  /// Matches each sleep log with the prediction saved for its night.
  /// If a night was logged twice, the last log wins.
  static SleepComparisonSummary compare({
    required List<SleepLog> sleepLogs,
    required List<SleepPredictionLog> predictions,
  }) {
    final Map<String, SleepPredictionLog> predictionByNight = {
      for (final p in predictions) p.date: p,
    };

    final Map<String, SleepLog> logByNight = {
      for (final log in sleepLogs) SleepCheckIn.nightKeyFor(log.wakeTime): log,
    };

    final List<NightComparison> nights = [];
    int withoutPrediction = 0;

    logByNight.forEach((night, log) {
      final SleepPredictionLog? prediction = predictionByNight[night];
      if (prediction == null) {
        withoutPrediction++;
        return;
      }
      nights.add(
        NightComparison(
          nightKey: night,
          log: log,
          predictedHours: prediction.predictedHours,
          predictionFromServer: prediction.fromServer,
        ),
      );
    });

    // "2026-12-16" sorts correctly as text
    nights.sort((a, b) => b.nightKey.compareTo(a.nightKey));

    return SleepComparisonSummary(
      nights: nights,
      nightsWithoutPrediction: withoutPrediction,
    );
  }

  /// "7h 1m"
  static String formatHours(double hours) {
    final int minutes = (hours * 60).round();
    return "${minutes ~/ 60}h ${minutes % 60}m";
  }

  /// "+15 min", "−1h 5m", "0 min"
  static String formatDifference(int minutes) {
    if (minutes == 0) return "0 min";
    final String sign = minutes > 0 ? "+" : "−";
    final int size = minutes.abs();
    final String body = size < 60
        ? "$size min"
        : "${size ~/ 60}h ${size % 60}m";
    return "$sign$body";
  }
}
