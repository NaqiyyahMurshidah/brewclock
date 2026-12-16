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
import '../../widgets/statistics/caffeine_sleep_bars_card.dart';
import '../../widgets/statistics/chart_summary.dart';
import '../../services/caffeine/active_caffeine_calc.dart';
import '../../services/caffeine/caffeine_curve.dart';

import '../../services/statistics_service.dart';
import '../../services/firestore/coffee_firestore_service.dart';
import '../../services/firestore/sleep_firestore_service.dart';
import '../../services/firestore/user_profile_service.dart';
import '../../services/sleep/sleep_prediction_service.dart';
import '../../services/sleep/sleep_comparison.dart';
import '../../services/sleep/sleep_check_in.dart';
import '../../services/firestore/sleep_prediction_firestore_service.dart';
import 'package:brewclock/theme/app_colors.dart';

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

            // UI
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
                        logs: filteredCoffeeLogs,
                        isToday: _selectedPeriod == StatsPeriod.today,
                        periodLabel: switch (_selectedPeriod) {
                          StatsPeriod.today => "Today",
                          StatsPeriod.week => "This week",
                          StatsPeriod.month => "This month",
                        },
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
  // Today: by clock. Weekly: by day. Monthly: by month.
  // Each view starts with the key numbers and one plain sentence.
  Widget _buildChart({
    required List<CaffeineLog> coffeeLogs,
    required List<SleepLog> sleepLogs,
    required DateTime now,
  }) {
    switch (_selectedPeriod) {
      case StatsPeriod.today:
        return _todayChart(coffeeLogs, sleepLogs, now);
      case StatsPeriod.week:
        return _weekChart(coffeeLogs, sleepLogs, now);
      case StatsPeriod.month:
        return _yearChart(coffeeLogs, sleepLogs, now);
    }
  }

  static const List<String> _monthNames = [
    "January",
    "February",
    "March",
    "April",
    "May",
    "June",
    "July",
    "August",
    "September",
    "October",
    "November",
    "December",
  ];
  static const List<String> _dayNames = [
    "Mon",
    "Tue",
    "Wed",
    "Thu",
    "Fri",
    "Sat",
    "Sun",
  ];

  static String _hoursText(double? hours) =>
      hours == null ? "--" : CaffeineSleepBarsCard.hoursText(hours);

  // Sleep goal (hours) for the dashed goal line
  Widget _withSleepGoal(Widget Function(double goalHours) build) {
    return StreamBuilder<int>(
      stream: UserProfileService.getSleepGoalStream(),
      initialData: 8,
      builder: (context, snapshot) =>
          build(SleepPredictionService.goalToHours(snapshot.data ?? 8)),
    );
  }

  /// "Keep logging" message until there are enough nights to compare.
  static String _notEnoughYet(int nightsLogged) => nightsLogged == 0
      ? "Log your sleep each morning to see how your coffee affects it."
      : "$nightsLogged ${nightsLogged == 1 ? 'night' : 'nights'} logged so "
            "far. Log at least 4 to see how your coffee affects your sleep.";

  Widget _todayChart(
    List<CaffeineLog> coffeeLogs,
    List<SleepLog> sleepLogs,
    DateTime now,
  ) {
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

    final int todayMg = StatisticsService.filterLogs(
      logs: coffeeLogs,
      now: now,
      period: "today",
    ).fold(0, (sum, log) => sum + log.caffeineMg);

    final List<SleepLog> lastNight = StatisticsService.filtersSleepLogs(
      logs: sleepLogs,
      now: now,
      period: "today",
    );

    return StreamBuilder<int>(
      stream: UserProfileService.getPreferredBedtimesStream(),
      initialData: 1380,
      builder: (context, bedtimeSnapshot) {
        final int bedtimeMinutes = bedtimeSnapshot.data ?? 1380;
        final bands = StatisticsService.sleepBandsToday(
          sleepLogs: sleepLogs,
          now: now,
          bedtimeMinutes: bedtimeMinutes,
        );

        // Same sentence as the Tracker's "Caffeine in your body" card
        final CaffeineCurve curve = CaffeineCurve.build(
          logs: coffeeLogs,
          now: now,
          bedtime: ActiveCaffeineCalc.nextBedtime(
            now: now,
            bedtimeMinutes: bedtimeMinutes,
          ),
        );
        final bool good = curve.sleepFriendlyAtBedtime;

        return CaffSleepChartCard(
          subtitle: "Today, by the clock",
          summary: ChartSummary(
            stats: [
              ChartStat("COFFEE TODAY", "$todayMg mg"),
              ChartStat(
                "LAST NIGHT",
                lastNight.isEmpty
                    ? "Not logged"
                    : _hoursText(lastNight.last.duration.inMinutes / 60),
                color: AppColors.sleep,
              ),
            ],
            message: curve.summary(
              (t) => TimeOfDay.fromDateTime(t).format(context),
            ),
            icon: good ? Icons.check_circle_outline : Icons.info_outline,
            iconColor: good ? AppColors.success : AppColors.warning,
          ),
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
  }

  Widget _weekChart(
    List<CaffeineLog> coffeeLogs,
    List<SleepLog> sleepLogs,
    DateTime now,
  ) {
    final List<DateTime> days = StatisticsService.chartDays(
      now: now,
      period: "week",
    );
    final List<double?> sleep = StatisticsService.sleepByNight(
      logs: sleepLogs,
      days: days,
    );
    final insight = StatisticsService.caffeineSleepInsight(
      coffeeLogs: coffeeLogs,
      sleepLogs: sleepLogs,
      days: days.where((d) => !d.isAfter(now)).toList(),
    );
    final double avgMg = StatisticsService.averagePerDay(
      StatisticsService.filterLogs(logs: coffeeLogs, now: now, period: "week"),
    );
    const List<String> letters = ["M", "T", "W", "T", "F", "S", "S"];

    return _withSleepGoal(
      (goal) => CaffeineSleepBarsCard(
        subtitle: "This week",
        caffeineMg: StatisticsService.dailyCaffeine(
          logs: coffeeLogs,
          days: days,
          now: now,
        ),
        sleepHours: sleep,
        xLabels: [for (final d in days) letters[d.weekday - 1]],
        tooltipLabels: [
          for (final d in days)
            "${_dayNames[d.weekday - 1]} ${d.day} "
                "${_monthNames[d.month - 1].substring(0, 3)}",
        ],
        sleepGoalHours: goal,
        stats: [
          ChartStat("AVG CAFFEINE", "${avgMg.round()} mg/day"),
          ChartStat(
            "AVG SLEEP",
            _hoursText(StatisticsService.averageOf(sleep)),
            color: AppColors.sleep,
          ),
        ],
        message:
            insight?.sentence ??
            _notEnoughYet(sleep.whereType<double>().length),
      ),
    );
  }

  Widget _yearChart(
    List<CaffeineLog> coffeeLogs,
    List<SleepLog> sleepLogs,
    DateTime now,
  ) {
    // Every day of this year so far, for the yearly averages and insight
    final List<DateTime> yearDays = [
      for (
        DateTime d = DateTime(now.year, 1, 1);
        !d.isAfter(now);
        d = DateTime(d.year, d.month, d.day + 1)
      )
        d,
    ];
    final List<double?> yearSleep = StatisticsService.sleepByNight(
      logs: sleepLogs,
      days: yearDays,
    );
    final insight = StatisticsService.caffeineSleepInsight(
      coffeeLogs: coffeeLogs,
      sleepLogs: sleepLogs,
      days: yearDays,
    );
    final double avgMg = StatisticsService.averagePerDay(
      coffeeLogs.where((l) => l.consumedAt.year == now.year).toList(),
    );

    return _withSleepGoal(
      (goal) => CaffeineSleepBarsCard(
        subtitle: "${now.year}, month by month",
        caffeineTitle: "Average caffeine per day",
        sleepTitle: "Average sleep per night",
        footnote:
            "Each month shows its daily average. Empty months have no "
            "logs yet. This shows a pattern, not proof.",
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
        tooltipLabels: _monthNames,
        sleepGoalHours: goal,
        stats: [
          ChartStat("AVG CAFFEINE ${now.year}", "${avgMg.round()} mg/day"),
          ChartStat(
            "AVG SLEEP ${now.year}",
            _hoursText(StatisticsService.averageOf(yearSleep)),
            color: AppColors.sleep,
          ),
        ],
        message:
            insight?.sentence ??
            _notEnoughYet(yearSleep.whereType<double>().length),
      ),
    );
  }
}

// SMALL LOADING SCREEN
class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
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
      backgroundColor: AppColors.background,
      body: Center(
        child: Text(message, style: TextStyle(color: AppColors.textPrimary)),
      ),
    );
  }
}
