import 'dart:math' as math;

import '../models/coffee_log.dart';
import '../models/sleep_log.dart';
import 'caffeine/active_caffeine_calc.dart';

/// A stretch of sleep on the Today chart, in hours after midnight (0–24).
/// [planned] = tonight's bedtime from the Goals screen, not a logged sleep.
class SleepBand {
  final double startHour;
  final double endHour;
  final bool planned;

  const SleepBand({
    required this.startHour,
    required this.endHour,
    required this.planned,
  });
}

class StatisticsService {
  static List<CaffeineLog> filterLogs({
    required List<CaffeineLog> logs,
    required DateTime now,
    required String period,
  }) {
    if (period == "today") {
      return logs.where((log) {
        return log.consumedAt.year == now.year &&
            log.consumedAt.month == now.month &&
            log.consumedAt.day == now.day;
      }).toList();
    }

    if (period == "week") {
      final DateTime start = startOfWeek(now);

      // From Monday 12:00 AM (a drink at exactly midnight counts)
      return logs.where((log) => !log.consumedAt.isBefore(start)).toList();
    }

    if (period == "month") {
      return logs.where((log) {
        return log.consumedAt.year == now.year &&
            log.consumedAt.month == now.month;
      }).toList();
    }
    return logs;
  }

  /// Monday 12:00 AM of [now]'s week.
  static DateTime startOfWeek(DateTime now) =>
      DateTime(now.year, now.month, now.day - (now.weekday - 1));

  /// Average caffeine per day in [logs], counting only days with coffee.
  /// Today: today's total. Week/month: e.g. 180 mg + 220 mg -> 200 mg.
  static double averagePerDay(List<CaffeineLog> logs) {
    if (logs.isEmpty) return 0;
    final Map<DateTime, int> totals = {};
    for (final log in logs) {
      final DateTime day = _day(log.consumedAt);
      totals[day] = (totals[day] ?? 0) + log.caffeineMg;
    }
    return totals.values.reduce((a, b) => a + b) / totals.length;
  }

  // ---------- Caffeine vs Sleep chart ----------

  /// The days on the chart's x-axis.
  /// Today and Week: Monday to Sunday of this week.
  /// Month: the 1st to the last day of this month.
  static List<DateTime> chartDays({
    required DateTime now,
    required String period,
  }) {
    if (period == "month") {
      final int daysInMonth = DateTime(now.year, now.month + 1, 0).day;
      return [
        for (int d = 1; d <= daysInMonth; d++) DateTime(now.year, now.month, d),
      ];
    }
    final DateTime monday = startOfWeek(now);
    return [
      for (int i = 0; i < 7; i++)
        DateTime(monday.year, monday.month, monday.day + i),
    ];
  }

  /// Total caffeine (mg) for each day in [days]. Days after today are null
  /// (not happened yet), so the line stops at today.
  static List<double?> dailyCaffeine({
    required List<CaffeineLog> logs,
    required List<DateTime> days,
    required DateTime now,
  }) {
    final Map<DateTime, int> totals = {};
    for (final log in logs) {
      final DateTime day = _day(log.consumedAt);
      totals[day] = (totals[day] ?? 0) + log.caffeineMg;
    }
    return [
      for (final day in days)
        day.isAfter(_day(now)) ? null : (totals[day] ?? 0).toDouble(),
    ];
  }

  /// Hours slept for each day in [days] (by wake-up day). Null when no sleep
  /// was logged, so the chart shows a gap instead of a fake 0 h.
  static List<double?> dailySleepHours({
    required List<SleepLog> logs,
    required List<DateTime> days,
  }) {
    final Map<DateTime, SleepLog> byDay = {
      for (final log in logs) _day(log.wakeTime): log, // last log wins
    };
    return [
      for (final day in days)
        byDay[day] == null ? null : byDay[day]!.duration.inMinutes / 60,
    ];
  }

  // ---------- Today chart (by clock) ----------

  /// Caffeine still in the body every [stepMinutes] from 12:00 AM to the next
  /// 12:00 AM today (49 values for 30 min). Uses the 5-hour half-life, so
  /// coffee from yesterday evening still counts in the early morning.
  /// Times after [now] are a forecast that assumes no more coffee.
  static List<double> caffeineByClock({
    required List<CaffeineLog> logs,
    required DateTime now,
    int stepMinutes = 30,
  }) {
    final DateTime midnight = _day(now);
    final int steps = (24 * 60) ~/ stepMinutes;
    return [
      for (int i = 0; i <= steps; i++)
        ActiveCaffeineCalc.calculateTotalActivateCaffeine(
          logs: logs,
          now: DateTime(
            midnight.year,
            midnight.month,
            midnight.day,
            0,
            i * stepMinutes,
          ),
        ),
    ];
  }

  /// The sleep to shade on today's clock, in hours after midnight (0–24):
  /// last night's logged sleep (up to the wake-up) and tonight's planned
  /// bedtime (from the Goals screen) to midnight.
  static List<SleepBand> sleepBandsToday({
    required List<SleepLog> sleepLogs,
    required DateTime now,
    required int bedtimeMinutes,
  }) {
    final DateTime midnight = _day(now);
    double hoursAfterMidnight(DateTime t) =>
        t.difference(midnight).inMinutes / 60;

    final List<SleepBand> bands = [];

    final lastNight = sleepLogs
        .where((log) => _day(log.wakeTime) == midnight)
        .toList();
    if (lastNight.isNotEmpty) {
      final SleepLog log = lastNight.last;
      bands.add(
        SleepBand(
          startHour: math.max(0, hoursAfterMidnight(log.bedtime)),
          endHour: math.min(24, hoursAfterMidnight(log.wakeTime)),
          planned: false,
        ),
      );
    }

    // An evening bedtime (e.g. 11 PM) is tonight. An after-midnight one
    // (e.g. 1 AM) is tomorrow, outside today's clock.
    final double bedHour = (bedtimeMinutes % (24 * 60)) / 60;
    if (bedHour >= 12) {
      bands.add(SleepBand(startHour: bedHour, endHour: 24, planned: true));
    }

    return bands;
  }

  // ---------- Monthly chart (by month) ----------

  /// Average caffeine per day (days with coffee) for each month, Jan–Dec of
  /// [now]'s year. Null for months with no coffee logged or still to come.
  static List<double?> caffeineByMonth({
    required List<CaffeineLog> logs,
    required DateTime now,
  }) {
    return [
      for (int month = 1; month <= 12; month++)
        _monthAverage(
          logs
              .where(
                (l) =>
                    l.consumedAt.year == now.year &&
                    l.consumedAt.month == month,
              )
              .toList(),
          (List<CaffeineLog> monthLogs) => averagePerDay(monthLogs),
          isFuture: month > now.month,
        ),
    ];
  }

  /// Average hours slept per logged night for each month, Jan–Dec of [now]'s
  /// year (by wake-up day). Null when no sleep was logged that month.
  static List<double?> sleepByMonth({
    required List<SleepLog> logs,
    required DateTime now,
  }) {
    return [
      for (int month = 1; month <= 12; month++)
        _monthAverage(
          logs
              .where(
                (l) => l.wakeTime.year == now.year && l.wakeTime.month == month,
              )
              .toList(),
          (List<SleepLog> monthLogs) {
            // one night per wake-up day (the last log wins)
            final Map<DateTime, SleepLog> byDay = {
              for (final log in monthLogs) _day(log.wakeTime): log,
            };
            return byDay.values.fold<int>(
                  0,
                  (sum, log) => sum + log.duration.inMinutes,
                ) /
                byDay.length /
                60;
          },
          isFuture: month > now.month,
        ),
    ];
  }

  static double? _monthAverage<T>(
    List<T> monthLogs,
    double Function(List<T>) average, {
    required bool isFuture,
  }) {
    if (isFuture || monthLogs.isEmpty) return null;
    return average(monthLogs);
  }

  // ---------- Profile page stats ----------

  static DateTime _day(DateTime time) =>
      DateTime(time.year, time.month, time.day);

  /// Days in a row (up to today) with at least one coffee or sleep log.
  /// If nothing is logged yet today, the streak still counts up to yesterday,
  /// so it doesn't reset in the morning.
  static int logStreak({
    required List<CaffeineLog> coffeeLogs,
    required List<SleepLog> sleepLogs,
    required DateTime now,
  }) {
    final Set<DateTime> loggedDays = {
      for (final log in coffeeLogs) _day(log.consumedAt),
      for (final log in sleepLogs) _day(log.wakeTime),
    };

    DateTime day = _day(now);
    if (!loggedDays.contains(day)) {
      day = day.subtract(const Duration(days: 1));
    }

    int streak = 0;
    while (loggedDays.contains(day)) {
      streak++;
      day = day.subtract(const Duration(days: 1));
    }
    return streak;
  }

  /// Average caffeine per day over the last [days] days (including today),
  /// counting only the days the user drank coffee.
  static double averageDailyCaffeine({
    required List<CaffeineLog> logs,
    required DateTime now,
    int days = 7,
  }) {
    final DateTime start = _day(now).subtract(Duration(days: days - 1));

    final Map<DateTime, int> totals = {};
    for (final log in logs) {
      final DateTime day = _day(log.consumedAt);
      if (day.isBefore(start) || day.isAfter(_day(now))) continue;
      totals[day] = (totals[day] ?? 0) + log.caffeineMg;
    }

    if (totals.isEmpty) return 0;
    return totals.values.reduce((a, b) => a + b) / totals.length;
  }

  static double averageCaffeine(List<CaffeineLog> logs) {
    if (logs.isEmpty) return 0;
    final total = logs.fold<int>(0, (sum, log) => sum + log.caffeineMg);
    return total / logs.length;
  }

  static String topDrink(List<CaffeineLog> logs) {
    if (logs.isEmpty) return "No data";

    final Map<String, int> counts = {};

    for (final log in logs) {
      final String name = log.drinkName ?? log.brand ?? "Coffee";
      counts[name] = (counts[name] ?? 0) + 1;
    }

    String top = counts.keys.first;

    for (final entry in counts.entries) {
      if (entry.value > counts[top]!) {
        top = entry.key;
      }
    }

    return top;
  }

  static int topDrinkCaffeine(List<CaffeineLog> logs, String topDrink) {
    final matching = logs.where((log) {
      final name = log.drinkName ?? log.brand ?? "Coffee";

      return name == topDrink;
    }).toList();

    if (matching.isEmpty) return 0;

    return matching.first.caffeineMg;
  }

  //sleep log
  static List<SleepLog> filtersSleepLogs({
    required List<SleepLog> logs,
    required DateTime now,
    required String period,
  }) {
    if (period == "today") {
      return logs.where((log) {
        return log.wakeTime.year == now.year &&
            log.wakeTime.month == now.month &&
            log.wakeTime.day == now.day;
      }).toList();
    }

    if (period == "week") {
      final DateTime startOfWeek = DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(Duration(days: now.weekday - 1));

      return logs.where((log) {
        return !log.wakeTime.isBefore(startOfWeek);
      }).toList();
    }

    if (period == "month") {
      return logs.where((log) {
        return log.wakeTime.year == now.year && log.wakeTime.month == now.month;
      }).toList();
    }

    return logs;
  }
}
