// The daily "what time did you wake up?" check-in.
//
// Every morning the Home screen asks the user for last night's bedtime and
// wake-up time (unless it's already logged, or they skipped it today).
// The saved sleep log is later compared with the model's prediction
// (see sleep_comparison.dart).

import 'package:flutter/material.dart';

import '../../models/sleep_log.dart';
import '../../models/sleep_prediction_log.dart';

class SleepCheckIn {
  /// Don't ask before this hour (4 AM): someone still awake at 2 AM
  /// hasn't woken up yet.
  static const int askFromHour = 4;

  /// The night a sleep log belongs to = the day before the wake-up day.
  /// Woke up Wed 17 Dec at 7 AM -> night of Tue 16 Dec, which is the day the
  /// prediction was saved for (it uses that day's coffee).
  static String nightKeyFor(DateTime wakeTime) => SleepPredictionLog.dateKey(
    DateTime(wakeTime.year, wakeTime.month, wakeTime.day - 1),
  );

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// True if [logs] has a sleep log that ended (woke up) today.
  static bool loggedToday(List<SleepLog> logs, DateTime now) =>
      logs.any((log) => _sameDay(log.wakeTime, now));

  /// Should the Home screen ask for last night's sleep now?
  /// [skippedOn] = the date ("2026-12-16") the user last closed the
  /// check-in without saving, so it isn't asked again that day.
  static bool shouldAsk({
    required List<SleepLog> logs,
    required DateTime now,
    String? skippedOn,
  }) {
    if (now.hour < askFromHour) return false;
    if (skippedOn == SleepPredictionLog.dateKey(now)) return false;
    return !loggedToday(logs, now);
  }

  /// Wake-up time to suggest: now, rounded down to 5 minutes (7:43 -> 7:40).
  static TimeOfDay suggestedWakeUp(DateTime now) =>
      TimeOfDay(hour: now.hour, minute: now.minute - now.minute % 5);

  /// Predicted wake-up = bedtime + predicted sleep.
  /// Bedtime 11:00 PM (1380) + 7h 1m -> 6:01 AM.
  static TimeOfDay predictedWakeUp(int bedtimeMinutes, double predictedHours) {
    final int minutes =
        (bedtimeMinutes + (predictedHours * 60).round()) % (24 * 60);
    return TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
  }

  /// Turns the two times the user picked into a sleep log.
  /// The wake-up is today; if the bedtime is later on the clock than the
  /// wake-up (11 PM vs 7 AM), it was the evening before.
  static SleepLog buildLog({
    required TimeOfDay bedtime,
    required TimeOfDay wakeTime,
    required DateTime now,
  }) {
    final DateTime wake = DateTime(
      now.year,
      now.month,
      now.day,
      wakeTime.hour,
      wakeTime.minute,
    );

    DateTime bed = DateTime(
      now.year,
      now.month,
      now.day,
      bedtime.hour,
      bedtime.minute,
    );

    if (!bed.isBefore(wake)) {
      bed = DateTime(bed.year, bed.month, bed.day - 1, bed.hour, bed.minute);
    }

    return SleepLog(
      bedtime: bed,
      wakeTime: wake,
      duration: wake.difference(bed),
    );
  }
}
