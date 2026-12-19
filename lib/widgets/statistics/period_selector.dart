import 'package:flutter/material.dart';
import 'package:brewclock/theme/app_colors.dart';

enum StatsPeriod { today, week, month }

class PeriodSelector extends StatelessWidget {
  final StatsPeriod selectedPeriod; //tells the widget which button is ctive
  final ValueChanged<StatsPeriod>
  onChanged; //tells the page user tapped another button

  const PeriodSelector({
    super.key,
    required this.selectedPeriod,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Row(
          children: [
            Expanded(
              child: _buildButton(title: "Today", period: StatsPeriod.today),
            ),

            Expanded(
              child: _buildButton(title: "Weekly", period: StatsPeriod.week),
            ),

            Expanded(
              child: _buildButton(title: "Monthly", period: StatsPeriod.month),
            ),
          ],
        ),
      ),
    );
  }

  //builbutton method
  Widget _buildButton({required String title, required StatsPeriod period}) {
    final bool selected = period == selectedPeriod;

    return GestureDetector(
      onTap: () => onChanged(period),

      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Center(
          child: Text(
            title,
            style: TextStyle(
              color: selected ? AppColors.onAccent : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
