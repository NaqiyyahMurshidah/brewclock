// calculate how much caffeine remains based on how log ago it was consumed
import 'dart:math';
import 'package:fl_chart/fl_chart.dart';

import '../../models/coffee_log.dart';

class ActiveCaffeineCalc {
  static double calculateTotalActivateCaffeine({
    required List<CaffeineLog> logs,
    required DateTime now,
    double halfLifeHours = 5.0,
  }) {
    double total = 0;

    for (final log in logs) {
      final double hoursPassed =
          now.difference(log.consumedAt).inMinutes / 60.0;

      if (hoursPassed < 0) {
        continue;
      }

      final double remaining =
          (log.caffeineMg * pow(0.5, hoursPassed / halfLifeHours)).toDouble();

      total += remaining;
    }

    return total;
  }

  /// The next bedtime from [now]. [bedtimeMinutes] is minutes after midnight
  /// (1380 = 11:00 PM), as saved on the Goals screen.
  /// If today's bedtime has already passed, it is tomorrow's.
  static DateTime nextBedtime({
    required DateTime now,
    required int bedtimeMinutes,
  }) {
    final DateTime todayBedtime = DateTime(
      now.year,
      now.month,
      now.day,
    ).add(Duration(minutes: bedtimeMinutes));

    return todayBedtime.isBefore(now)
        ? todayBedtime.add(const Duration(days: 1))
        : todayBedtime;
  }

  static List<FlSpot> generateDecayCurve({
    required List<CaffeineLog> logs,
    required DateTime startTime,
    int hoursToShow = 12,
    double halfLifeHours = 5.0,
  }) {
    final List<FlSpot> spots = [];

    for (int hour = 0; hour <= hoursToShow; hour++) {
      final DateTime pointTime = startTime.add(Duration(hours: hour));

      final double caffeineAtPoint = calculateTotalActivateCaffeine(
        logs: logs,
        now: pointTime,
        halfLifeHours: halfLifeHours,
      );

      spots.add(FlSpot(hour.toDouble(), caffeineAtPoint));
    }

    return spots;
  }
}
