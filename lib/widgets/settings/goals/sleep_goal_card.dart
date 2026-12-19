import 'package:flutter/material.dart';
import 'package:brewclock/theme/app_colors.dart';

class SleepGoalCard extends StatelessWidget {
  final int sleepGoal;
  final ValueChanged<int> onChanged;

  const SleepGoalCard({
    super.key,
    required this.sleepGoal,
    required this.onChanged,
  });

  static Color get _cardColor => AppColors.card;
  static Color get _accentColor => AppColors.accent;
  static Color get _secondaryText => AppColors.textMuted;

  @override
  Widget build(BuildContext context) {
    const List<int> options = [6, 7, 8, 9];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const _SleepIcon(),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sleep Goal',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Target sleep duration',
                      style: TextStyle(color: _secondaryText, fontSize: 13),
                    ),
                  ],
                ),
              ),
              _SleepValuePill(text: '$sleepGoal hours'),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: options.map((hours) {
              final bool selected = sleepGoal == hours;

              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: hours == options.last ? 0 : 8,
                  ),
                  child: InkWell(
                    onTap: () => onChanged(hours),
                    borderRadius: BorderRadius.circular(14),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      height: 46,
                      decoration: BoxDecoration(
                        color: selected ? _accentColor : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: Text(
                          '${hours}h',
                          style: TextStyle(
                            color: selected
                                ? AppColors.onAccent
                                : _secondaryText,
                            fontSize: 15,
                            fontWeight: selected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _SleepIcon extends StatelessWidget {
  const _SleepIcon();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(shape: BoxShape.circle),
      child: Icon(Icons.bed_outlined, color: SleepGoalCard._accentColor),
    );
  }
}

class _SleepValuePill extends StatelessWidget {
  final String text;

  const _SleepValuePill({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.cardRaised,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
