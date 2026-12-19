import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'chart_summary.dart';
import 'package:brewclock/theme/app_colors.dart';

/// "Caffeine vs Sleep" for Weekly and Monthly: two simple bar charts, one
/// above the other, sharing the same days/months.
///
///   Caffeine  ▆ ▃ ▁ ▇          (mg that day)
///   Sleep     ▅ ▆ ▇ ▃          (hours the night after) --- goal ---
///             M T W T F S S
///
/// Each panel has its own scale, so there's no second y-axis to decode.
class CaffeineSleepBarsCard extends StatelessWidget {
  final String subtitle; // "This week", "2026 · monthly averages"
  final List<double?> caffeineMg;
  final List<double?> sleepHours; // the night after each day
  final List<String> xLabels; // "M", "T"... or "J", "F"...
  final List<String> tooltipLabels; // "Tue 15 Dec", "March"...
  final double sleepGoalHours;
  final List<ChartStat> stats;
  final String message;
  final String caffeineTitle;
  final String sleepTitle;
  final String footnote;

  const CaffeineSleepBarsCard({
    super.key,
    required this.subtitle,
    required this.caffeineMg,
    required this.sleepHours,
    required this.xLabels,
    required this.tooltipLabels,
    required this.sleepGoalHours,
    required this.stats,
    required this.message,
    this.caffeineTitle = "Caffeine per day",
    this.sleepTitle = "Sleep the night after",
    this.footnote =
        "Each sleep bar is the night after that day's coffee. "
        "This shows a pattern, not proof: other things affect sleep too.",
  });

  static Color get _card => AppColors.card;
  static Color get _gold => AppColors.accent;
  static Color get _muted => AppColors.textMuted;

  /// Top of the caffeine scale: at least 200 mg, next 100 above the peak.
  static double caffeineAxisMax(List<double?> values) {
    final double biggest = values.whereType<double>().fold(0.0, math.max);
    return math.max(200, ((biggest * 1.1) / 100).ceil() * 100).toDouble();
  }

  /// Top of the sleep scale: 10 h, or more if someone slept longer.
  static double sleepAxisMax(List<double?> values, double goal) {
    final double biggest = values.whereType<double>().fold(goal, math.max);
    return math.max(10, (biggest + 1).ceilToDouble());
  }

  static String hoursText(double hours) {
    final int minutes = (hours * 60).round();
    return "${minutes ~/ 60}h ${minutes % 60}m";
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Caffeine vs Sleep",
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              subtitle,
              style: TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
          ),

          const SizedBox(height: 14),

          ChartSummary(stats: stats, message: message),

          const SizedBox(height: 20),

          _PanelTitle(color: _gold, text: caffeineTitle),
          SizedBox(
            height: 120,
            child: _bars(
              values: caffeineMg,
              color: _gold,
              maxY: caffeineAxisMax(caffeineMg),
              axisLabel: (v) => "${v.round()}",
              tooltip: (i, v) => "${tooltipLabels[i]}\n${v.round()} mg",
              showBottomLabels: false,
            ),
          ),

          const SizedBox(height: 14),

          _PanelTitle(color: AppColors.sleep, text: sleepTitle),
          SizedBox(
            height: 140,
            child: _bars(
              values: sleepHours,
              color: AppColors.sleep,
              maxY: sleepAxisMax(sleepHours, sleepGoalHours),
              axisLabel: (v) => "${v.round()}h",
              tooltip: (i, v) => "${tooltipLabels[i]} night\n${hoursText(v)}",
              showBottomLabels: true,
              goal: sleepGoalHours,
            ),
          ),

          const SizedBox(height: 12),

          Text(
            footnote,
            style: TextStyle(color: _muted, fontSize: 12, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _bars({
    required List<double?> values,
    required Color color,
    required double maxY,
    required String Function(double) axisLabel,
    required String Function(int, double) tooltip,
    required bool showBottomLabels,
    double? goal,
  }) {
    final double barWidth = values.length <= 7 ? 16 : 10;

    return BarChart(
      BarChartData(
        minY: 0,
        maxY: maxY,
        alignment: BarChartAlignment.spaceAround,
        borderData: FlBorderData(
          show: true,
          border: Border(bottom: BorderSide(color: AppColors.faint(.15))),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: maxY / 2,
          getDrawingHorizontalLine: (value) => FlLine(
            color: AppColors.faint(.07),
            strokeWidth: 1,
            dashArray: [5, 5],
          ),
        ),

        // Sleep goal as a dashed line
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            if (goal != null)
              HorizontalLine(
                y: goal,
                color: AppColors.textMuted,
                strokeWidth: 1,
                dashArray: [5, 4],
                label: HorizontalLineLabel(
                  show: true,
                  alignment: Alignment.topRight,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                  ),
                  labelResolver: (_) => "Goal ${hoursText(goal)}",
                ),
              ),
          ],
        ),

        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: maxY / 2,
              reservedSize: 34,
              getTitlesWidget: (value, meta) => Text(
                axisLabel(value),
                style: TextStyle(color: _muted, fontSize: 10),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: showBottomLabels,
              reservedSize: 24,
              getTitlesWidget: (value, meta) {
                final int i = value.round();
                if (i < 0 || i >= xLabels.length) {
                  return const SizedBox.shrink();
                }
                return SideTitleWidget(
                  meta: meta,
                  space: 6,
                  child: Text(
                    xLabels[i],
                    style: TextStyle(color: AppColors.textMuted, fontSize: 11),
                  ),
                );
              },
            ),
          ),
        ),

        // Tap a bar: "Tue 15 Dec · 210 mg"
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => AppColors.cardRaised,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final double? v = values[group.x];
              if (v == null) return null;
              return BarTooltipItem(
                tooltip(group.x, v),
                TextStyle(color: AppColors.textPrimary, fontSize: 12),
              );
            },
          ),
        ),

        barGroups: [
          for (int i = 0; i < values.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  // no data = no bar (not a 0 bar)
                  toY: math.min(values[i] ?? 0, maxY),
                  color: values[i] == null ? Colors.transparent : color,
                  width: barWidth,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(4),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _PanelTitle extends StatelessWidget {
  final Color color;
  final String text;

  const _PanelTitle({required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
