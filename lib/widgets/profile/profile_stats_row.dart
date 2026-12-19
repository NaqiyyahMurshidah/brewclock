import 'package:flutter/material.dart';

import '../../models/coffee_log.dart';
import '../../models/sleep_log.dart';
import '../../services/firestore/coffee_firestore_service.dart';
import '../../services/firestore/sleep_firestore_service.dart';
import '../../services/statistics_service.dart';
import 'profile_stat_card.dart';

/// LOG STREAK and AVG CAFFEINE from the user's real logs.
class ProfileStatsRow extends StatelessWidget {
  const ProfileStatsRow({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<CaffeineLog>>(
      stream: CoffeeFirestoreService.getCoffeeLogs(),
      builder: (context, coffeeSnapshot) {
        return StreamBuilder<List<SleepLog>>(
          stream: SleepFirestoreService.getSleepLogs(),
          builder: (context, sleepSnapshot) {
            final bool loading = !coffeeSnapshot.hasData || !sleepSnapshot.hasData;
            final DateTime now = DateTime.now();

            final int streak = loading
                ? 0
                : StatisticsService.logStreak(
                    coffeeLogs: coffeeSnapshot.data!,
                    sleepLogs: sleepSnapshot.data!,
                    now: now,
                  );

            final double avgMg = loading
                ? 0
                : StatisticsService.averageDailyCaffeine(
                    logs: coffeeSnapshot.data!,
                    now: now,
                  );

            return Row(
              children: [
                Expanded(
                  child: ProfileStatCard(
                    title: 'LOG STREAK',
                    value: loading
                        ? '--'
                        : '$streak ${streak == 1 ? 'day' : 'days'}',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ProfileStatCard(
                    title: 'AVG PER DAY',
                    value: loading ? '--' : '${avgMg.round()} mg',
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
