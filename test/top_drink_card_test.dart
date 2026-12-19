import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:brewclock/models/coffee_log.dart';
import 'package:brewclock/services/statistics_service.dart';
import 'package:brewclock/widgets/statistics/top_drink_card.dart';

CaffeineLog _cafe(String name, int mg, DateTime at) => CaffeineLog.cafe(
  drinkName: name,
  size: 'Regular',
  sizeOz: 12,
  shots: 1,
  caffeineMg: mg,
  consumedAt: at,
);

CaffeineLog _home(String brand, int mg, DateTime at) => CaffeineLog.home(
  brand: brand,
  preparation: 'sachet',
  quantity: 1,
  caffeineMg: mg,
  consumedAt: at,
);

final _logs = [
  _cafe('Latte', 63, DateTime(2026, 12, 15, 9)),
  _cafe('Latte', 126, DateTime(2026, 12, 16, 9)),
  _cafe('Latte', 63, DateTime(2026, 12, 17, 9)),
  _home('Nescafé 3-in-1', 65, DateTime(2026, 12, 16, 15)),
  _cafe('Americano', 126, DateTime(2026, 12, 17, 13)),
];

Future<void> _pump(WidgetTester tester, TopDrinkCard card) async {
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

void main() {
  group('Drink ranking', () {
    test('most-drunk first, with average mg', () {
      final drinks = StatisticsService.drinkBreakdown(_logs);
      expect(drinks.map((d) => d.name), [
        'Latte',
        'Americano', // ties at 1: more mg first
        'Nescafé 3-in-1',
      ]);
      expect(drinks.first.count, 3);
      expect(drinks.first.averageMg, 84); // (63 + 126 + 63) / 3
      expect(drinks.first.fromCafe, isTrue);
      expect(drinks.last.fromCafe, isFalse);
    });

    test('no logs = no drinks', () {
      expect(StatisticsService.drinkBreakdown(const []), isEmpty);
    });
  });

  testWidgets('shows totals and top drinks', (tester) async {
    await _pump(tester, TopDrinkCard(logs: _logs, periodLabel: 'This week'));

    expect(find.text('Your coffee'), findsOneWidget);
    expect(find.text('This week'), findsOneWidget);
    expect(find.text('148 mg'), findsOneWidget); // 443 mg over 3 days
    expect(find.text('5'), findsOneWidget); // drinks
    expect(find.text('89 mg'), findsOneWidget); // per drink
    expect(find.text('Latte'), findsOneWidget);
    expect(find.text('60%'), findsOneWidget); // 3 of 5 drinks
    expect(find.text('3× · ~84 mg each'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('lists 3 drinks and counts the rest', (tester) async {
    await _pump(
      tester,
      TopDrinkCard(
        logs: [
          ..._logs,
          _cafe('Mocha', 95, DateTime(2026, 12, 17, 16)),
        ],
        periodLabel: 'This week',
      ),
    );
    expect(find.text('+ 1 more drink'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('friendly message when nothing is logged', (tester) async {
    await _pump(
      tester,
      const TopDrinkCard(logs: [], periodLabel: 'Today', isToday: true),
    );
    expect(find.text('No coffee logged today yet'), findsOneWidget);
    expect(find.text('No data'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
