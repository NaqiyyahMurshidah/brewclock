import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:brewclock/models/coffee_log.dart';
import 'package:brewclock/services/caffeine/caffeine_curve.dart';
import 'package:brewclock/widgets/log_coffee/log_confirmation.dart';

final _now = DateTime(2026, 12, 19, 13);

CaffeineCurve _curve(int mg) => CaffeineCurve.build(
  logs: [
    CaffeineLog.cafe(
      drinkName: 'Latte',
      size: 'Medium',
      sizeOz: 8,
      shots: 2,
      caffeineMg: mg,
      consumedAt: _now,
    ),
  ],
  now: _now,
  bedtime: DateTime(2026, 12, 19, 23),
);

Future<void> _pump(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(960, 1700); // 320 x 567
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the drink, today and bedtime', (tester) async {
    var done = false;
    await _pump(
      tester,
      LogConfirmation(
        drinkName: 'Latte',
        caffeineMg: 126,
        consumedAt: _now,
        todayMg: 189,
        limitMg: 400,
        curve: _curve(126),
        onDone: () => done = true,
      ),
    );

    expect(find.text('Coffee logged!'), findsOneWidget);
    expect(find.textContaining('Latte · '), findsOneWidget);
    expect(find.text('+126 mg'), findsOneWidget);
    expect(find.text('211 mg left under your daily limit'), findsOneWidget);
    expect(find.textContaining('AT BEDTIME'), findsOneWidget);
    // 126 mg at 1 PM -> 31.5 mg at 11 PM (two half-lives)
    expect(find.textContaining('~32 mg still active'), findsOneWidget);

    await tester.tap(find.text('Done'));
    expect(done, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('says when the day is over the limit', (tester) async {
    await _pump(
      tester,
      LogConfirmation(
        drinkName: 'Cold Brew',
        caffeineMg: 150,
        todayMg: 450,
        limitMg: 400,
        onDone: () {},
      ),
    );
    expect(find.text('50 mg over your daily limit'), findsOneWidget);
    expect(find.textContaining('AT BEDTIME'), findsNothing); // still loading
    expect(tester.takeException(), isNull);
  });
}
