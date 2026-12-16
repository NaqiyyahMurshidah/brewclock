import 'package:brewclock/widgets/statistics/period_selector.dart';
import 'package:flutter/material.dart';

import '../../models/coffee_log.dart';
import '../../models/sleep_log.dart';
import '../../models/sleep_prediction_log.dart';
import '../../models/user_profile.dart';

import '../../widgets/statistics/top_drink_card.dart';
import '../../widgets/statistics/caff_sleep_chart_card.dart';
import '../../widgets/common/page_header.dart';
import '../../widgets/statistics/sleep_score_card.dart';
import '../../widgets/statistics/prediction_accuracy_card.dart';

import '../../services/statistics_service.dart';
import '../../services/firestore/coffee_firestore_service.dart';
import '../../services/firestore/sleep_firestore_service.dart';
import '../../services/firestore/user_profile_service.dart';
import '../../services/sleep/sleep_prediction_service.dart';
import '../../services/sleep/sleep_comparison.dart';
import '../../services/sleep/sleep_check_in.dart';
import '../../services/firestore/sleep_prediction_firestore_service.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  StatsPeriod _selectedPeriod = StatsPeriod.today;

  @override
  Widget build(BuildContext context) {
    // COFFEE LOGS FROM FIRESTORE
    return StreamBuilder<List<CaffeineLog>>(
      stream: CoffeeFirestoreService.getCoffeeLogs(),

      builder: (context, coffeeSnapshot) {
        if (coffeeSnapshot.connectionState == ConnectionState.waiting) {
          return const _LoadingScreen();
        }

        if (coffeeSnapshot.hasError) {
          return const _ErrorScreen(message: "Failed to load coffee logs");
        }

        final List<CaffeineLog> coffeeLogs = coffeeSnapshot.data ?? [];

        // SLEEP LOGS FROM FIRESTORE
        return StreamBuilder<List<SleepLog>>(
          stream: SleepFirestoreService.getSleepLogs(),

          builder: (context, sleepSnapshot) {
            if (sleepSnapshot.connectionState == ConnectionState.waiting) {
              return const _LoadingScreen();
            }

            if (sleepSnapshot.hasError) {
              return const _ErrorScreen(message: "Failed to load sleep logs");
            }

            final List<SleepLog> sleepLogs = sleepSnapshot.data ?? [];

            final DateTime now = DateTime.now();

            // SELECTED PERIOD
            final String periodName = switch (_selectedPeriod) {
              StatsPeriod.today => "today",
              StatsPeriod.week => "week",
              StatsPeriod.month => "month",
            };

            // FILTER COFFEE LOGS
            final filteredCoffeeLogs = StatisticsService.filterLogs(
              logs: coffeeLogs,
              now: now,
              period: periodName,
            );

            // FILTER SLEEP LOGS
            final filteredSleepLogs = StatisticsService.filtersSleepLogs(
              logs: sleepLogs,
              now: now,
              period: periodName,
            );

            // LATEST SLEEP
            final SleepLog? latestSleep = filteredSleepLogs.isEmpty
                ? null
                : filteredSleepLogs.last;

            final String bedtimeText = latestSleep == null
                ? "--"
                : TimeOfDay.fromDateTime(latestSleep.bedtime).format(context);

            final String wakeTimeText = latestSleep == null
                ? "--"
                : TimeOfDay.fromDateTime(latestSleep.wakeTime).format(context);

            final String durationText;

            if (latestSleep == null) {
              durationText = "--";
            } else {
              final int hours = latestSleep.duration.inHours;

              final int minutes = latestSleep.duration.inMinutes % 60;

              durationText = "${hours}h ${minutes}m";
            }

            // AVERAGE CAFFEINE PER DAY (days with coffee in this period)
            final double avgCaffeine = StatisticsService.averagePerDay(
              filteredCoffeeLogs,
            );

            // TOP DRINK
            final String topDrink = StatisticsService.topDrink(
              filteredCoffeeLogs,
            );

            final int topDrinkMg = StatisticsService.topDrinkCaffeine(
              filteredCoffeeLogs,
              topDrink,
            );

            // UI
            return Scaffold(
              backgroundColor: const Color(0xFF1A1411),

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
                        label: "STATISTICS",
                        title: "Sleep and Caffeine statistic",
                        icon: Icons.bar_chart_outlined,
                      ),

                      const SizedBox(height: 10),

                      // PERIOD SELECTOR
                      PeriodSelector(
                        selectedPeriod: _selectedPeriod,

                        onChanged: (period) {
                          setState(() {
                            _selectedPeriod = period;
                          });
                        },
                      ),

                      const SizedBox(height: 22),

                      // SLEEP SCORE (ML prediction + real sleep log)
                      StreamBuilder<int>(
                        stream: UserProfileService.getSleepGoalStream(),
                        initialData: 8,
                        builder: (context, goalSnapshot) {
                          final double sleepGoalHours =
                              SleepPredictionService.goalToHours(
                                goalSnapshot.data ?? 8,
                              );

                          // The user's health details (Edit Profile)
                          return StreamBuilder<UserProfile>(
                            stream: UserProfileService.getUserProfileStream(),
                            builder: (context, profileSnapshot) {
                              final SleepProfile profile =
                                  (profileSnapshot.data ?? UserProfile.empty)
                                      .toSleepProfile();

                              // Ask the ML model, using this period's coffee.
                              // Shows the built-in answer at once, then the
                              // Flask server's answer when it arrives.
                              return FutureBuilder<SleepPrediction>(
                                future: SleepPredictionService.predictOnline(
                                  coffeeLogs: filteredCoffeeLogs,
                                  profile: profile,
                                  sleepGoalHours: sleepGoalHours,
                                  // Only "Today" is a prediction for one
                                  // night; week/month are averages, so don't
                                  // save those. Wait for the real profile.
                                  saveForDay:
                                      _selectedPeriod == StatsPeriod.today &&
                                          profileSnapshot.hasData
                                      ? now
                                      : null,
                                ),
                                initialData: SleepPredictionService.predict(
                                  coffeeLogs: filteredCoffeeLogs,
                                  profile: profile,
                                  sleepGoalHours: sleepGoalHours,
                                ),
                                builder: (context, predictionSnapshot) {
                                  final SleepPrediction prediction =
                                      predictionSnapshot.data!;

                                  // Bottom row: the logged sleep if there is
                                  // one, else tonight's predicted times
                                  return StreamBuilder<int>(
                                    stream:
                                        UserProfileService.getPreferredBedtimesStream(),
                                    initialData: 1380,
                                    builder: (context, bedtimeSnapshot) {
                                      final int usualBedtime =
                                          bedtimeSnapshot.data ?? 1380;
                                      final bool logged = latestSleep != null;

                                      return SleepScoreCard(
                                        // From the ML model
                                        score: prediction.score,
                                        quality: prediction.label,
                                        stars: prediction.stars,
                                        predictedSleep:
                                            prediction.predictedText,

                                        // Real Firestore data, or predicted
                                        bedtime: logged
                                            ? bedtimeText
                                            : TimeOfDay(
                                                hour: (usualBedtime ~/ 60) % 24,
                                                minute: usualBedtime % 60,
                                              ).format(context),
                                        wakeTime: logged
                                            ? wakeTimeText
                                            : SleepCheckIn.predictedWakeUp(
                                                usualBedtime,
                                                prediction.predictedHours,
                                              ).format(context),
                                        duration: logged
                                            ? durationText
                                            : prediction.predictedText,
                                        detailsPredicted: !logged,
                                        detailsLabel: logged
                                            ? (_selectedPeriod ==
                                                      StatsPeriod.today
                                                  ? "LAST NIGHT · LOGGED"
                                                  : "LATEST NIGHT · LOGGED")
                                            : "TONIGHT · PREDICTED",
                                        detailsHint: logged
                                            ? null
                                            : "Your usual bedtime + predicted "
                                                  "sleep. Log your sleep on "
                                                  "Home to see real times.",
                                        isExpanded: true,
                                      );
                                    },
                                  );
                                },
                              );
                            },
                          );
                        },
                      ),

                      const SizedBox(height: 20),

                      // PREDICTION VS ACTUAL
                      // Each logged night next to the prediction saved for it
                      StreamBuilder<List<SleepPredictionLog>>(
                        stream:
                            SleepPredictionFirestoreService.getPredictions(),
                        builder: (context, predictionsSnapshot) {
                          return PredictionAccuracyCard(
                            summary: SleepComparison.compare(
                              sleepLogs: filteredSleepLogs,
                              predictions: predictionsSnapshot.data ?? [],
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: 20),

                      // TOP DRINK
                      TopDrinkCard(
                        topDrinkMg: topDrinkMg,
                        caffeineType: topDrink,
                        maxCaffeine: 200,
                        avgCaffeine: avgCaffeine.round(),
                      ),

                      const SizedBox(height: 22),

                      // CAFFEINE VS SLEEP
                      _buildChart(
                        coffeeLogs: coffeeLogs,
                        sleepLogs: sleepLogs,
                        now: now,
                      ),

                      const SizedBox(height: 22),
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

  // CAFFEINE VS SLEEP CHART
  /// Today: by clock (12 AM – 12 AM). Weekly: by day (Mon–Sun).
  /// Monthly: by month (Jan–Dec).
  Widget _buildChart({
    required List<CaffeineLog> coffeeLogs,
    required List<SleepLog> sleepLogs,
    required DateTime now,
  }) {
    switch (_selectedPeriod) {
      case StatsPeriod.today:
        // Points every 30 min: index 0 = 12 AM, 12 = 6 AM, 48 = 12 AM
        final List<double> caffeine = StatisticsService.caffeineByClock(
          logs: coffeeLogs,
          now: now,
        );
        final double nowX = (now.hour * 60 + now.minute) / 30;
        const Map<int, String> clockLabels = {
          0: "12AM",
          12: "6AM",
          24: "12PM",
          36: "6PM",
          48: "12AM",
        };

        return StreamBuilder<int>(
          stream: UserProfileService.getPreferredBedtimesStream(),
          initialData: 1380,
          builder: (context, bedtimeSnapshot) {
            final bands = StatisticsService.sleepBandsToday(
              sleepLogs: sleepLogs,
              now: now,
              bedtimeMinutes: bedtimeSnapshot.data ?? 1380,
            );
            return CaffSleepChartCard(
              subtitle: "Today",
              caffeineLabel: "Caffeine in body (mg)",
              caffeineMg: caffeine,
              caffeineForecastFrom: nowX.floor(),
              nowX: nowX,
              bands: [
                for (final band in bands)
                  ChartBand(
                    startX: band.startHour * 2,
                    endX: band.endHour * 2,
                    planned: band.planned,
                  ),
              ],
              gridEvery: 6, // every 3 hours
              xLabels: [for (int i = 0; i <= 48; i++) clockLabels[i] ?? ""],
            );
          },
        );

      case StatsPeriod.week:
        final List<DateTime> days = StatisticsService.chartDays(
          now: now,
          period: "week",
        );
        const List<String> weekLetters = ["M", "T", "W", "T", "F", "S", "S"];
        return CaffSleepChartCard(
          subtitle: "This week",
          caffeineMg: StatisticsService.dailyCaffeine(
            logs: coffeeLogs,
            days: days,
            now: now,
          ),
          sleepHours: StatisticsService.dailySleepHours(
            logs: sleepLogs,
            days: days,
          ),
          xLabels: [for (final day in days) weekLetters[day.weekday - 1]],
        );

      case StatsPeriod.month:
        return CaffSleepChartCard(
          subtitle: "${now.year} · avg per day",
          caffeineMg: StatisticsService.caffeineByMonth(
            logs: coffeeLogs,
            now: now,
          ),
          sleepHours: StatisticsService.sleepByMonth(logs: sleepLogs, now: now),
          xLabels: const [
            "J",
            "F",
            "M",
            "A",
            "M",
            "J",
            "J",
            "A",
            "S",
            "O",
            "N",
            "D",
          ],
        );
    }
  }
}

// SMALL LOADING SCREEN
class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFF1A1411),
      body: Center(child: CircularProgressIndicator()),
    );
  }
}

// SMALL ERROR SCREEN
class _ErrorScreen extends StatelessWidget {
  final String message;

  const _ErrorScreen({required this.message});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1411),
      body: Center(
        child: Text(message, style: const TextStyle(color: Colors.white)),
      ),
    );
  }
}
