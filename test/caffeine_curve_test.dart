import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:brewclock/models/coffee_log.dart';
import 'package:brewclock/services/caffeine/caffeine_curve.dart';
import 'package:brewclock/widgets/tracker/decay_curve_card.dart';

CaffeineLog _coffee(DateTime at, int mg) => CaffeineLog.cafe(
  drinkName: 'Americano',
  size: 'Regular',
  sizeOz: 12,
  shots: 2,
  caffeineMg: mg,
  consumedAt: at,
);

String _fmt(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '$h:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'AM' : 'PM'}';
}

final _now = DateTime(2026, 12, 17, 15); // 3 PM
final _bedtime = DateTime(2026, 12, 17, 23); // 11 PM

void main() {
  group('Caffeine curve', () {
    test('runs from 2 h before now to 1 h after bedtime', () {
      final curve = CaffeineCurve.build(
        logs: const [],
        now: _now,
        bedtime: _bedtime,
      );
      expect(curve.start, DateTime(2026, 12, 17, 13));
      expect(curve.end, DateTime(2026, 12, 18, 0));
      expect(curve.points.first.time, curve.start);
      expect(curve.points.last.time, curve.end);
      expect(curve.xOf(curve.now), 2);
      expect(curve.xOf(curve.bedtime), 10);
    });

    test('shows at least 6 hours even when bedtime is soon', () {
      final curve = CaffeineCurve.build(
        logs: const [],
        now: DateTime(2026, 12, 17, 22, 30),
        bedtime: _bedtime,
      );
      expect(curve.end, DateTime(2026, 12, 18, 4, 30));
    });

    test('now and bedtime amounts use the 5-hour half-life', () {
      final curve = CaffeineCurve.build(
        logs: [_coffee(DateTime(2026, 12, 17, 13), 126)],
        now: _now,
        bedtime: _bedtime,
      );
      expect(curve.nowMg, closeTo(126 * 0.7579, 0.1)); // 2 h later
      expect(curve.bedtimeMg, closeTo(31.5, 0.1)); // 10 h = 2 half-lives
      expect(curve.sleepFriendlyAtBedtime, isTrue);
      expect(curve.drinks, hasLength(1));
      expect(curve.drinks.single.mg, 126);
    });

    test('ignores coffee logged for later than now', () {
      final curve = CaffeineCurve.build(
        logs: [_coffee(DateTime(2026, 12, 17, 18), 200)],
        now: _now,
        bedtime: _bedtime,
      );
      expect(curve.bedtimeMg, 0);
    });

    test('finds when it drops below 50 mg', () {
      // 200 mg at 3 PM: under 50 mg after 2 half-lives = 1 AM
      final curve = CaffeineCurve.build(
        logs: [_coffee(_now, 200)],
        now: _now,
        bedtime: _bedtime,
      );
      final at = curve.sleepFriendlyAt!;
      expect(at.isAfter(DateTime(2026, 12, 18, 0, 55)), isTrue);
      expect(at.isBefore(DateTime(2026, 12, 18, 1, 10)), isTrue);
      expect(curve.sleepFriendlyAtBedtime, isFalse);
    });
  });

  group('Summary sentence', () {
    String summaryFor(List<CaffeineLog> logs) => CaffeineCurve.build(
      logs: logs,
      now: _now,
      bedtime: _bedtime,
    ).summary(_fmt);

    test('no caffeine', () {
      expect(summaryFor(const []), 'No caffeine in your body right now.');
    });

    test('already low', () {
      expect(
        summaryFor([_coffee(DateTime(2026, 12, 17, 8), 63)]),
        contains('already under 50 mg'),
      );
    });

    test('low enough before bedtime', () {
      expect(
        summaryFor([_coffee(DateTime(2026, 12, 17, 13), 126)]),
        allOf(contains('Drops below 50 mg at'), contains('before your 11:00 PM')),
      );
    });

    test('still high at bedtime', () {
      expect(
        summaryFor([_coffee(_now, 200)]),
        allOf(contains('Still above 50 mg at bedtime'), contains('around 1:')),
      );
    });

    test('axis grows with the peak', () {
      final curve = CaffeineCurve.build(
        logs: [_coffee(DateTime(2026, 12, 17, 14), 300)],
        now: _now,
        bedtime: _bedtime,
      );
      expect(curve.axisMax, 350); // 300 * 1.15 -> 345 -> 350
    });
  });

  testWidgets('card fits on a small phone and reads clearly', (tester) async {
    tester.view.physicalSize = const Size(960, 2700); // 320 px wide
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: DecayCurveCard(
              curve: CaffeineCurve.build(
                logs: [_coffee(DateTime(2026, 12, 17, 13), 126)],
                now: _now,
                bedtime: _bedtime,
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Caffeine in your body'), findsOneWidget);
    expect(find.text('NOW'), findsOneWidget);
    expect(find.text('95 mg'), findsOneWidget);
    expect(find.text('32 mg'), findsOneWidget); // 31.5 rounded
    expect(find.text('Sleep-friendly'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('short hour labels', () {
    expect(DecayCurveCard.shortHour(DateTime(2026, 1, 1, 0)), '12 AM');
    expect(DecayCurveCard.shortHour(DateTime(2026, 1, 1, 15)), '3 PM');
    expect(DecayCurveCard.shortHour(DateTime(2026, 1, 1, 12)), '12 PM');
  });
}
