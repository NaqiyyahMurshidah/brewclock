import 'package:flutter_test/flutter_test.dart';

import 'package:brewclock/models/coffee_log.dart';
import 'package:brewclock/services/caffeine/active_caffeine_calc.dart';

void main() {
  test('bedtime later today stays today', () {
    final now = DateTime(2026, 12, 15, 14, 0); // 2:00 PM
    expect(
      ActiveCaffeineCalc.nextBedtime(now: now, bedtimeMinutes: 1380),
      DateTime(2026, 12, 15, 23, 0),
    );
  });

  test('bedtime already passed moves to tomorrow', () {
    final now = DateTime(2026, 12, 15, 23, 30); // 11:30 PM
    expect(
      ActiveCaffeineCalc.nextBedtime(now: now, bedtimeMinutes: 1380),
      DateTime(2026, 12, 16, 23, 0),
    );
  });

  test('caffeine at bedtime halves every 5 hours', () {
    final coffee = CaffeineLog.cafe(
      drinkName: "Americano",
      size: "M",
      sizeOz: 12,
      shots: 2,
      caffeineMg: 126,
      consumedAt: DateTime(2026, 12, 15, 13, 0), // 1:00 PM
    );
    // 1 PM -> 11 PM = 10 hours = 2 half-lives -> 126 / 4 = 31.5 mg
    expect(
      ActiveCaffeineCalc.calculateTotalActivateCaffeine(
        logs: [coffee],
        now: DateTime(2026, 12, 15, 23, 0),
      ),
      closeTo(31.5, 1e-9),
    );
  });
}
