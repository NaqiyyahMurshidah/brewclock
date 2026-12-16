import 'package:flutter/material.dart';

import '../../services/sleep/sleep_comparison.dart';
import '../../services/sleep/sleep_predictor.dart';

/// "Prediction vs Actual": the model's predicted sleep next to the sleep the
/// user logged, for each night, plus how far off the model is on average.
class PredictionAccuracyCard extends StatelessWidget {
  final SleepComparisonSummary summary;

  /// How many nights to list under the latest one.
  final int maxNights;

  const PredictionAccuracyCard({
    super.key,
    required this.summary,
    this.maxNights = 7,
  });

  static const Color _card = Color(0xFF30261F);
  static const Color _box = Color(0xFF3A291F);
  static const Color _gold = Color(0xFFD8B17B);
  static const Color _muted = Color(0xFFB8A99C);

  // The model's own error on its test data (MAE), e.g. 28 min
  static final int _modelErrorMinutes = (SleepPredictor.maeHours * 60).round();

  @override
  Widget build(BuildContext context) {
    final NightComparison? latest = summary.latest;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Expanded(
                child: Text(
                  "Prediction vs Actual",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Icon(Icons.compare_arrows_rounded, color: _gold, size: 28),
            ],
          ),

          const SizedBox(height: 14),

          if (latest == null)
            Text(
              summary.nightsWithoutPrediction > 0
                  ? "Your logged sleep has no saved prediction yet. "
                        "Open the Tracker during the day, then log your "
                        "sleep the next morning."
                  : "Log what time you went to bed and woke up each morning "
                        "on the Home screen to see how close the prediction "
                        "was.",
              style: const TextStyle(color: _muted, fontSize: 14, height: 1.4),
            )
          else ...[
            Text(
              "Night of ${_nightLabel(latest.nightKey)}",
              style: const TextStyle(color: _muted, fontSize: 13),
            ),

            const SizedBox(height: 10),

            Row(
              children: [
                Expanded(
                  child: _ValueBox(
                    title: "PREDICTED",
                    value: SleepComparison.formatHours(latest.predictedHours),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ValueBox(
                    title: "ACTUAL",
                    value: SleepComparison.formatHours(latest.actualHours),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ValueBox(
                    title: "DIFFERENCE",
                    value: SleepComparison.formatDifference(
                      latest.differenceMinutes,
                    ),
                    valueColor: _differenceColor(latest.differenceMinutes),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            Text(
              _verdict(latest.differenceMinutes),
              style: const TextStyle(color: Colors.white, fontSize: 14),
            ),

            if (summary.nights.length > 1) ...[
              const SizedBox(height: 18),
              const Text(
                "RECENT NIGHTS",
                style: TextStyle(
                  color: _muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              for (final night in summary.nights.take(maxNights))
                _NightRow(night: night),
            ],

            const SizedBox(height: 16),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _box,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                "Average miss over ${summary.nights.length} "
                "${summary.nights.length == 1 ? 'night' : 'nights'}: "
                "±${summary.averageErrorMinutes.round()} min\n"
                "Model's error on its test data: ±$_modelErrorMinutes min",
                style: const TextStyle(
                  color: _muted,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  static Color _differenceColor(int minutes) {
    if (minutes.abs() <= 30) return const Color(0xFF8FC98F); // close
    return minutes < 0 ? const Color(0xFFE08A7A) : _gold;
  }

  static String _verdict(int minutes) {
    if (minutes.abs() <= 30) return "The prediction was close (within 30 min).";
    return minutes < 0
        ? "You slept less than predicted."
        : "You slept more than predicted.";
  }

  static const List<String> _months = [
    "Jan",
    "Feb",
    "Mar",
    "Apr",
    "May",
    "Jun",
    "Jul",
    "Aug",
    "Sep",
    "Oct",
    "Nov",
    "Dec",
  ];

  /// "2026-12-16" -> "16 Dec"
  static String _nightLabel(String key) {
    final parts = key.split('-');
    final int month = int.parse(parts[1]);
    return "${int.parse(parts[2])} ${_months[month - 1]}";
  }
}

class _ValueBox extends StatelessWidget {
  final String title;
  final String value;
  final Color valueColor;

  const _ValueBox({
    required this.title,
    required this.value,
    this.valueColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: PredictionAccuracyCard._box,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: PredictionAccuracyCard._muted,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                color: valueColor,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NightRow extends StatelessWidget {
  final NightComparison night;

  const _NightRow({required this.night});

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(color: Colors.white70, fontSize: 13);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              PredictionAccuracyCard._nightLabel(night.nightKey),
              style: style,
            ),
          ),
          Expanded(
            flex: 4,
            child: Text(
              "${SleepComparison.formatHours(night.predictedHours)} → "
              "${SleepComparison.formatHours(night.actualHours)}",
              style: style,
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              SleepComparison.formatDifference(night.differenceMinutes),
              textAlign: TextAlign.right,
              style: style.copyWith(
                color: PredictionAccuracyCard._differenceColor(
                  night.differenceMinutes,
                ),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
