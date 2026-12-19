import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:brewclock/services/sleep/sleep_check_in.dart';
import 'package:brewclock/widgets/statistics/sleep_score_card.dart';

void main() {
  group('Predicted wake-up', () {
    test('11:00 PM + 7h 1m = 6:01 AM', () {
      expect(
        SleepCheckIn.predictedWakeUp(23 * 60, 7 + 1 / 60),
        const TimeOfDay(hour: 6, minute: 1),
      );
    });

    test('after-midnight bedtime: 1:30 AM + 6h 30m = 8:00 AM', () {
      expect(
        SleepCheckIn.predictedWakeUp(90, 6.5),
        const TimeOfDay(hour: 8, minute: 0),
      );
    });
  });

  group('Quality Score card', () {
    Future<void> pump(WidgetTester tester, SleepScoreCard card) async {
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

    testWidgets('no sleep logged: shows predicted times, marked ~', (
      tester,
    ) async {
      await pump(
        tester,
        const SleepScoreCard(
          score: 78,
          quality: 'Restful',
          stars: 4,
          predictedSleep: '7h 1m',
          bedtime: '11:00 PM',
          wakeTime: '6:01 AM',
          duration: '7h 1m',
          detailsPredicted: true,
          detailsLabel: 'TONIGHT · PREDICTED',
          detailsHint: 'Log your sleep on Home to see real times.',
          isExpanded: true,
        ),
      );
      expect(find.text('TONIGHT · PREDICTED'), findsOneWidget);
      expect(find.text('~11:00 PM'), findsOneWidget);
      expect(find.text('~6:01 AM'), findsOneWidget);
      expect(find.text('~7h 1m'), findsOneWidget);
      expect(find.text('--'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('sleep logged: shows the real times', (tester) async {
      await pump(
        tester,
        const SleepScoreCard(
          score: 78,
          quality: 'Restful',
          stars: 4,
          bedtime: '11:20 PM',
          wakeTime: '6:00 AM',
          duration: '6h 40m',
          detailsLabel: 'LAST NIGHT · LOGGED',
          isExpanded: true,
        ),
      );
      expect(find.text('LAST NIGHT · LOGGED'), findsOneWidget);
      expect(find.text('6h 40m'), findsOneWidget);
      expect(find.textContaining('~'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
