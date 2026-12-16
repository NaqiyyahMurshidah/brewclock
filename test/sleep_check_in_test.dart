import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:brewclock/models/sleep_log.dart';
import 'package:brewclock/models/sleep_prediction_log.dart';
import 'package:brewclock/services/sleep/sleep_check_in.dart';
import 'package:brewclock/services/sleep/sleep_comparison.dart';
import 'package:brewclock/widgets/statistics/prediction_accuracy_card.dart';

SleepLog _night(DateTime bed, DateTime wake) =>
    SleepLog(bedtime: bed, wakeTime: wake, duration: wake.difference(bed));

SleepPredictionLog _prediction(String date, double hours) => SleepPredictionLog(
  date: date,
  predictedHours: hours,
  fromServer: true,
  inputs: const {},
);

void main() {
  group('Morning check-in', () {
    final morning = DateTime(2026, 12, 17, 7, 43); // Thu 7:43 AM

    test('asks when last night is not logged', () {
      expect(SleepCheckIn.shouldAsk(logs: const [], now: morning), isTrue);
    });

    test('does not ask once today\'s wake-up is logged', () {
      final logs = [
        _night(DateTime(2026, 12, 16, 23), DateTime(2026, 12, 17, 7)),
      ];
      expect(SleepCheckIn.shouldAsk(logs: logs, now: morning), isFalse);
    });

    test('an older log does not count as last night', () {
      final logs = [
        _night(DateTime(2026, 12, 15, 23), DateTime(2026, 12, 16, 7)),
      ];
      expect(SleepCheckIn.shouldAsk(logs: logs, now: morning), isTrue);
    });

    test('does not ask again on a day it was skipped', () {
      expect(
        SleepCheckIn.shouldAsk(
          logs: const [],
          now: morning,
          skippedOn: '2026-12-17',
        ),
        isFalse,
      );
      // ...but asks again the next day
      expect(
        SleepCheckIn.shouldAsk(
          logs: const [],
          now: DateTime(2026, 12, 18, 8),
          skippedOn: '2026-12-17',
        ),
        isTrue,
      );
    });

    test('does not ask in the middle of the night', () {
      expect(
        SleepCheckIn.shouldAsk(
          logs: const [],
          now: DateTime(2026, 12, 17, 2, 30),
        ),
        isFalse,
      );
    });

    test('suggests "now" rounded down to 5 minutes', () {
      expect(
        SleepCheckIn.suggestedWakeUp(morning),
        const TimeOfDay(hour: 7, minute: 40),
      );
    });
  });

  group('Building the sleep log', () {
    test('11 PM to 7 AM = previous evening to this morning, 8 h', () {
      final log = SleepCheckIn.buildLog(
        bedtime: const TimeOfDay(hour: 23, minute: 0),
        wakeTime: const TimeOfDay(hour: 7, minute: 0),
        now: DateTime(2026, 12, 17, 8),
      );
      expect(log.bedtime, DateTime(2026, 12, 16, 23));
      expect(log.wakeTime, DateTime(2026, 12, 17, 7));
      expect(log.duration, const Duration(hours: 8));
    });

    test('bedtime after midnight stays on the same day', () {
      final log = SleepCheckIn.buildLog(
        bedtime: const TimeOfDay(hour: 1, minute: 30),
        wakeTime: const TimeOfDay(hour: 8, minute: 0),
        now: DateTime(2026, 12, 17, 9),
      );
      expect(log.bedtime, DateTime(2026, 12, 17, 1, 30));
      expect(log.duration, const Duration(hours: 6, minutes: 30));
    });

    test('works across a new month and year', () {
      final log = SleepCheckIn.buildLog(
        bedtime: const TimeOfDay(hour: 22, minute: 30),
        wakeTime: const TimeOfDay(hour: 6, minute: 0),
        now: DateTime(2027, 1, 1, 7),
      );
      expect(log.bedtime, DateTime(2026, 12, 31, 22, 30));
      expect(SleepCheckIn.nightKeyFor(log.wakeTime), '2026-12-31');
    });
  });

  group('Prediction vs actual', () {
    test('matches a night with the prediction saved for that evening', () {
      final summary = SleepComparison.compare(
        sleepLogs: [
          // went to bed 16 Dec, woke 17 Dec: 6h 40m
          _night(DateTime(2026, 12, 16, 23, 20), DateTime(2026, 12, 17, 6)),
        ],
        predictions: [
          _prediction('2026-12-16', 7.0), // made from 16 Dec's coffee
          _prediction('2026-12-17', 9.0), // tonight's, not this night's
        ],
      );

      expect(summary.nights, hasLength(1));
      final night = summary.latest!;
      expect(night.nightKey, '2026-12-16');
      expect(night.predictedHours, 7.0);
      expect(night.differenceMinutes, -20); // slept 20 min less
    });

    test('averages the miss over several nights', () {
      final summary = SleepComparison.compare(
        sleepLogs: [
          _night(DateTime(2026, 12, 14, 23), DateTime(2026, 12, 15, 7)), // 8h
          _night(DateTime(2026, 12, 15, 23), DateTime(2026, 12, 16, 5)), // 6h
        ],
        predictions: [
          _prediction('2026-12-14', 7.5), // +30
          _prediction('2026-12-15', 7.0), // -60
        ],
      );

      expect(summary.nights.map((n) => n.nightKey), [
        '2026-12-15',
        '2026-12-14',
      ]); // newest first
      expect(summary.averageErrorMinutes, 45); // (30 + 60) / 2
      expect(summary.averageDifferenceMinutes, -15); // (30 - 60) / 2
    });

    test('a night logged twice counts once (the last one)', () {
      final summary = SleepComparison.compare(
        sleepLogs: [
          _night(DateTime(2026, 12, 16, 23), DateTime(2026, 12, 17, 6)),
          _night(DateTime(2026, 12, 16, 23), DateTime(2026, 12, 17, 7)),
        ],
        predictions: [_prediction('2026-12-16', 8.0)],
      );
      expect(summary.nights, hasLength(1));
      expect(summary.latest!.differenceMinutes, 0);
    });

    test('nights without a prediction are counted, not compared', () {
      final summary = SleepComparison.compare(
        sleepLogs: [
          _night(DateTime(2026, 12, 16, 23), DateTime(2026, 12, 17, 7)),
        ],
        predictions: const [],
      );
      expect(summary.isEmpty, isTrue);
      expect(summary.nightsWithoutPrediction, 1);
    });

    test('formats differences', () {
      expect(SleepComparison.formatDifference(15), '+15 min');
      expect(SleepComparison.formatDifference(-65), '−1h 5m');
      expect(SleepComparison.formatDifference(0), '0 min');
      expect(SleepComparison.formatHours(7.02), '7h 1m');
    });
  });

  group('Prediction vs Actual card', () {
    Future<void> pump(WidgetTester tester, SleepComparisonSummary s) async {
      tester.view.physicalSize = const Size(960, 2400); // 320 px wide
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: PredictionAccuracyCard(summary: s),
            ),
          ),
        ),
      );
    }

    testWidgets('shows how to start when nothing is logged', (tester) async {
      await pump(
        tester,
        const SleepComparisonSummary(nights: [], nightsWithoutPrediction: 0),
      );
      expect(find.textContaining('Log what time you went to bed'), findsOne);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows last night and recent nights on a small phone', (
      tester,
    ) async {
      final summary = SleepComparison.compare(
        sleepLogs: [
          _night(DateTime(2026, 12, 15, 23), DateTime(2026, 12, 16, 7)),
          _night(DateTime(2026, 12, 16, 23, 20), DateTime(2026, 12, 17, 6)),
        ],
        predictions: [
          _prediction('2026-12-15', 7.5),
          _prediction('2026-12-16', 7.0),
        ],
      );
      await pump(tester, summary);

      expect(find.text('Night of 16 Dec'), findsOneWidget);
      expect(find.text('7h 0m'), findsOneWidget); // predicted
      expect(find.text('6h 40m'), findsOneWidget); // actual
      expect(find.text('−20 min'), findsWidgets);
      expect(find.text('RECENT NIGHTS'), findsOneWidget);
      expect(find.textContaining('Average miss over 2 nights: ±25 min'), findsOne);
      expect(tester.takeException(), isNull); // no overflow at 320 px
    });
  });
}
