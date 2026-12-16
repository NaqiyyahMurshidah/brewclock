import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:brewclock/theme/app_colors.dart';

/// A shaded stretch on the x-axis (e.g. sleep on the Today chart).
/// [planned] = tonight's bedtime (lighter), not a logged sleep.
class ChartBand {
  final double startX;
  final double endX;
  final bool planned;

  const ChartBand({
    required this.startX,
    required this.endX,
    this.planned = false,
  });
}

/// "Caffeine vs Sleep".
/// - Today: caffeine in the body by clock time, sleep shown as shaded bands.
/// - Weekly: caffeine and sleep per day (Mon–Sun).
/// - Monthly: average caffeine per day and average sleep per month (Jan–Dec).
class CaffSleepChartCard extends StatelessWidget {
  /// One value per point on the x-axis. Null = no data, drawn as a gap.
  final List<double?> caffeineMg;

  /// Hours slept per point (right axis). Null = no sleep line (Today).
  final List<double?>? sleepHours;

  /// Label under each point ("M", "6AM", "Jan"...). "" = no label.
  final List<String> xLabels;

  /// e.g. "Today", "This week", "This year"
  final String? subtitle;

  /// Caffeine after this index is a forecast, drawn dashed (Today).
  final int? caffeineForecastFrom;

  /// Shaded sleep (Today).
  final List<ChartBand> bands;

  /// Draws a "Now" line at this x (Today).
  final double? nowX;

  /// Space between vertical grid lines, in points.
  final double gridEvery;

  final String caffeineLabel;

  /// Key numbers + one sentence above the chart (see ChartSummary).
  final Widget? summary;

  const CaffSleepChartCard({
    super.key,
    required this.caffeineMg,
    required this.xLabels,
    this.sleepHours,
    this.subtitle,
    this.caffeineForecastFrom,
    this.bands = const [],
    this.nowX,
    this.gridEvery = 1,
    this.caffeineLabel = "Caffeine (mg)",
    this.summary,
  });

  static Color get _gold => AppColors.accent;

  /// Right axis goes 0–12 hours.
  static const double maxSleepHours = 12;

  /// Top of the left axis: at least 200 mg, rounded up to the next 100
  /// above the biggest value (so a 420 mg day gives 500).
  static double caffeineAxisMax(List<double?> values) {
    final double biggest = values.whereType<double>().fold(0.0, math.max);
    return math.max(200, ((biggest * 1.1) / 100).ceil() * 100).toDouble();
  }

  bool get _hasSleepLine => sleepHours != null;

  @override
  Widget build(BuildContext context) {
    final bool noData =
        caffeineMg.whereType<double>().every((v) => v < 0.5) &&
        (sleepHours?.whereType<double>().isEmpty ?? true) &&
        bands.every((b) => b.planned);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.card,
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

          if (subtitle != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                subtitle!,
                style: TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),
            ),

          if (summary != null) ...[
            const SizedBox(height: 14),
            summary!,
            const SizedBox(height: 6),
          ],

          const SizedBox(height: 14),

          //CHART
          SizedBox(height: 220, child: LineChart(_chartData())),

          if (noData)
            Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                "No coffee or sleep logged in this period yet.",
                style: TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
            ),

          const SizedBox(height: 15),

          //chart labels
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 20,
            runSpacing: 6,
            children: [
              _ChartLegend(color: _gold, label: caffeineLabel),
              if (_hasSleepLine)
                _ChartLegend(color: AppColors.sleep, label: "Sleep (hours)"),
              if (bands.any((b) => !b.planned))
                const _BandLegend(alpha: .35, label: "Sleep"),
              if (bands.any((b) => b.planned))
                const _BandLegend(alpha: .15, label: "Planned bedtime"),
            ],
          ),
        ],
      ),
    );
  }

  LineChartData _chartData() {
    final double topY = caffeineAxisMax(caffeineMg);

    List<FlSpot> spots(
      List<double?> values,
      double Function(double) toY, {
      bool Function(int)? include,
    }) => [
      for (int i = 0; i < values.length; i++)
        values[i] == null || (include != null && !include(i))
            ? FlSpot.nullSpot
            : FlSpot(i.toDouble(), toY(values[i]!)),
    ];

    FlDotData dots(Color color) => FlDotData(
      // dots help on short charts; on Today's 49 points they'd be clutter
      show: xLabels.length <= 31,
      getDotPainter: (spot, percent, bar, index) =>
          FlDotCirclePainter(radius: 3, color: color, strokeWidth: 0),
    );

    LineChartBarData line(
      List<FlSpot> points,
      Color color, {
      bool dashed = false,
    }) => LineChartBarData(
      spots: points,
      isCurved: true,
      preventCurveOverShooting: true,
      color: dashed ? color.withValues(alpha: .6) : color,
      barWidth: 3,
      isStrokeCapRound: true,
      dashArray: dashed ? [6, 5] : null,
      dotData: dashed ? const FlDotData(show: false) : dots(color),
      belowBarData: BarAreaData(show: false),
    );

    final int? from = caffeineForecastFrom;
    final List<LineChartBarData> bars = [
      line(
        spots(
          caffeineMg,
          (mg) => mg,
          include: (i) => from == null || i <= from,
        ),
        _gold,
      ),
      if (from != null)
        line(
          spots(caffeineMg, (mg) => mg, include: (i) => i >= from),
          _gold,
          dashed: true,
        ),
      if (_hasSleepLine)
        line(
          // Sleep hours drawn on the caffeine scale: 12 h = top of the chart
          spots(
            sleepHours!,
            (hours) => math.min(hours, maxSleepHours) / maxSleepHours * topY,
          ),
          AppColors.sleep,
        ),
    ];

    return LineChartData(
      minY: 0,
      maxY: topY,
      minX: 0,
      maxX: (xLabels.length - 1).toDouble(),

      borderData: FlBorderData(
        show: true,
        border: Border(
          left: BorderSide(color: _gold, width: 2),
          right: _hasSleepLine
              ? BorderSide(color: AppColors.sleep, width: 2)
              : BorderSide.none,
          bottom: BorderSide(color: _gold, width: 2),
          top: BorderSide.none,
        ),
      ),

      clipData: const FlClipData.all(),

      rangeAnnotations: RangeAnnotations(
        verticalRangeAnnotations: [
          for (final band in bands)
            VerticalRangeAnnotation(
              x1: band.startX,
              x2: band.endX,
              color: AppColors.sleep.withValues(
                alpha: band.planned ? .10 : .22,
              ),
            ),
        ],
      ),

      extraLinesData: ExtraLinesData(
        verticalLines: [
          if (nowX != null)
            VerticalLine(
              x: nowX!,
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
        ],
      ),

      gridData: FlGridData(
        show: true,
        drawVerticalLine: true,
        drawHorizontalLine: true,
        horizontalInterval: topY / 4,
        verticalInterval: gridEvery,
        getDrawingHorizontalLine: (value) => FlLine(
          color: AppColors.faint(.08),
          strokeWidth: 1,
          dashArray: [5, 5],
        ),
        getDrawingVerticalLine: (value) => FlLine(
          color: AppColors.faint(.05),
          strokeWidth: 1,
          dashArray: [5, 5],
        ),
      ),

      titlesData: FlTitlesData(
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),

        // Right axis: hours of sleep (0, 3, 6, 9, 12)
        rightTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: _hasSleepLine,
            interval: topY / 4,
            reservedSize: 30,
            getTitlesWidget: (value, meta) => Text(
              "${(value / topY * maxSleepHours).round()}h",
              style: TextStyle(color: AppColors.sleep, fontSize: 10),
            ),
          ),
        ),

        // Left axis: caffeine in mg
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: topY / 4,
            reservedSize: 34,
            getTitlesWidget: (value, meta) => Text(
              value.round().toString(),
              style: TextStyle(color: _gold, fontSize: 10),
            ),
          ),
        ),

        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: 1,
            reservedSize: 30,
            getTitlesWidget: (value, meta) {
              final int index = value.round();
              if (index < 0 ||
                  index >= xLabels.length ||
                  value != index.toDouble() ||
                  xLabels[index].isEmpty) {
                return const SizedBox.shrink();
              }
              return SideTitleWidget(
                meta: meta,
                space: 8,
                fitInside: SideTitleFitInsideData.fromTitleMeta(meta),
                child: Text(
                  xLabels[index],
                  style: TextStyle(color: AppColors.textMuted, fontSize: 10),
                ),
              );
            },
          ),
        ),
      ),

      lineBarsData: bars,
    );
  }
}

class _BandLegend extends StatelessWidget {
  final double alpha;
  final String label;

  const _BandLegend({required this.alpha, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 12,
          decoration: BoxDecoration(
            color: AppColors.sleep.withValues(alpha: alpha),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 7),
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              color: AppColors.sleep,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _ChartLegend extends StatelessWidget {
  final Color color;
  final String label;

  const _ChartLegend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 28,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(height: 3, color: color),
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: AppColors.card,
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: 3),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(width: 7),

        Flexible(
          child: Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
