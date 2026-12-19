import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:brewclock/models/coffee_log.dart';
import 'package:brewclock/services/caffeine/caffeine_calculator.dart';
import 'package:brewclock/services/statistics_service.dart';
import 'package:brewclock/widgets/common/choice_tiles.dart';
import 'package:brewclock/widgets/log_coffee/drink_picker.dart';

CaffeineLog _cafe(String name, int day) => CaffeineLog.cafe(
  drinkName: name,
  size: 'Medium',
  sizeOz: 8,
  shots: 1,
  caffeineMg: 63,
  consumedAt: DateTime(2026, 12, day, 9),
);

Future<void> _pump(
  WidgetTester tester, {
  String? selected,
  List<String> usual = const [],
  ValueChanged<String>? onTap,
  double textScale = 1,
}) async {
  tester.view.physicalSize = const Size(960, 6000); // 320 px wide
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: DrinkPicker(
              selected: selected,
              usual: usual,
              onTap: onTap ?? (_) {},
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  test('every drink is in exactly one group', () {
    final grouped = CaffeineCalculator.cafeDrinkGroups.values
        .expand((g) => g)
        .toList();
    expect(grouped.toSet().length, grouped.length, reason: 'no duplicates');
    expect(grouped.toSet(), CaffeineCalculator.cafeDrinkNames.toSet());
  });

  group('Your usual', () {
    final known = CaffeineCalculator.cafeDrinkNames;

    test('most-logged drinks first, at least twice each', () {
      final logs = [
        _cafe('Latte', 1),
        _cafe('Latte', 2),
        _cafe('Latte', 3),
        _cafe('Kopi Peng', 2),
        _cafe('Kopi Peng', 3),
        _cafe('Mocha', 3), // only once: not "usual"
      ];
      expect(StatisticsService.usualDrinks(logs, known: known), [
        'Latte',
        'Kopi Peng',
      ]);
    });

    test('ignores custom drinks and keeps at most 4', () {
      final logs = [
        for (final name in [
          'Latte',
          'Mocha',
          'Cham',
          'Espresso',
          'Cold Brew',
          'My homemade brew',
        ]) ...[_cafe(name, 1), _cafe(name, 2)],
      ];
      final usual = StatisticsService.usualDrinks(logs, known: known);
      expect(usual.length, 4);
      expect(usual, isNot(contains('My homemade brew')));
    });
  });

  testWidgets('shows groups, usual row and the Other button', (tester) async {
    String? tapped;
    await _pump(tester, usual: ['Latte'], onTap: (n) => tapped = n);

    expect(find.text('YOUR USUAL'), findsOneWidget);
    for (final group in CaffeineCalculator.cafeDrinkGroups.keys) {
      expect(find.text(group.toUpperCase()), findsOneWidget);
    }
    expect(find.text('Latte'), findsNWidgets(2)); // usual + Milk coffee
    expect(find.text('Another drink'), findsOneWidget);
    expect(find.text('Other'), findsNothing);

    await tester.tap(find.text('Another drink'));
    expect(tapped, CaffeineCalculator.customDrink);
    expect(tester.takeException(), isNull);
  });

  testWidgets('no usual row for a new user', (tester) async {
    await _pump(tester);
    expect(find.text('YOUR USUAL'), findsNothing);
  });

  testWidgets('tiles in a row match, and stay compact', (tester) async {
    await _pump(tester, selected: 'Caramel Macchiato');
    final tiles = find.byType(ChoiceTile);
    // Espresso | Double Espresso are one row
    expect(
      tester.getSize(tiles.at(0)).height,
      tester.getSize(tiles.at(1)).height,
    );
    // the mg line sits right under the name (no big gap)
    final nameBottom = tester.getBottomLeft(find.text('Espresso')).dy;
    final mgTop = tester
        .getTopLeft(
          find.descendant(of: tiles.at(0), matching: find.text('63 mg')),
        )
        .dy;
    expect(mgTop - nameBottom, lessThanOrEqualTo(4));
    expect(tester.takeException(), isNull);
  });

  testWidgets('fits with large text', (tester) async {
    await _pump(tester, selected: 'Latte', textScale: 1.5);
    expect(tester.takeException(), isNull);
  });
}
