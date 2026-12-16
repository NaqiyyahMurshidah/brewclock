// The data behind the Tracker's "Caffeine in your body" chart.
//
//   2 h ago ──── now ─────────────── bedtime ── +1 h
//   (recent drinks)   (forecast: no more coffee)
//
// Plain Dart (no Firebase, no widgets) so it can be unit tested.

import 'dart:math' as math;

import '../../models/coffee_log.dart';
import 'active_caffeine_calc.dart';

class CaffeineCurvePoint {
  final DateTime time;
  final double mg;

  const CaffeineCurvePoint(this.time, this.mg);
}

class CaffeineCurve {
  /// BrewClock's guide: under this much caffeine, falling asleep is easier.
  static const double sleepFriendlyMg = 50;

  /// One point every 15 minutes.
  static const int stepMinutes = 15;

  final DateTime start; // 2 h before now, on the hour
  final DateTime end; // 1 h after bedtime (at least 6 h after now)
  final DateTime now;
  final DateTime bedtime;
  final List<CaffeineCurvePoint> points;

  /// Drinks between [start] and [now], shown as dots on the curve.
  final List<CaffeineCurvePoint> drinks;

  final double nowMg;
  final double bedtimeMg;

  /// When caffeine first drops below [sleepFriendlyMg] (now if it already
  /// is). Null if it stays above for the next 48 hours.
  final DateTime? sleepFriendlyAt;

  const CaffeineCurve({
    required this.start,
    required this.end,
    required this.now,
    required this.bedtime,
    required this.points,
    required this.drinks,
    required this.nowMg,
    required this.bedtimeMg,
    required this.sleepFriendlyAt,
  });

  bool get sleepFriendlyAtBedtime => bedtimeMg < sleepFriendlyMg;

  /// Hours from [start], the chart's x value.
  double xOf(DateTime time) => time.difference(start).inMinutes / 60;

  static double _mgAt(List<CaffeineLog> logs, DateTime time) =>
      ActiveCaffeineCalc.calculateTotalActivateCaffeine(logs: logs, now: time);

  static CaffeineCurve build({
    required List<CaffeineLog> logs,
    required DateTime now,
    required DateTime bedtime,
  }) {
    final DateTime twoHoursAgo = now.subtract(const Duration(hours: 2));
    final DateTime start = DateTime(
      twoHoursAgo.year,
      twoHoursAgo.month,
      twoHoursAgo.day,
      twoHoursAgo.hour,
    );

    final DateTime afterBed = bedtime.add(const Duration(hours: 1));
    final DateTime minEnd = now.add(const Duration(hours: 6));
    final DateTime end = afterBed.isAfter(minEnd) ? afterBed : minEnd;

    // Only drinks up to now: the forecast assumes no more coffee
    final List<CaffeineLog> drunk = logs
        .where((log) => !log.consumedAt.isAfter(now))
        .toList();

    final List<CaffeineCurvePoint> points = [];
    for (
      DateTime t = start;
      !t.isAfter(end);
      t = t.add(const Duration(minutes: stepMinutes))
    ) {
      points.add(CaffeineCurvePoint(t, _mgAt(drunk, t)));
    }

    final List<CaffeineCurvePoint> drinks = [
      for (final log in drunk)
        if (!log.consumedAt.isBefore(start))
          CaffeineCurvePoint(log.consumedAt, _mgAt(drunk, log.consumedAt)),
    ];

    // First time (in 5-minute steps) it is under the guide
    DateTime? friendlyAt;
    for (int minutes = 0; minutes <= 48 * 60; minutes += 5) {
      final DateTime t = now.add(Duration(minutes: minutes));
      if (_mgAt(drunk, t) < sleepFriendlyMg) {
        friendlyAt = t;
        break;
      }
    }

    return CaffeineCurve(
      start: start,
      end: end,
      now: now,
      bedtime: bedtime,
      points: points,
      drinks: drinks,
      nowMg: _mgAt(drunk, now),
      bedtimeMg: _mgAt(drunk, bedtime),
      sleepFriendlyAt: friendlyAt,
    );
  }

  /// Top of the y-axis: at least 100 mg, rounded up to the next 50.
  double get axisMax {
    final double biggest = points.fold(0.0, (m, p) => math.max(m, p.mg));
    return math.max(100, ((biggest * 1.15) / 50).ceil() * 50).toDouble();
  }

  /// One sentence for the user, e.g.
  /// "Drops below 50 mg at 9:40 PM, before your 11 PM bedtime."
  String summary(String Function(DateTime) formatTime) {
    final String guide = "${sleepFriendlyMg.round()} mg";

    if (nowMg < 1) return "No caffeine in your body right now.";

    if (nowMg < sleepFriendlyMg) {
      return "You're already under $guide, the sleep-friendly level.";
    }

    final DateTime? at = sleepFriendlyAt;
    if (at != null && !at.isAfter(bedtime)) {
      return "Drops below $guide at ${formatTime(at)}, before your "
          "${formatTime(bedtime)} bedtime.";
    }

    if (at != null) {
      return "Still above $guide at bedtime. It drops below $guide "
          "around ${formatTime(at)}.";
    }

    return "Still above $guide at bedtime.";
  }
}
