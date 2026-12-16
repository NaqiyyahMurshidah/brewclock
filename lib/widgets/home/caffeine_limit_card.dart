import 'package:flutter/material.dart';
import 'package:brewclock/theme/app_colors.dart';

class CaffeineLimitCard extends StatelessWidget {
  final int caffeine; //caffeine amount in the body
  final int limit; //limit input from user

  const CaffeineLimitCard({
    super.key,
    required this.caffeine,
    required this.limit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Caffeine Limit",
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  "${caffeine.toInt()}/${limit.toInt()} mg",
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 14),

            LinearProgressIndicator(
              value: (caffeine / limit).clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: AppColors.border,
              valueColor: AlwaysStoppedAnimation(AppColors.accent),
              borderRadius: BorderRadius.circular(20),
            ),

            const SizedBox(height: 14),

            Text(
              "Reminder: Stop caffeine 8h before bedtime for best sleep.",
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
