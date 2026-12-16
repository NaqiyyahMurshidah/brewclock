import 'package:flutter/material.dart';
import 'package:brewclock/theme/app_colors.dart';

class PreferredBedtimeCard extends StatelessWidget {
  final TimeOfDay bedtime;
  final VoidCallback onTap;

  const PreferredBedtimeCard({
    super.key,
    required this.bedtime,
    required this.onTap,
  });

  static Color get _cardColor => AppColors.card;
  static Color get _accentColor => AppColors.accent;
  static Color get _secondaryText => AppColors.textMuted;

  String _formatTime(TimeOfDay time) {
    final int hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;

    final String minute = time.minute.toString().padLeft(2, '0');

    final String period = time.period == DayPeriod.am ? 'AM' : 'PM';

    return '$hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _cardColor,
            borderRadius: BorderRadius.circular(22),
            // border: Border.all(color: _accentColor.withValues(alpha: 0.22)),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  // border: Border.all(
                  //   color: _accentColor.withValues(alpha: 0.35),
                  // ),
                ),
                child: Icon(Icons.nightlight_round, color: _accentColor),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Preferred Bedtime',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Your target bedtime',
                      style: TextStyle(color: _secondaryText, fontSize: 13),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: AppColors.cardRaised,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _formatTime(bedtime),
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 5),
              Icon(Icons.chevron_right, color: _accentColor),
            ],
          ),
        ),
      ),
    );
  }
}
