import 'package:flutter/material.dart';

import '../../models/coffee_log.dart';
import '../../models/user_profile.dart';

import '../../widgets/tracker/active_caffeine_card.dart';
import '../../widgets/tracker/decay_curve_card.dart';
import '../../services/caffeine/caffeine_curve.dart';
import '../../widgets/tracker/bedtime_forecast_card.dart';
import '../../widgets/common/page_header.dart';

import '../../services/caffeine/active_caffeine_calc.dart';
import '../../services/firestore/coffee_firestore_service.dart';
import '../../services/firestore/user_profile_service.dart';
import '../../services/sleep/sleep_prediction_service.dart';
import '../../services/statistics_service.dart';
import 'package:brewclock/theme/app_colors.dart';

class TrackerScreen extends StatelessWidget {
  const TrackerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<CaffeineLog>>(
      // Get coffee logs from Firestore
      stream: CoffeeFirestoreService.getCoffeeLogs(),

      builder: (context, coffeeSnapshot) {
        // While Firestore is loading
        if (coffeeSnapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            backgroundColor: AppColors.background,
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // If Firestore has an error
        if (coffeeSnapshot.hasError) {
          return Scaffold(
            backgroundColor: AppColors.background,
            body: Center(
              child: Text(
                "Failed to load coffee logs",
                style: TextStyle(color: AppColors.textPrimary),
              ),
            ),
          );
        }

        // These logs now come from Firestore
        final List<CaffeineLog> logs = coffeeSnapshot.data ?? [];

        final DateTime now = DateTime.now();

        // Calculate active caffeine
        final double activeCaffeine =
            ActiveCaffeineCalc.calculateTotalActivateCaffeine(
              logs: logs,
              now: now,
            );

        // Get user's caffeine limit from Firestore
        return StreamBuilder<int>(
          stream: UserProfileService.getCaffeineLimitStream(),

          initialData: 400,

          builder: (context, limitSnapshot) {
            final int caffeineLimit = limitSnapshot.data ?? 400;

            return Scaffold(
              backgroundColor: AppColors.background,

              body: SafeArea(
                child: ScrollConfiguration(
                  behavior: ScrollConfiguration.of(
                    context,
                  ).copyWith(overscroll: false),

                  child: ListView(
                    padding: const EdgeInsets.all(24),

                    physics: const ClampingScrollPhysics(),

                    children: [
                      const PageHeader(
                        label: "TRACKER",
                        title: "Active Caffeine",
                        icon: Icons.local_cafe,
                      ),

                      const SizedBox(height: 24),

                      // Active caffeine
                      ActiveCaffeineCard(
                        caffeine: activeCaffeine.round(),
                        limit: caffeineLimit,
                      ),

                      const SizedBox(height: 24),

                      // Caffeine in your body: now -> bedtime
                      StreamBuilder<int>(
                        stream: UserProfileService.getPreferredBedtimesStream(),
                        initialData: 1380, // 11:00 PM
                        builder: (context, bedtimeSnapshot) {
                          return DecayCurveCard(
                            curve: CaffeineCurve.build(
                              logs: logs,
                              now: now,
                              bedtime: ActiveCaffeineCalc.nextBedtime(
                                now: now,
                                bedtimeMinutes: bedtimeSnapshot.data ?? 1380,
                              ),
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: 24),

                      // Bedtime forecast (real decay at bedtime + ML sleep)
                      StreamBuilder<int>(
                        stream: UserProfileService.getPreferredBedtimesStream(),
                        initialData: 1380, // 11:00 PM
                        builder: (context, bedtimeSnapshot) {
                          final DateTime bedtime =
                              ActiveCaffeineCalc.nextBedtime(
                                now: now,
                                bedtimeMinutes: bedtimeSnapshot.data ?? 1380,
                              );

                          // caffeine still in the body at bedtime
                          final double caffeineAtBedtime =
                              ActiveCaffeineCalc.calculateTotalActivateCaffeine(
                                logs: logs,
                                now: bedtime,
                              );

                          // ML model, using today's coffee.
                          // Built-in answer at once, then the Flask server's.
                          final todayLogs = StatisticsService.filterLogs(
                            logs: logs,
                            now: now,
                            period: "today",
                          );

                          // The user's health details (Edit Profile)
                          return StreamBuilder<UserProfile>(
                            stream: UserProfileService.getUserProfileStream(),
                            builder: (context, profileSnapshot) {
                              final SleepProfile profile =
                                  (profileSnapshot.data ?? UserProfile.empty)
                                      .toSleepProfile();

                              return FutureBuilder<SleepPrediction>(
                                future: SleepPredictionService.predictOnline(
                                  coffeeLogs: todayLogs,
                                  profile: profile,
                                  sleepGoalHours: 8, // score not shown here
                                  // save tonight's prediction, but only once
                                  // the real profile has loaded
                                  saveForDay: profileSnapshot.hasData
                                      ? now
                                      : null,
                                ),
                                initialData: SleepPredictionService.predict(
                                  coffeeLogs: todayLogs,
                                  profile: profile,
                                  sleepGoalHours: 8,
                                ),
                                builder: (context, predictionSnapshot) {
                                  return BedtimeForecastCard(
                                    caffeineLeft: caffeineAtBedtime.round(),
                                    bedTime: TimeOfDay.fromDateTime(
                                      bedtime,
                                    ).format(context),
                                    predictedSleep:
                                        predictionSnapshot.data!.predictedText,
                                  );
                                },
                              );
                            },
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
