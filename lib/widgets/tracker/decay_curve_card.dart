import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../services/caffeine/caffeine_curve.dart';
import 'package:brewclock/theme/app_colors.dart';

/// "Caffeine in your body": how much caffeine is left over the next hours,
/// and whether it's low enough by bedtime.
class DecayCurveCard extends StatelessWidget {
  final CaffeineCurve curve;

  const DecayCurveCard({super.key, required this.curve});

  static Color get _card => AppColors.card;
  static Color get _box => AppColors.cardRaised;
  static Color get _gold => AppColors.accent;
  static Color get _muted => AppColors.textMuted;
  static Color get _green => AppColors.success;
  static Color get _amber => AppColors.warning;

  /// "3 PM", "11 PM", "12 AM"
  static String shortHour(DateTime time) {
    final int hour12 = time.hour % 12 == 0 ? 12 : time.hour % 12;
    return "$hour12 ${time.hour < 12 ? 'AM' : 'PM'}";
  }

  @override
  Widget build(BuildContext context) {
    String formatTime(DateTime t) => TimeOfDay.fromDateTime(t).format(context);

    final bool goodAtBedtime = curve.sleepFriendlyAtBedtime;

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
            "Caffeine in your body",
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 14),

          // The two numbers that matter
          Row(
            children: [
              Expanded(
                child: _StatBox(
                  title: "NOW",
                  value: "${curve.nowMg.round()} mg",
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatBox(
                  title: "AT BEDTIME · ${formatTime(curve.bedtime)}",
                  value: "${curve.bedtimeMg.round()} mg",
                  color: goodAtBedtime ? _green : _amber,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // One plain sentence
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                goodAtBedtime ? Icons.check_circle_outline : Icons.info_outline,
                color: goodAtBedtime ? _green : _amber,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  curve.summary(formatTime),
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          //CHART
          SizedBox(height: 210, child: LineChart(_chartData(formatTime))),

          const SizedBox(height: 12),

          const Wrap(
            spacing: 16,
            runSpacing: 6,
            children: [
              _Legend(kind: _LegendKind.solid, label: "So far"),
              _Legend(kind: _LegendKind.dashed, label: "If no more coffee"),
              _Legend(kind: _LegendKind.zone, label: "Sleep-friendly"),
              _Legend(kind: _LegendKind.dot, label: "Your drinks"),
            ],
          ),

          const SizedBox(height: 12),

          Text(
            "Caffeine halves about every 5 hours. Under "
            "${CaffeineCurve.sleepFriendlyMg.round()} mg is BrewClock's guide "
            "for easier sleep.",
            style: TextStyle(color: _muted, fontSize: 12, height: 1.4),
          ),
        ],
      ),
    );
  }

  LineChartData _chartData(String Function(DateTime) formatTime) {
    final double topY = curve.axisMax;
    final double nowX = curve.xOf(curve.now);
    final double bedX = curve.xOf(curve.bedtime);

    final List<FlSpot> past = [];
    final List<FlSpot> future = [];
    for (final point in curve.points) {
      final double x = curve.xOf(point.time);
      final spot = FlSpot(x, point.mg);
      if (x <= nowX) past.add(spot);
      if (x >= nowX - CaffeineCurve.stepMinutes / 60) future.add(spot);
    }

    return LineChartData(
      minY: 0,
      maxY: topY,
      minX: 0,
      maxX: curve.xOf(curve.end),

      borderData: FlBorderData(show: false),
      clipData: const FlClipData.all(),

      // Green band = sleep-friendly zone (under 50 mg)
      rangeAnnotations: RangeAnnotations(
        horizontalRangeAnnotations: [
          HorizontalRangeAnnotation(
            y1: 0,
            y2: CaffeineCurve.sleepFriendlyMg,
            color: _green.withValues(alpha: .14),
          ),
        ],
      ),

      extraLinesData: ExtraLinesData(
        verticalLines: [
          VerticalLine(
            x: nowX,
            color: AppColors.textMuted,
            strokeWidth: 1,
            dashArray: [4, 4],
            label: VerticalLineLabel(
              show: true,
              alignment: Alignment.topRight,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 10),
              labelResolver: (_) => "Now",
            ),
          ),
          VerticalLine(
            x: bedX,
            color: AppColors.sleep,
            strokeWidth: 1.5,
            dashArray: [4, 4],
            label: VerticalLineLabel(
              show: true,
              alignment: Alignment.topLeft,
              style: TextStyle(color: AppColors.sleep, fontSize: 10),
              labelResolver: (_) => "Bedtime",
            ),
          ),
        ],
      ),

      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: topY / 4,
        getDrawingHorizontalLine: (value) => FlLine(
          color: AppColors.faint(.08),
          strokeWidth: 1,
          dashArray: [5, 5],
        ),
      ),

      titlesData: FlTitlesData(
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),

        // mg, with numbers
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: topY / 4,
            reservedSize: 34,
            getTitlesWidget: (value, meta) => Text(
              value.round().toString(),
              style: TextStyle(color: _muted, fontSize: 10),
            ),
          ),
        ),

        // a short time every 3 hours: "3 PM", "6 PM"...
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: 3,
            reservedSize: 28,
            getTitlesWidget: (value, meta) {
              // Only every 3 hours. fl_chart also asks for the chart's
              // last value, which would overlap the label before it.
              if (value != value.roundToDouble() || value.round() % 3 != 0) {
                return const SizedBox.shrink();
              }
              final DateTime time = curve.start.add(
                Duration(hours: value.round()),
              );
              return SideTitleWidget(
                meta: meta,
                space: 8,
                fitInside: SideTitleFitInsideData.fromTitleMeta(meta),
                child: Text(
                  shortHour(time),
                  style: TextStyle(color: AppColors.textMuted, fontSize: 10),
                ),
              );
            },
          ),
        ),
      ),

      // Tap the curve: "9:15 PM · 48 mg"
      lineTouchData: LineTouchData(
        touchTooltipData: LineTouchTooltipData(
          getTooltipColor: (_) => _box,
          getTooltipItems: (spots) => [
            for (final spot in spots)
              spot.barIndex == 0 || spot.barIndex == 1
                  ? LineTooltipItem(
                      "${formatTime(curve.start.add(Duration(minutes: (spot.x * 60).round())))}"
                      " · ${spot.y.round()} mg",
                      TextStyle(color: AppColors.textPrimary, fontSize: 12),
                    )
                  : null,
          ],
        ),
      ),

      lineBarsData: [
        // 0: so far (solid, with a soft fill)
        LineChartBarData(
          spots: past,
          isCurved: true,
          preventCurveOverShooting: true,
          color: _gold,
          barWidth: 3,
          dotData: const FlDotData(show: false),
          belowBarData: BarAreaData(
            show: true,
            color: _gold.withValues(alpha: .15),
          ),
        ),
        // 1: forecast (dashed)
        LineChartBarData(
          spots: future,
          isCurved: true,
          preventCurveOverShooting: true,
          color: _gold.withValues(alpha: .7),
          barWidth: 3,
          dashArray: [6, 5],
          dotData: const FlDotData(show: false),
          belowBarData: BarAreaData(
            show: true,
            color: _gold.withValues(alpha: .06),
          ),
        ),
        // 2: a dot for each drink
        LineChartBarData(
          spots: [
            for (final drink in curve.drinks)
              FlSpot(curve.xOf(drink.time), drink.mg),
          ],
          barWidth: 0,
          color: Colors.transparent,
          dotData: FlDotData(
            show: true,
            getDotPainter: (spot, percent, bar, index) => FlDotCirclePainter(
              radius: 5,
              color: _gold,
              strokeWidth: 2,
              strokeColor: _card,
            ),
          ),
        ),
      ],
    );
  }
}

class _StatBox extends StatelessWidget {
  final String title;
  final String value;
  final Color color;

  const _StatBox({
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: DecayCurveCard._box,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: DecayCurveCard._muted, fontSize: 11),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _LegendKind { solid, dashed, zone, dot }

class _Legend extends StatelessWidget {
  final _LegendKind kind;
  final String label;

  const _Legend({required this.kind, required this.label});

  @override
  Widget build(BuildContext context) {
    final Color gold = DecayCurveCard._gold;

    final Widget mark = switch (kind) {
      _LegendKind.solid => Container(width: 18, height: 3, color: gold),
      _LegendKind.dashed => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 6, height: 3, color: gold.withValues(alpha: .7)),
          const SizedBox(width: 3),
          Container(width: 6, height: 3, color: gold.withValues(alpha: .7)),
        ],
      ),
      _LegendKind.zone => Container(
        width: 16,
        height: 12,
        decoration: BoxDecoration(
          color: DecayCurveCard._green.withValues(alpha: .3),
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      _LegendKind.dot => Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: gold, shape: BoxShape.circle),
      ),
    };

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            style: TextStyle(color: DecayCurveCard._muted, fontSize: 12),
          ),
        ),
      ],
    );
  }
}
