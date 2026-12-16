import 'package:flutter/material.dart';
import 'package:brewclock/theme/app_colors.dart';

class SleepScoreCard extends StatelessWidget {
  final int score;
  final String quality;
  final String bedtime;
  final String wakeTime;
  final String duration;
  final bool isExpanded;
  final double stars; // 0 - 5, in half stars
  final String? predictedSleep; // e.g. "6h 57m" from the ML model

  // What the bedtime / wake / duration row shows, e.g. "LAST NIGHT · LOGGED"
  // or "TONIGHT · PREDICTED", plus an optional hint under it.
  final String? detailsLabel;
  final String? detailsHint;
  final bool detailsPredicted; // true = gold values (from the model)

  const SleepScoreCard({
    super.key,
    required this.score,
    required this.quality,
    required this.bedtime,
    required this.wakeTime,
    required this.duration,
    required this.stars,
    this.predictedSleep,
    this.detailsLabel,
    this.detailsHint,
    this.detailsPredicted = false,
    this.isExpanded = false,
  });

  // full star, half star or empty star for each of the 5 positions
  IconData _starIcon(int position) {
    if (stars >= position + 1) return Icons.star;
    if (stars >= position + 0.5) return Icons.star_half;
    return Icons.star_border;
  }

  @override
  Widget build(BuildContext context) {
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
          //title
          Text(
            "Quality Score",
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 5),

          // score + icon
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // shrinks a little on very small phones
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "$score",
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 30,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(width: 6),

                          Padding(
                            padding: EdgeInsets.only(bottom: 10),
                            child: Text(
                              "/100",
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 26,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: AppColors.card,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(Icons.bed, color: AppColors.accent, size: 32),
              ),
            ],
          ),

          //expanded mode
          if (isExpanded) ...[
            //star
            const SizedBox(height: 8),

            Row(
              children: [
                for (int i = 0; i < 5; i++)
                  Icon(_starIcon(i), color: AppColors.accent, size: 24),
              ],
            ),

            const SizedBox(height: 10),

            Text(
              quality,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 18),
            ),

            if (predictedSleep != null) ...[
              const SizedBox(height: 4),
              Text(
                "Predicted sleep: $predictedSleep",
                style: TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),
            ],

            const SizedBox(height: 24),

            if (detailsLabel != null) ...[
              Text(
                detailsLabel!,
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
            ],

            Row(
              children: [
                Expanded(
                  child: _InfoBox(
                    title: "BEDTIME",
                    value: bedtime,
                    predicted: detailsPredicted,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _InfoBox(
                    title: "WAKE",
                    value: wakeTime,
                    predicted: detailsPredicted,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _InfoBox(
                    title: "DURATION",
                    value: duration,
                    predicted: detailsPredicted,
                  ),
                ),
              ],
            ),

            if (detailsHint != null)
              Text(
                detailsHint!,
                style: TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
          ],
        ],
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  final String title;
  final String value;
  final bool predicted; // gold = from the model, white = logged

  const _InfoBox({
    required this.title,
    required this.value,
    this.predicted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 82,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
      ),

      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            style: TextStyle(color: AppColors.textMuted, fontSize: 11),
          ),

          const SizedBox(height: 6),

          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              predicted ? "~$value" : value,
              maxLines: 1,
              style: TextStyle(
                color: predicted ? AppColors.accent : AppColors.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
