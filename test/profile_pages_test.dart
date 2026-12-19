import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:brewclock/models/coffee_log.dart';
import 'package:brewclock/models/sleep_log.dart';
import 'package:brewclock/screens/profile/help_about_screen.dart';
import 'package:brewclock/services/statistics_service.dart';
import 'package:brewclock/widgets/profile/account_details_form.dart';
import 'package:brewclock/widgets/profile/profile_stat_card.dart';

CaffeineLog _coffee(DateTime at, int mg) => CaffeineLog.home(
  brand: "Nescafé 3-in-1",
  preparation: "sachet",
  quantity: 1,
  caffeineMg: mg,
  consumedAt: at,
);

SleepLog _sleep(DateTime wake) => SleepLog(
  bedtime: wake.subtract(const Duration(hours: 7)),
  wakeTime: wake,
  duration: const Duration(hours: 7),
);

final _now = DateTime(2026, 12, 16, 20); // Wed 8 PM

void main() {
  group('Log streak', () {
    test('counts days in a row with a coffee or sleep log', () {
      final streak = StatisticsService.logStreak(
        coffeeLogs: [
          _coffee(DateTime(2026, 12, 16, 9), 65), // today
          _coffee(DateTime(2026, 12, 14, 9), 65), // 2 days ago
        ],
        sleepLogs: [_sleep(DateTime(2026, 12, 15, 7))], // yesterday
        now: _now,
      );
      expect(streak, 3);
    });

    test('nothing logged yet today keeps yesterday\'s streak', () {
      final streak = StatisticsService.logStreak(
        coffeeLogs: [
          _coffee(DateTime(2026, 12, 15, 9), 65),
          _coffee(DateTime(2026, 12, 14, 9), 65),
        ],
        sleepLogs: const [],
        now: _now,
      );
      expect(streak, 2);
    });

    test('a missed day breaks the streak', () {
      final streak = StatisticsService.logStreak(
        coffeeLogs: [
          _coffee(DateTime(2026, 12, 16, 9), 65),
          _coffee(DateTime(2026, 12, 14, 9), 65), // 15th missing
        ],
        sleepLogs: const [],
        now: _now,
      );
      expect(streak, 1);
    });

    test('no logs = 0', () {
      expect(
        StatisticsService.logStreak(
          coffeeLogs: const [],
          sleepLogs: const [],
          now: _now,
        ),
        0,
      );
    });
  });

  group('Average caffeine per day', () {
    test('averages daily totals over the last 7 days', () {
      final avg = StatisticsService.averageDailyCaffeine(
        logs: [
          _coffee(DateTime(2026, 12, 16, 9), 100), // today: 100 + 60
          _coffee(DateTime(2026, 12, 16, 14), 60),
          _coffee(DateTime(2026, 12, 12, 9), 200), // 4 days ago: 200
          _coffee(DateTime(2026, 12, 1, 9), 999), // older than 7 days: ignored
        ],
        now: _now,
      );
      expect(avg, 180); // (160 + 200) / 2 days
    });

    test('no coffee = 0', () {
      expect(
        StatisticsService.averageDailyCaffeine(logs: const [], now: _now),
        0,
      );
    });
  });

  testWidgets('stat cards fit on a small phone', (tester) async {
    tester.view.physicalSize = const Size(960, 2000); // 320 px wide
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: EdgeInsets.all(24),
            child: Row(
              children: [
                Expanded(
                  child: ProfileStatCard(title: 'LOG STREAK', value: '12 days'),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: ProfileStatCard(title: 'AVG PER DAY', value: '180 mg'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    // A layout overflow would fail the test with an exception
    expect(tester.takeException(), isNull);
    expect(find.text('12 days'), findsOneWidget);
  });

  group('Account form', () {
    Future<void> pump(
      WidgetTester tester, {
      required List<String> savedNames,
      required List<bool> resets,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: AccountDetailsForm(
                initialName: 'dd',
                email: 'dd@dd.com',
                onSaveName: (name) async => savedNames.add(name),
                onResetPassword: () async => resets.add(true),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('saves a new name', (tester) async {
      final names = <String>[];
      await pump(tester, savedNames: names, resets: []);

      expect(find.text('dd@dd.com'), findsOneWidget);
      await tester.enterText(find.widgetWithText(TextFormField, 'dd'), '  Naqi  ');
      await tester.tap(find.text('Save Name'));
      await tester.pumpAndSettle();

      expect(names, ['Naqi']); // spaces trimmed
      expect(find.text('Name updated'), findsOneWidget);
    });

    testWidgets('an empty name is not saved', (tester) async {
      final names = <String>[];
      await pump(tester, savedNames: names, resets: []);

      await tester.enterText(find.widgetWithText(TextFormField, 'dd'), '');
      await tester.tap(find.text('Save Name'));
      await tester.pump();

      expect(find.text('Please enter your name'), findsOneWidget);
      expect(names, isEmpty);
    });

    testWidgets('Change Password sends a reset email', (tester) async {
      final resets = <bool>[];
      await pump(tester, savedNames: [], resets: resets);

      await tester.tap(find.text('Change Password'));
      await tester.pumpAndSettle();

      expect(resets, hasLength(1));
      expect(find.text('Password reset email sent to dd@dd.com'), findsOneWidget);
    });
  });

  testWidgets('Help & About shows FAQs that open', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: HelpAboutScreen()));

    expect(find.text('What is active caffeine?'), findsOneWidget);
    await tester.tap(find.text('What is active caffeine?'));
    await tester.pumpAndSettle();
    expect(find.textContaining('half-life of 5 hours'), findsOneWidget);

    await tester.tap(find.text('How is my sleep predicted?'));
    await tester.pumpAndSettle();
    expect(find.textContaining('about 28 minutes off'), findsOneWidget);
  });
}
