import 'package:flutter/material.dart';

import '../../models/coffee_log.dart';
import '../../services/caffeine/active_caffeine_calc.dart';
import '../../services/caffeine/caffeine_curve.dart';
import '../../services/firestore/coffee_firestore_service.dart';
import '../../services/firestore/user_profile_service.dart';
import '../../services/statistics_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/log_coffee/log_confirmation.dart';

/// Shown after a coffee is saved. Reads today's logs, the caffeine limit
/// and bedtime, and shows them with LogConfirmation.
class DoneLogScreen extends StatelessWidget {
  final int caffeineMg;
  final String drinkName;
  final DateTime? consumedAt;

  const DoneLogScreen({
    super.key,
    required this.caffeineMg,
    required this.drinkName,
    this.consumedAt,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: StreamBuilder<List<CaffeineLog>>(
        stream: CoffeeFirestoreService.getCoffeeLogs(),
        builder: (context, logsSnapshot) => StreamBuilder<int>(
          stream: UserProfileService.getCaffeineLimitStream(),
          initialData: 400,
          builder: (context, limitSnapshot) => StreamBuilder<int>(
            stream: UserProfileService.getPreferredBedtimesStream(),
            initialData: 1380,
            builder: (context, bedtimeSnapshot) {
              final DateTime now = DateTime.now();
              final List<CaffeineLog>? logs = logsSnapshot.data;

              final int todayFromLogs = logs == null
                  ? 0
                  : StatisticsService.filterLogs(
                      logs: logs,
                      now: now,
                      period: "today",
                    ).fold(0, (sum, log) => sum + log.caffeineMg);

              return LogConfirmation(
                drinkName: drinkName,
                caffeineMg: caffeineMg,
                consumedAt: consumedAt,
                // at least this drink, even before the logs load
                todayMg: todayFromLogs < caffeineMg
                    ? caffeineMg
                    : todayFromLogs,
                limitMg: limitSnapshot.data ?? 400,
                curve: logs == null
                    ? null
                    : CaffeineCurve.build(
                        logs: logs,
                        now: now,
                        bedtime: ActiveCaffeineCalc.nextBedtime(
                          now: now,
                          bedtimeMinutes: bedtimeSnapshot.data ?? 1380,
                        ),
                      ),
                onDone: () => Navigator.pop(context),
              );
            },
          ),
        ),
      ),
    );
  }
}
