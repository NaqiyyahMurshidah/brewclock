import 'package:flutter/material.dart';

import '../../models/coffee_log.dart';
import '../../services/statistics_service.dart';
import 'chart_summary.dart';

/// "Your coffee": how much you drink per day and your top drinks
/// for the selected period.
class TopDrinkCard extends StatelessWidget {
  final List<CaffeineLog> logs; // already filtered to the period
  final String periodLabel; // "Today", "This week", "This month"
  final bool isToday;

  /// How many drinks to rank.
  final int maxDrinks;

  const TopDrinkCard({
    super.key,
    required this.logs,
    required this.periodLabel,
    this.isToday = false,
    this.maxDrinks = 3,
  });

  static const Color _card = Color(0xFF30261F);
  static const Color _box = Color(0xFF3A291F);
  static const Color _gold = Color(0xFFD8B17B);
  static const Color _muted = Color(0xFFB8A99C);
  static const Color _track = Color(0xFF4A3A2F);

  @override
  Widget build(BuildContext context) {
    final List<DrinkStat> drinks = StatisticsService.drinkBreakdown(logs);
    final int totalMg = logs.fold(0, (sum, log) => sum + log.caffeineMg);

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
          const Text(
            "Your coffee",
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              periodLabel,
              style: const TextStyle(color: Colors.white54, fontSize: 13),
            ),
          ),

          const SizedBox(height: 14),

          if (logs.isEmpty)
            _emptyState()
          else ...[
            _stats(totalMg),

            const SizedBox(height: 18),

            const Text(
              "TOP DRINKS",
              style: TextStyle(
                color: _muted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),

            for (int i = 0; i < drinks.length && i < maxDrinks; i++)
              _DrinkRow(
                rank: i + 1,
                drink: drinks[i],
                // bar length compared with the most-drunk drink
                fraction: drinks[i].count / drinks.first.count,
                share: drinks[i].count / logs.length,
              ),

            if (drinks.length > maxDrinks)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  "+ ${drinks.length - maxDrinks} more "
                  "${drinks.length - maxDrinks == 1 ? 'drink' : 'drinks'}",
                  style: const TextStyle(color: _muted, fontSize: 12),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _stats(int totalMg) {
    final int perDay = StatisticsService.averagePerDay(logs).round();
    final int perDrink = (totalMg / logs.length).round();

    // Same boxes as the chart cards
    return ChartSummaryStats(
      stats: [
        ChartStat(isToday ? "TODAY" : "PER DAY", "$perDay mg"),
        ChartStat("DRINKS", "${logs.length}"),
        ChartStat("PER DRINK", "$perDrink mg"),
      ],
    );
  }

  Widget _emptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        color: _box,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          const Icon(Icons.local_cafe_outlined, color: _gold, size: 32),
          const SizedBox(height: 10),
          Text(
            isToday
                ? "No coffee logged today yet"
                : "No coffee logged in this period",
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            "Log a drink from Home to see your favourites here.",
            textAlign: TextAlign.center,
            style: TextStyle(color: _muted, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _DrinkRow extends StatelessWidget {
  final int rank;
  final DrinkStat drink;
  final double fraction; // 0–1, bar length
  final double share; // 0–1, share of all drinks

  const _DrinkRow({
    required this.rank,
    required this.drink,
    required this.fraction,
    required this.share,
  });

  @override
  Widget build(BuildContext context) {
    final bool top = rank == 1;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          // Cafe cup or home coffee icon, gold for the favourite
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: top
                  ? TopDrinkCard._gold.withValues(alpha: .18)
                  : TopDrinkCard._box,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              drink.fromCafe ? Icons.local_cafe : Icons.coffee_maker_outlined,
              color: top ? TopDrinkCard._gold : TopDrinkCard._muted,
              size: 22,
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        drink.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: top ? FontWeight.bold : FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "${(share * 100).round()}%",
                      style: TextStyle(
                        color: top ? TopDrinkCard._gold : TopDrinkCard._muted,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  "${drink.count}× · ~${drink.averageMg} mg each",
                  style: const TextStyle(
                    color: TopDrinkCard._muted,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: fraction.clamp(0, 1),
                    minHeight: 6,
                    backgroundColor: TopDrinkCard._track,
                    valueColor: AlwaysStoppedAnimation(
                      top
                          ? TopDrinkCard._gold
                          : TopDrinkCard._gold.withValues(alpha: .55),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
