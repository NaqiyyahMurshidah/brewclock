import 'package:flutter/material.dart';
import 'package:brewclock/theme/app_colors.dart';

class SelectionCard extends StatelessWidget {
  final String? label;
  final int? value;
  final String? unit;
  final bool selected;
  final VoidCallback onTap;

  const SelectionCard({
    super.key,
    this.label,
    this.value,
    this.unit,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),

      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        splashColor: AppColors.faint(.24),
        highlightColor: AppColors.faint(.10),
        onTap: onTap,

        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(10),

          decoration: BoxDecoration(
            color: selected ? AppColors.accent : AppColors.cardRaised,
            borderRadius: BorderRadius.circular(20),

            border: Border.all(
              color: selected ? AppColors.accent : Colors.transparent,
              width: 2,
            ),
          ),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "$label",
                style: TextStyle(
                  color: selected ? AppColors.onAccent : AppColors.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),

              //only show if value exist
              if (value != null) ...[
                // const SizedBox(height: 2),
                Row(
                  children: [
                    Text(
                      "$value ",
                      style: TextStyle(
                        color: selected
                            ? AppColors.onAccent
                            : AppColors.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Text(
                      "$unit",
                      style: TextStyle(
                        color: selected
                            ? AppColors.onAccent
                            : AppColors.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
