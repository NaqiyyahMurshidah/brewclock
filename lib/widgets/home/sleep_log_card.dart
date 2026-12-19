import 'package:flutter/material.dart';
import '../../models/coffee_log.dart';
import '../../models/sleep_log.dart';
import '../../models/sleep_prediction_log.dart';
import '../../services/firestore/coffee_firestore_service.dart';
import '../../services/firestore/sleep_firestore_service.dart';
import '../../services/firestore/sleep_prediction_firestore_service.dart';
import '../../services/firestore/user_profile_service.dart';
import '../../services/notifications/reminder_notification_service.dart';
import '../../services/sleep/sleep_check_in.dart';
import '../../services/sleep/sleep_comparison.dart';
import '../../services/sleep/sleep_prediction_service.dart';
import 'package:brewclock/theme/app_colors.dart';

class SleepLogCard extends StatefulWidget {
  final TimeOfDay? initialBedtime;
  final TimeOfDay? initialWakeup;
  final void Function(TimeOfDay bedtime, TimeOfDay wakeup, Duration duration)?
  onSaved;

  const SleepLogCard({
    super.key,
    this.initialBedtime,
    this.initialWakeup,
    this.onSaved,
  });

  @override
  State<SleepLogCard> createState() => _SleepLogCardState();
}

class _SleepLogCardState extends State<SleepLogCard> {
  TimeOfDay? bedtime;
  TimeOfDay? wakeup;

  // For the morning check-in
  TimeOfDay? _usualBedtime; // the bedtime set on the Goals screen
  String? _skippedOn; // day the user closed the check-in without saving
  bool _settingsLoaded = false;
  String? _askedOn; // day the check-in was already opened in this app run

  @override
  void initState() {
    super.initState();

    bedtime = widget.initialBedtime;
    wakeup = widget.initialWakeup;
    _loadCheckInSettings();
  }

  Future<void> _loadCheckInSettings() async {
    try {
      final int bedtimeMinutes =
          await UserProfileService.getPreferredBedtimesStream().first;
      final String? skippedOn =
          await SleepFirestoreService.getCheckInSkippedOn();

      if (!mounted) return;
      setState(() {
        _usualBedtime = TimeOfDay(
          hour: (bedtimeMinutes ~/ 60) % 24,
          minute: bedtimeMinutes % 60,
        );
        _skippedOn = skippedOn;
        _settingsLoaded = true;
      });
    } catch (error) {
      debugPrint("Could not load sleep check-in settings: $error");
    }
  }

  // Opens the check-in by itself once a day, if last night isn't logged yet.
  void _maybeAskCheckIn(List<SleepLog> logs) {
    final DateTime now = DateTime.now();
    final String today = SleepPredictionLog.dateKey(now);

    if (!_settingsLoaded || _askedOn == today) return;
    if (!SleepCheckIn.shouldAsk(logs: logs, now: now, skippedOn: _skippedOn)) {
      return;
    }

    _askedOn = today;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _timeLog(morning: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<SleepLog>>(
      stream: SleepFirestoreService.getSleepLogs(),

      builder: (context, snapshot) {
        final List<SleepLog> logs = snapshot.data ?? [];
        final DateTime now = DateTime.now();

        // "Last night" = the sleep that ended (woke up) today
        final List<SleepLog> todayLogs = logs
            .where((log) => SleepCheckIn.loggedToday([log], now))
            .toList();
        final SleepLog? latestLog = todayLogs.isEmpty ? null : todayLogs.last;

        if (snapshot.hasData) _maybeAskCheckIn(logs);

        // Already logged today: no "What time did you wake up?" notification
        if (latestLog != null) {
          ReminderNotificationService.markMorningCheckInDone();
        }

        final TimeOfDay? displayBedtime =
            bedtime ??
            (latestLog == null
                ? null
                : TimeOfDay.fromDateTime(latestLog.bedtime));

        final TimeOfDay? displayWakeup =
            wakeup ??
            (latestLog == null
                ? null
                : TimeOfDay.fromDateTime(latestLog.wakeTime));

        final Duration? displayDuration = latestLog?.duration;

        return Container(
          padding: const EdgeInsets.all(18),
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            children: [
              Icon(Icons.bedtime_rounded, color: AppColors.accent, size: 32),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Last Night's Sleep",
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      latestLog == null
                          ? "What time did you wake up today?"
                          : "${_formatTime(displayBedtime!)} – "
                                "${_formatTime(displayWakeup!)} • "
                                "${_formatDuration(displayDuration!)}",
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),

              OutlinedButton(
                onPressed: () => _timeLog(lastNight: latestLog),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.accent,
                  side: BorderSide(color: AppColors.accent),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(latestLog == null ? "Log Sleep" : "Edit"),
              ),
            ],
          ),
        );
      },
    );
  }

  //show user input log wakeup time
  // [morning] = opened by itself as the daily check-in.
  // [lastNight] = today's saved log, when editing it.
  Future<void> _timeLog({bool morning = false, SleepLog? lastNight}) async {
    final DateTime now = DateTime.now();

    // Start with the saved times, else the usual bedtime and "now"
    TimeOfDay? selectedBedtime = lastNight != null
        ? TimeOfDay.fromDateTime(lastNight.bedtime)
        : (bedtime ?? _usualBedtime);
    TimeOfDay? selectedWakeup = lastNight != null
        ? TimeOfDay.fromDateTime(lastNight.wakeTime)
        : (wakeup ??
              (now.hour < 12 ? SleepCheckIn.suggestedWakeUp(now) : null));

    bool saved = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final Duration? duration = _calcSleepDuration(
              selectedBedtime,
              selectedWakeup,
            );

            return Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 30),
              decoration: BoxDecoration(
                color: AppColors.elevated,
                borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
              ),

              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  //drag habdler
                  Container(
                    width: 45,
                    height: 5,
                    decoration: BoxDecoration(
                      color: AppColors.textMuted,
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),

                  const SizedBox(height: 15),

                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          morning ? "Good morning! ☀️" : "Last Night's Sleep",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      IconButton(
                        onPressed: () {
                          Navigator.pop(sheetContext);
                        },
                        icon: Icon(Icons.close, color: AppColors.textPrimary),
                      ),
                    ],
                  ),

                  Text(
                    morning
                        ? "When did you go to bed and wake up? "
                              "Check the times, then tap Save."
                        : "Click to enter last night's sleep time",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),

                  const SizedBox(height: 25),

                  Row(
                    children: [
                      Expanded(
                        child: _TimeCard(
                          title: "Bedtime",
                          time: selectedBedtime,
                          icon: Icons.bedtime_rounded,
                          onTap: () async {
                            final TimeOfDay? result = await showTimePicker(
                              context: sheetContext,
                              initialTime:
                                  selectedBedtime ??
                                  const TimeOfDay(hour: 23, minute: 0),
                            );

                            if (result != null) {
                              setSheetState(() {
                                selectedBedtime = result;
                              });
                            }
                          },
                        ),
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: _TimeCard(
                          title: "Wake-up",
                          time: selectedWakeup,
                          icon: Icons.wb_sunny_rounded,
                          onTap: () async {
                            final TimeOfDay? result = await showTimePicker(
                              context: sheetContext,
                              initialTime:
                                  selectedWakeup ??
                                  const TimeOfDay(hour: 7, minute: 0),
                            );

                            if (result != null) {
                              setSheetState(() {
                                selectedWakeup = result;
                              });
                            }
                          },
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 22),
                    decoration: BoxDecoration(
                      color: AppColors.cardRaised,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.border),
                    ),

                    child: Column(
                      children: [
                        Text(
                          "Sleep Duration",
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 14,
                          ),
                        ),

                        const SizedBox(height: 8),

                        Text(
                          duration == null
                              ? "No Data"
                              : _formatDuration(duration),
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 25,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 30),

                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton(
                      onPressed: duration == null
                          ? null
                          : () async {
                              final SleepLog sleepLog = SleepCheckIn.buildLog(
                                bedtime: selectedBedtime!,
                                wakeTime: selectedWakeup!,
                                now: DateTime.now(),
                              );

                              try {
                                // Save to Firestore first
                                await SleepFirestoreService.addSleepLog(
                                  sleepLog,
                                );

                                if (!mounted) {
                                  return;
                                } //check whether the context is safe
                                if (!sheetContext.mounted) {
                                  return;
                                } //check the context its exist

                                saved = true;
                                setState(() {
                                  bedtime = TimeOfDay.fromDateTime(
                                    sleepLog.bedtime,
                                  );

                                  wakeup = TimeOfDay.fromDateTime(
                                    sleepLog.wakeTime,
                                  );
                                });

                                final messenger = ScaffoldMessenger.of(context);
                                Navigator.pop(sheetContext);

                                // Compare with the model's prediction
                                final String message = await _comparisonMessage(
                                  sleepLog,
                                );
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(message),
                                    duration: const Duration(seconds: 6),
                                  ),
                                );
                              } catch (error) {
                                debugPrint("Failed to save sleep: $error");

                                if (!context.mounted) return;

                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      "Failed to save sleep. Please try again.",
                                    ),
                                  ),
                                );
                              }
                            },

                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.accent,
                        disabledForegroundColor: AppColors.faint(.30),
                        side: BorderSide(
                          color: duration == null
                              ? AppColors.faint(.24)
                              : AppColors.accent,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: const Text(
                        "Save Sleep",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    // Closed the morning check-in without saving: don't ask again today
    // (in the app or by notification)
    if (morning && !saved) {
      ReminderNotificationService.markMorningCheckInDone();
      _skippedOn = SleepPredictionLog.dateKey(DateTime.now());
      try {
        await SleepFirestoreService.skipCheckIn(DateTime.now());
      } catch (error) {
        debugPrint("Could not save check-in skip: $error");
      }
    }
  }

  /// "Saved! Predicted 7h 1m · You slept 6h 40m (−21 min)"
  ///
  /// Uses the prediction saved for that night. If there is none (the app
  /// wasn't opened on the Tracker/Statistics that day), it makes one now
  /// from that day's coffee, which is the same information the model would
  /// have had at bedtime, and saves it.
  Future<String> _comparisonMessage(SleepLog log) async {
    const String savedOnly = "Sleep successfully recorded";

    try {
      final String night = SleepCheckIn.nightKeyFor(log.wakeTime);
      double? predictedHours =
          (await SleepPredictionFirestoreService.getPrediction(
            night,
          ))?.predictedHours;

      if (predictedHours == null) {
        final DateTime nightDay = DateTime(
          log.wakeTime.year,
          log.wakeTime.month,
          log.wakeTime.day - 1,
        );
        final List<CaffeineLog> coffee =
            (await CoffeeFirestoreService.getCoffeeLogs().first)
                .where(
                  (c) =>
                      SleepPredictionLog.dateKey(c.consumedAt) ==
                      SleepPredictionLog.dateKey(nightDay),
                )
                .toList();
        final profile = await UserProfileService.getUserProfile();

        final SleepPrediction prediction =
            await SleepPredictionService.predictOnline(
              coffeeLogs: coffee,
              sleepGoalHours: 8,
              profile: profile.toSleepProfile(),
              saveForDay: nightDay,
            );
        predictedHours = prediction.predictedHours;
      }

      final int difference = (log.duration.inMinutes - predictedHours * 60)
          .round();

      return "Saved! Predicted ${SleepComparison.formatHours(predictedHours)}"
          " · You slept ${SleepComparison.formatHours(log.duration.inMinutes / 60)}"
          " (${SleepComparison.formatDifference(difference)})";
    } catch (error) {
      debugPrint("Could not compare with prediction: $error");
      return savedOnly;
    }
  }

  Duration? _calcSleepDuration(TimeOfDay? bedtime, TimeOfDay? wakeup) {
    if (bedtime == null || wakeup == null) {
      return null;
    }

    final int bedtimeMinutes = bedtime.hour * 60 + bedtime.minute;

    int wakeupMinutes = wakeup.hour * 60 + wakeup.minute;

    //wakeup normally on the following day
    if (wakeupMinutes < bedtimeMinutes) {
      wakeupMinutes += 24 * 60;
    }

    return Duration(minutes: wakeupMinutes - bedtimeMinutes);
  }

  String _formatDuration(Duration duration) {
    final int hours = duration.inHours;
    final int minutes = duration.inMinutes.remainder(60);

    return "$hours h ${minutes.toString().padLeft(2, '0')} min";
  }

  String _formatTime(TimeOfDay time) {
    final int hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;

    final String minute = time.minute.toString().padLeft(2, '0');

    final String period = time.period == DayPeriod.am ? "AM" : "PM";

    return "$hour:$minute $period";
  }
}

class _TimeCard extends StatelessWidget {
  final String title;
  final TimeOfDay? time;
  final IconData icon;
  final VoidCallback onTap;

  const _TimeCard({
    required this.title,
    required this.time,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.cardRaised,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.outline),
          ),
          child: Row(
            children: [
              Icon(icon, color: AppColors.accent, size: 28),

              const SizedBox(width: 10),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),

                    const SizedBox(height: 3),

                    Text(
                      time == null ? "Select" : time!.format(context),
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
