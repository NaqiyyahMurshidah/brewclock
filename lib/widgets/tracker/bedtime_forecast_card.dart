import 'package:flutter/material.dart';
import 'package:brewclock/theme/app_colors.dart';

class BedtimeForecastCard extends StatelessWidget {
  final int caffeineLeft; //caffeine amount left in the body
  final String bedTime;
  final String? predictedSleep; // e.g. "6h 57m" from the ML model

  const BedtimeForecastCard({
    super.key,
    required this.caffeineLeft,
    required this.bedTime,
    this.predictedSleep,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Bedtime Forecast",
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                "$caffeineLeft mg",
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 34,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                "still active at $bedTime",
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (predictedSleep != null) ...[
                const SizedBox(height: 6),
                Text(
                  "Predicted sleep: $predictedSleep",
                  style: TextStyle(
                    color: AppColors.accent,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ],
          ),

          // icon
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: AppColors.cardRaised,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.bed, color: AppColors.accent, size: 34),
          ),
        ],
      ),
    );
  }
}
