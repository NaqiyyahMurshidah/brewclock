import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'package:brewclock/services/notifications/reminder_schedule.dart';

void main() {
  setUpAll(tz_data.initializeTimeZones);

  group('minutesBefore', () {
    test('subtracts the lead time from bedtime', () {
      expect(minutesBefore(23 * 60, 30), 22 * 60 + 30); // 11 PM → 10:30 PM
    });

    test('wraps back past midnight', () {
      expect(minutesBefore(15, 30), 23 * 60 + 45); // 12:15 AM → 11:45 PM
      expect(minutesBefore(0, 60), 23 * 60); // midnight → 11 PM
    });

    test('caffeine cut-off 8 hours before an after-midnight bedtime', () {
      expect(minutesBefore(60, 8 * 60), 17 * 60); // 1 AM → 5 PM
    });

    test('wrapMinuteOfDay keeps values in 0–1439', () {
      expect(wrapMinuteOfDay(1440), 0);
      expect(wrapMinuteOfDay(-1), 1439);
      expect(wrapMinuteOfDay(2 * 1440 + 5), 5);
    });
  });

  group('formatMinuteOfDay', () {
    test('formats as 12-hour time', () {
      expect(formatMinuteOfDay(0), '12:00 AM');
      expect(formatMinuteOfDay(12 * 60), '12:00 PM');
      expect(formatMinuteOfDay(22 * 60 + 5), '10:05 PM');
      expect(formatMinuteOfDay(9 * 60 + 30), '9:30 AM');
    });
  });

  group('caffeineRemainingFraction', () {
    test('halves every 5 hours', () {
      expect(caffeineRemainingFraction(0), 1.0);
      expect(caffeineRemainingFraction(5), closeTo(0.5, 1e-9));
      expect(caffeineRemainingFraction(10), closeTo(0.25, 1e-9));
      expect(caffeineRemainingFraction(8), closeTo(0.33, 0.01));
    });
  });

  group('nextInstanceOf', () {
    final utc = tz.UTC;

    test('later today when the time has not passed yet', () {
      final now = tz.TZDateTime(utc, 2026, 12, 16, 20, 0);
      expect(
        nextInstanceOf(22 * 60 + 30, now),
        tz.TZDateTime(utc, 2026, 12, 16, 22, 30),
      );
    });

    test('tomorrow when the time has passed or is right now', () {
      final now = tz.TZDateTime(utc, 2026, 12, 16, 22, 30);
      expect(
        nextInstanceOf(22 * 60 + 30, now),
        tz.TZDateTime(utc, 2026, 12, 17, 22, 30),
      );
    });

    test('rolls over month and year ends', () {
      final now = tz.TZDateTime(utc, 2026, 12, 31, 23, 0);
      expect(nextInstanceOf(7 * 60, now), tz.TZDateTime(utc, 2027, 1, 1, 7, 0));
    });

    test('keeps wall-clock time across a DST change', () {
      final london = tz.getLocation('Europe/London');
      // Clocks go forward on Sun 29 March 2026 at 1 AM.
      final now = tz.TZDateTime(london, 2026, 3, 28, 23, 0);
      final next = nextInstanceOf(22 * 60, now);
      expect(next.day, 29);
      expect(next.hour, 22);
      expect(next.minute, 0);
    });
  });

  group('ReminderSettings', () {
    test('defaults to everything off when the document has no fields', () {
      final settings = ReminderSettings.fromMap({'preferredBedtime': 1380});
      expect(settings, ReminderSettings.defaults);
      expect(settings.anyEnabled, isFalse);
      expect(ReminderSettings.fromMap(null), ReminderSettings.defaults);
    });

    test('round-trips through the Firestore map', () {
      const settings = ReminderSettings(
        bedtimeEnabled: true,
        bedtimeLeadMinutes: 60,
        caffeineCutoffEnabled: true,
        caffeineCutoffHours: 6,
        dailyLogEnabled: true,
        dailyLogMinute: 21 * 60 + 15,
      );
      expect(ReminderSettings.fromMap(settings.toMap()), settings);
    });

    test('falls back on unknown option values', () {
      final settings = ReminderSettings.fromMap({
        ReminderSettings.bedtimeLeadKey: 7,
        ReminderSettings.caffeineCutoffHoursKey: 99,
        ReminderSettings.dailyLogTimeKey: 1440 + 60,
      });
      expect(settings.bedtimeLeadMinutes, 30);
      expect(settings.caffeineCutoffHours, 8);
      expect(settings.dailyLogMinute, 60);
    });
  });

  group('buildDailyReminders', () {
    test('nothing scheduled when all reminders are off', () {
      expect(buildDailyReminders(ReminderSettings.defaults, 1380), isEmpty);
    });

    test('times follow the bedtime', () {
      const settings = ReminderSettings(
        bedtimeEnabled: true,
        bedtimeLeadMinutes: 30,
        caffeineCutoffEnabled: true,
        caffeineCutoffHours: 8,
        dailyLogEnabled: true,
        dailyLogMinute: 20 * 60,
      );

      final reminders = {
        for (final r in buildDailyReminders(settings, 23 * 60))
          r.kind: r.minuteOfDay,
      };

      expect(reminders, {
        ReminderKind.bedtime: 22 * 60 + 30,
        ReminderKind.caffeineCutoff: 15 * 60,
        ReminderKind.dailyLog: 20 * 60,
      });
    });

    test('only enabled reminders, with an after-midnight bedtime', () {
      const settings = ReminderSettings(
        bedtimeEnabled: true,
        bedtimeLeadMinutes: 60,
      );

      final reminders = buildDailyReminders(settings, 30); // 12:30 AM
      expect(reminders, hasLength(1));
      expect(reminders.single.kind, ReminderKind.bedtime);
      expect(reminders.single.minuteOfDay, 23 * 60 + 30);
      expect(reminders.single.body, contains('12:30 AM'));
    });

    test('caffeine message uses the 5-hour half-life', () {
      const settings = ReminderSettings(caffeineCutoffEnabled: true);
      final reminder = buildDailyReminders(settings, 1380).single;
      expect(reminder.body, contains('33%'));
    });

    test('notification ids are fixed and distinct', () {
      final ids = ReminderKind.values.map((k) => k.notificationId).toSet();
      expect(ids, hasLength(ReminderKind.values.length));
    });
  });

  group('Morning check-in reminder', () {
    final utc = tz.UTC;

    test('off by default, 9 AM, and saved to Firestore', () {
      expect(ReminderSettings.defaults.morningCheckInEnabled, isFalse);
      expect(ReminderSettings.defaults.morningCheckInMinute, 9 * 60);

      const settings = ReminderSettings(
        morningCheckInEnabled: true,
        morningCheckInMinute: 7 * 60 + 30,
      );
      expect(ReminderSettings.fromMap(settings.toMap()), settings);
      expect(settings.anyEnabled, isTrue);
    });

    test('scheduled at its own time, with a wake-up message', () {
      const settings = ReminderSettings(
        morningCheckInEnabled: true,
        morningCheckInMinute: 8 * 60,
      );
      final reminder = buildDailyReminders(settings, 1380).single;
      expect(reminder.kind, ReminderKind.morningCheckIn);
      expect(reminder.minuteOfDay, 8 * 60);
      expect(reminder.body, contains('What time did you wake up?'));
    });

    test('fires today when sleep is not logged yet', () {
      final now = tz.TZDateTime(utc, 2026, 12, 17, 6, 30);
      expect(
        firstMorningCheckIn(9 * 60, now, doneToday: false),
        tz.TZDateTime(utc, 2026, 12, 17, 9, 0),
      );
    });

    test('skips today once sleep is logged, starts tomorrow', () {
      final now = tz.TZDateTime(utc, 2026, 12, 17, 6, 30);
      expect(
        firstMorningCheckIn(9 * 60, now, doneToday: true),
        tz.TZDateTime(utc, 2026, 12, 18, 9, 0),
      );
    });

    test('skipping on 31 Dec starts on 1 Jan', () {
      final now = tz.TZDateTime(utc, 2026, 12, 31, 7, 0);
      expect(
        firstMorningCheckIn(9 * 60, now, doneToday: true),
        tz.TZDateTime(utc, 2027, 1, 1, 9, 0),
      );
    });
  });
}
