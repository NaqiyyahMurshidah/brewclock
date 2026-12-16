import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:brewclock/models/coffee_log.dart';
import 'package:brewclock/models/sleep_log.dart';
import 'package:brewclock/services/statistics_service.dart';
import 'package:brewclock/widgets/statistics/caff_sleep_chart_card.dart';

CaffeineLog _coffee(DateTime at, int mg, [String drink = 'Latte']) =>
    CaffeineLog.cafe(
      drinkName: drink,
      size: 'Regular',
      sizeOz: 12,
      shots: 1,
      caffeineMg: mg,
      consumedAt: at,
    );

SleepLog _sleep(DateTime wake, double hours) {
  final duration = Duration(minutes: (hours * 60).round());
  return SleepLog(
    bedtime: wake.subtract(duration),
    wakeTime: wake,
    duration: duration,
  );
}

// Thursday 17 Dec 2026, 3 PM. This week = Mon 14 – Sun 20 Dec.
final _now = DateTime(2026, 12, 17, 15);

final _coffeeLogs = [
  _coffee(DateTime(2026, 12, 17, 9), 100), // today
  _coffee(DateTime(2026, 12, 17, 14), 60, 'Americano'), // today
  _coffee(DateTime(2026, 12, 14, 0, 0), 80), // Monday 12:00 AM exactly
  _coffee(DateTime(2026, 12, 13, 23, 59), 90), // last Sunday night
  _coffee(DateTime(2026, 12, 1, 10), 200), // earlier this month
  _coffee(DateTime(2026, 11, 30, 10), 300), // last month
  _coffee(DateTime(2025, 12, 17, 10), 400), // same day last year
];

final _sleepLogs = [
  _sleep(DateTime(2026, 12, 17, 7), 8), // woke today
  _sleep(DateTime(2026, 12, 14, 7), 6.5), // woke Monday
  _sleep(DateTime(2026, 12, 13, 8), 9), // woke last Sunday
  _sleep(DateTime(2026, 12, 2, 7), 7), // earlier this month
  _sleep(DateTime(2026, 11, 30, 7), 5), // last month
];

List<int> _mg(List<CaffeineLog> logs) => logs.map((l) => l.caffeineMg).toList();

void main() {
  group('Coffee per period', () {
    test('Today: only today\'s drinks', () {
      final logs = StatisticsService.filterLogs(
        logs: _coffeeLogs,
        now: _now,
        period: 'today',
      );
      expect(_mg(logs), [100, 60]);
    });

    test('Weekly: from Monday 12:00 AM, not last Sunday', () {
      final logs = StatisticsService.filterLogs(
        logs: _coffeeLogs,
        now: _now,
        period: 'week',
      );
      expect(_mg(logs), [100, 60, 80]);
    });

    test('Monthly: this month only, not last month or last year', () {
      final logs = StatisticsService.filterLogs(
        logs: _coffeeLogs,
        now: _now,
        period: 'month',
      );
      expect(_mg(logs), [100, 60, 80, 90, 200]);
    });

    test('Weekly on a Monday starts that same day', () {
      final logs = StatisticsService.filterLogs(
        logs: _coffeeLogs,
        now: DateTime(2026, 12, 14, 12),
        period: 'week',
      );
      expect(_mg(logs), contains(80));
      expect(_mg(logs), isNot(contains(90)));
    });

    test('Weekly works across a month change', () {
      // Wed 2 Dec 2026: week started Mon 30 Nov
      final logs = StatisticsService.filterLogs(
        logs: _coffeeLogs,
        now: DateTime(2026, 12, 2, 12),
        period: 'week',
      );
      expect(_mg(logs), containsAll([200, 300]));
    });
  });

  group('Sleep per period (by wake-up day)', () {
    List<double> hours(String period) => StatisticsService.filtersSleepLogs(
      logs: _sleepLogs,
      now: _now,
      period: period,
    ).map((l) => l.duration.inMinutes / 60).toList();

    test('Today = last night', () => expect(hours('today'), [8]));
    test('Weekly', () => expect(hours('week'), [8, 6.5]));
    test('Monthly', () => expect(hours('month'), [8, 6.5, 9, 7]));
  });

  group('Average caffeine per day', () {
    test('Today = today\'s total', () {
      final today = StatisticsService.filterLogs(
        logs: _coffeeLogs,
        now: _now,
        period: 'today',
      );
      expect(StatisticsService.averagePerDay(today), 160);
    });

    test('Weekly = average of days with coffee', () {
      final week = StatisticsService.filterLogs(
        logs: _coffeeLogs,
        now: _now,
        period: 'week',
      );
      expect(StatisticsService.averagePerDay(week), 120); // (160 + 80) / 2
    });

    test('no coffee = 0', () {
      expect(StatisticsService.averagePerDay(const []), 0);
    });
  });

  group('Chart days', () {
    test('Today and Weekly: Monday to Sunday of this week', () {
      for (final period in ['today', 'week']) {
        final days = StatisticsService.chartDays(now: _now, period: period);
        expect(days.first, DateTime(2026, 12, 14));
        expect(days.last, DateTime(2026, 12, 20));
        expect(days.map((d) => d.weekday), [1, 2, 3, 4, 5, 6, 7]);
      }
    });

    test('Monthly: every day of the month', () {
      final days = StatisticsService.chartDays(now: _now, period: 'month');
      expect(days, hasLength(31));
      expect(days.first, DateTime(2026, 12, 1));

      final feb = StatisticsService.chartDays(
        now: DateTime(2028, 2, 10),
        period: 'month',
      );
      expect(feb, hasLength(29)); // leap year
    });

    test('caffeine per day: 0 with no coffee, gap after today', () {
      final days = StatisticsService.chartDays(now: _now, period: 'week');
      expect(
        StatisticsService.dailyCaffeine(logs: _coffeeLogs, days: days, now: _now),
        [80, 0, 0, 160, null, null, null],
      );
    });

    test('sleep per day: gap when not logged', () {
      final days = StatisticsService.chartDays(now: _now, period: 'week');
      expect(
        StatisticsService.dailySleepHours(logs: _sleepLogs, days: days),
        [6.5, null, null, 8, null, null, null],
      );
    });

    test('caffeine axis grows with the data', () {
      expect(CaffSleepChartCard.caffeineAxisMax([0, null]), 200);
      expect(CaffSleepChartCard.caffeineAxisMax([160, 80]), 200);
      expect(CaffSleepChartCard.caffeineAxisMax([420]), 500);
    });
  });

  group('Today chart (by clock)', () {
    test('caffeine in body every 30 min, 12 AM to 12 AM', () {
      final values = StatisticsService.caffeineByClock(
        logs: [_coffee(DateTime(2026, 12, 17, 9), 100)],
        now: _now,
      );
      expect(values, hasLength(49));
      expect(values[0], 0); // 12 AM: nothing yet
      expect(values[18], closeTo(100, 0.01)); // 9 AM: just drunk
      expect(values[28], closeTo(50, 0.01)); // 2 PM: one half-life later
      expect(values[48], closeTo(100 * 0.125, 0.01)); // 12 AM: 15 h = 3 half-lives
    });

    test('yesterday evening\'s coffee still shows after midnight', () {
      final values = StatisticsService.caffeineByClock(
        logs: [_coffee(DateTime(2026, 12, 16, 19), 200)],
        now: _now,
      );
      expect(values[0], closeTo(200 * 0.5, 0.01)); // 5 h after 7 PM
    });

    test('shades last night\'s sleep and tonight\'s bedtime', () {
      final bands = StatisticsService.sleepBandsToday(
        sleepLogs: [_sleep(DateTime(2026, 12, 17, 7), 8)], // 11 PM - 7 AM
        now: _now,
        bedtimeMinutes: 23 * 60 + 30,
      );
      expect(bands, hasLength(2));
      expect(bands[0].startHour, 0); // started before midnight
      expect(bands[0].endHour, 7);
      expect(bands[0].planned, isFalse);
      expect(bands[1].startHour, 23.5);
      expect(bands[1].endHour, 24);
      expect(bands[1].planned, isTrue);
    });

    test('an after-midnight bedtime is not shaded tonight', () {
      final bands = StatisticsService.sleepBandsToday(
        sleepLogs: const [],
        now: _now,
        bedtimeMinutes: 60, // 1 AM
      );
      expect(bands, isEmpty);
    });
  });

  group('Monthly chart (by month)', () {
    test('average caffeine per day for each month of the year', () {
      final values = StatisticsService.caffeineByMonth(
        logs: _coffeeLogs,
        now: _now,
      );
      expect(values, hasLength(12));
      expect(values[10], 300); // Nov: one day, 300 mg
      // Dec: days 1 (200), 13 (90), 14 (80), 17 (160) -> 530 / 4
      expect(values[11], 132.5);
      expect(values[0], isNull); // Jan: nothing logged
    });

    test('average sleep per night for each month', () {
      final values = StatisticsService.sleepByMonth(
        logs: _sleepLogs,
        now: _now,
      );
      expect(values[10], 5); // Nov
      expect(values[11], (8 + 6.5 + 9 + 7) / 4); // Dec
      expect(values[5], isNull);
    });

    test('months still to come are empty', () {
      final values = StatisticsService.caffeineByMonth(
        logs: _coffeeLogs,
        now: DateTime(2026, 11, 30, 12),
      );
      expect(values[11], isNull); // December hasn't started
    });
  });

  group('Chart card on a small phone', () {
    Future<void> pump(WidgetTester tester, Widget card) async {
      tester.view.physicalSize = const Size(960, 2400); // 320 px wide
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: card,
            ),
          ),
        ),
      );
    }

    testWidgets('week view', (tester) async {
      await pump(
        tester,
        const CaffSleepChartCard(
          caffeineMg: [80, 0, 0, 420, null, null, null],
          sleepHours: [6.5, null, null, 8, null, null, null],
          xLabels: ['M', 'T', 'W', 'T', 'F', 'S', 'S'],
          subtitle: 'This week',
        ),
      );
      expect(find.text('This week'), findsOneWidget);
      expect(find.text('Sleep (hours)'), findsOneWidget);
      expect(find.text('500'), findsOneWidget); // axis grew for 420 mg
      expect(find.text('12h'), findsOneWidget); // sleep axis top
      expect(tester.takeException(), isNull);
    });

    testWidgets('today view by clock', (tester) async {
      final caffeine = StatisticsService.caffeineByClock(
        logs: _coffeeLogs,
        now: _now,
      );
      await pump(
        tester,
        CaffSleepChartCard(
          subtitle: 'Today',
          caffeineLabel: 'Caffeine in body (mg)',
          caffeineMg: caffeine,
          caffeineForecastFrom: 30,
          nowX: 30,
          bands: const [
            ChartBand(startX: 0, endX: 14),
            ChartBand(startX: 46, endX: 48, planned: true),
          ],
          gridEvery: 6,
          xLabels: [
            for (int i = 0; i <= 48; i++)
              const {0: '12AM', 12: '6AM', 24: '12PM', 36: '6PM', 48: '12AM'}[i] ??
                  '',
          ],
        ),
      );
      expect(find.text('6AM'), findsOneWidget);
      expect(find.text('Now'), findsNothing); // drawn on the canvas
      expect(find.text('Sleep'), findsOneWidget);
      expect(find.text('Planned bedtime'), findsOneWidget);
      expect(find.text('Sleep (hours)'), findsNothing); // no sleep axis
      expect(tester.takeException(), isNull);
    });

    testWidgets('month view by month', (tester) async {
      await pump(
        tester,
        CaffSleepChartCard(
          subtitle: '2026 · avg per day',
          caffeineMg: StatisticsService.caffeineByMonth(
            logs: _coffeeLogs,
            now: _now,
          ),
          sleepHours: StatisticsService.sleepByMonth(
            logs: _sleepLogs,
            now: _now,
          ),
          xLabels: const [
            'J', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O', 'N', 'D',
          ],
        ),
      );
      expect(find.text('D'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('day-of-month view with no data', (tester) async {
      final days = StatisticsService.chartDays(now: _now, period: 'month');
      await pump(
        tester,
        CaffSleepChartCard(
          caffeineMg: [for (final _ in days) 0],
          sleepHours: [for (final _ in days) null],
          xLabels: [
            for (final d in days) d.day == 1 || d.day % 5 == 0 ? '${d.day}' : '',
          ],
          subtitle: 'This month',
        ),
      );
      expect(find.text('30'), findsOneWidget);
      expect(find.textContaining('No coffee or sleep logged'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
