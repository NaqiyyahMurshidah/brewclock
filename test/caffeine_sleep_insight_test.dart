import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:brewclock/models/coffee_log.dart';
import 'package:brewclock/models/sleep_log.dart';
import 'package:brewclock/services/statistics_service.dart';
import 'package:brewclock/widgets/statistics/caffeine_sleep_bars_card.dart';
import 'package:brewclock/widgets/statistics/chart_summary.dart';

CaffeineLog _coffee(DateTime at, int mg) => CaffeineLog.cafe(
  drinkName: 'Latte',
  size: 'Regular',
  sizeOz: 12,
  shots: 1,
  caffeineMg: mg,
  consumedAt: at,
);

/// Sleep on the night of [night] (went to bed that evening).
SleepLog _night(DateTime night, double hours) {
  final bed = DateTime(night.year, night.month, night.day, 23);
  final duration = Duration(minutes: (hours * 60).round());
  return SleepLog(bedtime: bed, wakeTime: bed.add(duration), duration: duration);
}

// Mon 14 – Sun 20 Dec 2026
final _days = [for (int d = 14; d <= 20; d++) DateTime(2026, 12, d)];

void main() {
  group('Sleep the night after', () {
    test('Tuesday\'s bar is Tuesday night (woke Wednesday)', () {
      final sleep = StatisticsService.sleepByNight(
        logs: [_night(DateTime(2026, 12, 15), 6.5)],
        days: _days,
      );
      expect(sleep, [null, 6.5, null, null, null, null, null]);
    });

    test('averageOf skips nights not logged', () {
      expect(StatisticsService.averageOf([6, null, 8]), 7);
      expect(StatisticsService.averageOf([null, null]), isNull);
    });
  });

  group('Insight sentence', () {
    test('less sleep after higher-caffeine days', () {
      final insight = StatisticsService.caffeineSleepInsight(
        coffeeLogs: [
          _coffee(DateTime(2026, 12, 14, 9), 300),
          _coffee(DateTime(2026, 12, 15, 9), 250),
          _coffee(DateTime(2026, 12, 16, 9), 60),
          // 17 Dec: no coffee = 0 mg
        ],
        sleepLogs: [
          _night(DateTime(2026, 12, 14), 6),
          _night(DateTime(2026, 12, 15), 6.5),
          _night(DateTime(2026, 12, 16), 7.5),
          _night(DateTime(2026, 12, 17), 8),
        ],
        days: _days,
      )!;
      expect(insight.nights, 4);
      expect(insight.higherMg, 275); // (300 + 250) / 2
      expect(insight.lighterMg, 30); // (60 + 0) / 2
      expect(insight.differenceMinutes, -90); // 6h15m vs 7h45m
      expect(
        insight.sentence,
        'After higher-caffeine days (~275 mg) you slept 1h 30m less than '
        'after lighter days (~30 mg).',
      );
    });

    test('about the same when the gap is under 15 min', () {
      final insight = StatisticsService.caffeineSleepInsight(
        coffeeLogs: [
          _coffee(DateTime(2026, 12, 14, 9), 300),
          _coffee(DateTime(2026, 12, 15, 9), 250),
          _coffee(DateTime(2026, 12, 16, 9), 60),
          _coffee(DateTime(2026, 12, 17, 9), 50),
        ],
        sleepLogs: [
          for (int d = 14; d <= 17; d++) _night(DateTime(2026, 12, d), 7),
        ],
        days: _days,
      )!;
      expect(insight.sentence, startsWith('You slept about the same'));
    });

    test('needs at least 4 logged nights', () {
      final insight = StatisticsService.caffeineSleepInsight(
        coffeeLogs: [_coffee(DateTime(2026, 12, 14, 9), 300)],
        sleepLogs: [
          _night(DateTime(2026, 12, 14), 6),
          _night(DateTime(2026, 12, 15), 8),
          _night(DateTime(2026, 12, 16), 8),
        ],
        days: _days,
      );
      expect(insight, isNull);
    });

    test('nothing to compare when every day had the same caffeine', () {
      final insight = StatisticsService.caffeineSleepInsight(
        coffeeLogs: const [],
        sleepLogs: [
          for (int d = 14; d <= 17; d++) _night(DateTime(2026, 12, d), 7),
        ],
        days: _days,
      );
      expect(insight, isNull);
    });
  });

  testWidgets('bars card fits on a small phone', (tester) async {
    tester.view.physicalSize = const Size(960, 2700); // 320 px wide
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(24),
            child: CaffeineSleepBarsCard(
              subtitle: 'This week',
              caffeineMg: [300, 250, 60, 0, null, null, null],
              sleepHours: [6, 6.5, 7.5, null, null, null, null],
              xLabels: ['M', 'T', 'W', 'T', 'F', 'S', 'S'],
              tooltipLabels: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
              sleepGoalHours: 8,
              stats: [
                ChartStat('AVG CAFFEINE', '203 mg/day'),
                ChartStat('AVG SLEEP', '6h 40m', color: Colors.cyan),
              ],
              message: 'After higher-caffeine days you slept 1h 30m less.',
            ),
          ),
        ),
      ),
    );

    expect(find.text('Caffeine per day'), findsOneWidget);
    expect(find.text('Sleep the night after'), findsOneWidget);
    expect(find.text('203 mg/day'), findsOneWidget);
    expect(find.textContaining('1h 30m less'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('sleep scale fits long sleeps and the goal', () {
    expect(CaffeineSleepBarsCard.sleepAxisMax([6, 7], 8), 10);
    expect(CaffeineSleepBarsCard.sleepAxisMax([11.2], 8), 13);
  });
}
