import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:brewclock/screens/log_coffee/home_log_screen.dart';
import 'package:brewclock/services/caffeine/caffeine_calculator.dart';
import 'package:brewclock/widgets/common/choice_tiles.dart';

void main() {
  test('brand labels show caffeine per unit the user picks', () {
    // instant: 70 mg per 2 g, 1 teaspoon = 2 g
    expect(
      CaffeineCalculator.homeMgPerUnit(HomePrep.instant, 'Nescafé Classic'),
      70,
    );
    // ground: 10 mg per g, 1 tablespoon = 5 g
    expect(CaffeineCalculator.homeMgPerUnit(HomePrep.ground, 'Illy'), 50);
    expect(
      CaffeineCalculator.homeMgPerUnit(HomePrep.sachet, 'Nescafé 3-in-1'),
      65,
    );
  });

  testWidgets('home screen uses the same tiles and Other button as cafe', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(960, 5400); // 320 px wide
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: HomeLogCoffee()));

    // Preparation tiles
    expect(find.byType(ChoiceTile), findsNWidgets(5));
    expect(find.text('by teaspoon'), findsOneWidget);
    expect(find.text('Another brand'), findsNothing); // until a prep is picked

    await tester.tap(find.text('Instant Coffee'));
    await tester.pump();

    // Brand tiles with caffeine, then the full-width Other button
    expect(find.text('Nescafé Classic'), findsOneWidget);
    expect(find.text('70 mg per teaspoon'), findsNWidgets(3));
    expect(find.text('Other'), findsNothing);
    expect(find.byType(OtherChoiceButton), findsOneWidget);

    await tester.tap(find.text('Another brand'));
    await tester.pump();
    expect(find.text('Brand name (optional)'), findsOneWidget);
    expect(find.text('Caffeine per teaspoon (mg)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
