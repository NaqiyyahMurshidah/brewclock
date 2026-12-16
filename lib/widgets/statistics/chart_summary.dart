import 'package:flutter/material.dart';

/// One number at the top of a chart card, e.g. "AVG CAFFEINE · 180 mg/day".
class ChartStat {
  final String title;
  final String value;
  final Color color;

  const ChartStat(this.title, this.value, {this.color = Colors.white});
}

/// The key numbers and one plain sentence above a chart, so the user gets
/// the point before reading the chart itself.
class ChartSummary extends StatelessWidget {
  final List<ChartStat> stats;
  final String message;
  final IconData icon;
  final Color iconColor;

  const ChartSummary({
    super.key,
    required this.stats,
    required this.message,
    this.icon = Icons.lightbulb_outline,
    this.iconColor = const Color(0xFFD8B17B),
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ChartSummaryStats(stats: stats),

        const SizedBox(height: 12),

        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: iconColor, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// A row of number boxes, e.g. "PER DAY 180 mg | DRINKS 12".
class ChartSummaryStats extends StatelessWidget {
  final List<ChartStat> stats;

  const ChartSummaryStats({super.key, required this.stats});

  static const Color _box = Color(0xFF3A291F);
  static const Color _muted = Color(0xFFB8A99C);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (int i = 0; i < stats.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: _box,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    stats[i].title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _muted, fontSize: 11),
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      stats[i].value,
                      maxLines: 1,
                      style: TextStyle(
                        color: stats[i].color,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
