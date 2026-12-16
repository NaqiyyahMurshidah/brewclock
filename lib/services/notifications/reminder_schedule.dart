import 'dart:math';

import 'package:timezone/timezone.dart' as tz;

/// Pure reminder logic (no plugins, no Firebase) so it can be unit tested.
///
/// Times are stored like `preferredBedtime`: minutes after midnight (0–1439).

const int minutesPerDay = 24 * 60;

/// Same half-life the rest of BrewClock uses (see active_caffeine_calc.dart).
const double caffeineHalfLifeHours = 5.0;

/// Wraps any minute count into 0–1439, e.g. -30 → 1410 (11:30 PM).
int wrapMinuteOfDay(int minutes) => minutes % minutesPerDay;

/// The time of day [leadMinutes] before [bedtimeMinutes], wrapping past
/// midnight (bedtime 00:15, 30 min before → 23:45).
int minutesBefore(int bedtimeMinutes, int leadMinutes) =>
    wrapMinuteOfDay(bedtimeMinutes - leadMinutes);

/// Share of a coffee's caffeine still active after [hours].
double caffeineRemainingFraction(
  double hours, {
  double halfLifeHours = caffeineHalfLifeHours,
}) => pow(0.5, hours / halfLifeHours).toDouble();

/// "11:30 PM" style label for a minute of the day.
String formatMinuteOfDay(int minuteOfDay) {
  final int minutes = wrapMinuteOfDay(minuteOfDay);
  final int hour24 = minutes ~/ 60;
  final int hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
  final String minute = (minutes % 60).toString().padLeft(2, '0');
  final String period = hour24 < 12 ? 'AM' : 'PM';
  return '$hour12:$minute $period';
}

/// The next time [minuteOfDay] happens in [now]'s time zone, strictly after
/// [now]. Built from calendar fields so a DST change keeps the wall-clock time.
tz.TZDateTime nextInstanceOf(int minuteOfDay, tz.TZDateTime now) {
  final int minutes = wrapMinuteOfDay(minuteOfDay);
  tz.TZDateTime scheduled = tz.TZDateTime(
    now.location,
    now.year,
    now.month,
    now.day,
    minutes ~/ 60,
    minutes % 60,
  );
  if (!scheduled.isAfter(now)) {
    scheduled = tz.TZDateTime(
      now.location,
      now.year,
      now.month,
      now.day + 1,
      minutes ~/ 60,
      minutes % 60,
    );
  }
  return scheduled;
}

/// When the morning check-in should first fire. If last night's sleep is
/// already logged today ([doneToday]), skip today's and start tomorrow.
tz.TZDateTime firstMorningCheckIn(
  int minuteOfDay,
  tz.TZDateTime now, {
  required bool doneToday,
}) {
  if (!doneToday) return nextInstanceOf(minuteOfDay, now);
  final endOfToday = tz.TZDateTime(
    now.location,
    now.year,
    now.month,
    now.day,
    23,
    59,
  );
  return nextInstanceOf(minuteOfDay, endOfToday);
}

/// The user's reminder choices, stored on `users/{uid}`.
class ReminderSettings {
  static const String bedtimeEnabledKey = 'bedtimeReminderEnabled';
  static const String bedtimeLeadKey = 'bedtimeReminderLeadMinutes';
  static const String caffeineCutoffEnabledKey =
      'caffeineCutoffReminderEnabled';
  static const String caffeineCutoffHoursKey = 'caffeineCutoffHours';
  static const String dailyLogEnabledKey = 'dailyLogReminderEnabled';
  static const String dailyLogTimeKey = 'dailyLogReminderTime';
  static const String morningCheckInEnabledKey =
      'morningCheckInReminderEnabled';
  static const String morningCheckInTimeKey = 'morningCheckInReminderTime';

  static const List<int> bedtimeLeadOptions = [15, 30, 60];
  static const List<int> caffeineCutoffOptions = [6, 8, 10];

  final bool bedtimeEnabled;
  final int bedtimeLeadMinutes;
  final bool caffeineCutoffEnabled;
  final int caffeineCutoffHours;
  final bool dailyLogEnabled;

  /// Minutes after midnight; default 8 PM.
  final int dailyLogMinute;

  /// "What time did you wake up?" in the morning.
  final bool morningCheckInEnabled;

  /// Minutes after midnight; default 9 AM.
  final int morningCheckInMinute;

  const ReminderSettings({
    this.bedtimeEnabled = false,
    this.bedtimeLeadMinutes = 30,
    this.caffeineCutoffEnabled = false,
    this.caffeineCutoffHours = 8,
    this.dailyLogEnabled = false,
    this.dailyLogMinute = 20 * 60,
    this.morningCheckInEnabled = false,
    this.morningCheckInMinute = 9 * 60,
  });

  static const ReminderSettings defaults = ReminderSettings();

  bool get anyEnabled =>
      bedtimeEnabled ||
      caffeineCutoffEnabled ||
      dailyLogEnabled ||
      morningCheckInEnabled;

  factory ReminderSettings.fromMap(Map<String, dynamic>? data) {
    if (data == null) return defaults;

    int pick(String key, List<int> allowed, int fallback) {
      final int? value = (data[key] as num?)?.toInt();
      return value != null && allowed.contains(value) ? value : fallback;
    }

    final int? logMinute = (data[dailyLogTimeKey] as num?)?.toInt();
    final int? morningMinute = (data[morningCheckInTimeKey] as num?)?.toInt();

    return ReminderSettings(
      bedtimeEnabled: data[bedtimeEnabledKey] as bool? ?? false,
      bedtimeLeadMinutes: pick(bedtimeLeadKey, bedtimeLeadOptions, 30),
      caffeineCutoffEnabled: data[caffeineCutoffEnabledKey] as bool? ?? false,
      caffeineCutoffHours: pick(
        caffeineCutoffHoursKey,
        caffeineCutoffOptions,
        8,
      ),
      dailyLogEnabled: data[dailyLogEnabledKey] as bool? ?? false,
      dailyLogMinute: logMinute == null ? 20 * 60 : wrapMinuteOfDay(logMinute),
      morningCheckInEnabled: data[morningCheckInEnabledKey] as bool? ?? false,
      morningCheckInMinute: morningMinute == null
          ? 9 * 60
          : wrapMinuteOfDay(morningMinute),
    );
  }

  Map<String, dynamic> toMap() => {
    bedtimeEnabledKey: bedtimeEnabled,
    bedtimeLeadKey: bedtimeLeadMinutes,
    caffeineCutoffEnabledKey: caffeineCutoffEnabled,
    caffeineCutoffHoursKey: caffeineCutoffHours,
    dailyLogEnabledKey: dailyLogEnabled,
    dailyLogTimeKey: dailyLogMinute,
    morningCheckInEnabledKey: morningCheckInEnabled,
    morningCheckInTimeKey: morningCheckInMinute,
  };

  ReminderSettings copyWith({
    bool? bedtimeEnabled,
    int? bedtimeLeadMinutes,
    bool? caffeineCutoffEnabled,
    int? caffeineCutoffHours,
    bool? dailyLogEnabled,
    int? dailyLogMinute,
    bool? morningCheckInEnabled,
    int? morningCheckInMinute,
  }) => ReminderSettings(
    bedtimeEnabled: bedtimeEnabled ?? this.bedtimeEnabled,
    bedtimeLeadMinutes: bedtimeLeadMinutes ?? this.bedtimeLeadMinutes,
    caffeineCutoffEnabled: caffeineCutoffEnabled ?? this.caffeineCutoffEnabled,
    caffeineCutoffHours: caffeineCutoffHours ?? this.caffeineCutoffHours,
    dailyLogEnabled: dailyLogEnabled ?? this.dailyLogEnabled,
    dailyLogMinute: dailyLogMinute ?? this.dailyLogMinute,
    morningCheckInEnabled: morningCheckInEnabled ?? this.morningCheckInEnabled,
    morningCheckInMinute: morningCheckInMinute ?? this.morningCheckInMinute,
  );

  @override
  bool operator ==(Object other) =>
      other is ReminderSettings &&
      other.bedtimeEnabled == bedtimeEnabled &&
      other.bedtimeLeadMinutes == bedtimeLeadMinutes &&
      other.caffeineCutoffEnabled == caffeineCutoffEnabled &&
      other.caffeineCutoffHours == caffeineCutoffHours &&
      other.dailyLogEnabled == dailyLogEnabled &&
      other.dailyLogMinute == dailyLogMinute &&
      other.morningCheckInEnabled == morningCheckInEnabled &&
      other.morningCheckInMinute == morningCheckInMinute;

  @override
  int get hashCode => Object.hash(
    bedtimeEnabled,
    bedtimeLeadMinutes,
    caffeineCutoffEnabled,
    caffeineCutoffHours,
    dailyLogEnabled,
    dailyLogMinute,
    morningCheckInEnabled,
    morningCheckInMinute,
  );
}

enum ReminderKind {
  bedtime(1001),
  caffeineCutoff(1002),
  dailyLog(1003),
  morningCheckIn(1004);

  /// Fixed notification id, so rescheduling replaces the old one.
  final int notificationId;

  const ReminderKind(this.notificationId);
}

/// One daily notification to schedule.
class DailyReminder {
  final ReminderKind kind;
  final int minuteOfDay;
  final String title;
  final String body;

  const DailyReminder({
    required this.kind,
    required this.minuteOfDay,
    required this.title,
    required this.body,
  });
}

/// The daily reminders to schedule for [settings] and a bedtime given in
/// minutes after midnight. Turned-off reminders are left out.
List<DailyReminder> buildDailyReminders(
  ReminderSettings settings,
  int bedtimeMinutes,
) {
  final int bedtime = wrapMinuteOfDay(bedtimeMinutes);
  final String bedtimeLabel = formatMinuteOfDay(bedtime);
  final List<DailyReminder> reminders = [];

  if (settings.bedtimeEnabled) {
    reminders.add(
      DailyReminder(
        kind: ReminderKind.bedtime,
        minuteOfDay: minutesBefore(bedtime, settings.bedtimeLeadMinutes),
        title: 'Time to wind down 🌙',
        body:
            'Bedtime is at $bedtimeLabel. Start getting ready to hit your '
            'sleep goal.',
      ),
    );
  }

  if (settings.caffeineCutoffEnabled) {
    final int percentLeft =
        (caffeineRemainingFraction(settings.caffeineCutoffHours.toDouble()) *
                100)
            .round();
    reminders.add(
      DailyReminder(
        kind: ReminderKind.caffeineCutoff,
        minuteOfDay: minutesBefore(bedtime, settings.caffeineCutoffHours * 60),
        title: 'Last call for coffee ☕',
        body:
            'About $percentLeft% of a coffee had now will still be active at '
            '$bedtimeLabel. Switch to decaf for the rest of the day.',
      ),
    );
  }

  if (settings.dailyLogEnabled) {
    reminders.add(
      DailyReminder(
        kind: ReminderKind.dailyLog,
        minuteOfDay: settings.dailyLogMinute,
        title: 'Keep your streak going 🔥',
        body: "Log today's coffee in BrewClock before the day ends.",
      ),
    );
  }

  if (settings.morningCheckInEnabled) {
    reminders.add(
      DailyReminder(
        kind: ReminderKind.morningCheckIn,
        minuteOfDay: settings.morningCheckInMinute,
        title: 'Good morning! ☀️',
        body:
            'What time did you wake up? Log last night\'s sleep to see how '
            'close your sleep prediction was.',
      ),
    );
  }

  return reminders;
}
