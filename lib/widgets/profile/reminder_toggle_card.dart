import 'package:flutter/material.dart';
import 'package:brewclock/theme/app_colors.dart';

/// A reminder row on the Notifications screen: icon, title, when it fires,
/// an on/off switch, and extra options shown while it is on.
class ReminderToggleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final Widget? options;

  const ReminderToggleCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.options,
  });

  static Color get cardColor => AppColors.card;
  static Color get accentColor => AppColors.accent;
  static Color get secondaryText => AppColors.textMuted;
  static Color get backgroundColor => AppColors.background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 12, 16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: accentColor, size: 28),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(color: secondaryText, fontSize: 13),
                    ),
                  ],
                ),
              ),
              Switch(
                value: value,
                onChanged: onChanged,
                activeThumbColor: backgroundColor,
                activeTrackColor: accentColor,
                inactiveThumbColor: secondaryText,
                inactiveTrackColor: backgroundColor,
              ),
            ],
          ),
          if (value && options != null) ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.only(left: 42, right: 6),
              child: options!,
            ),
          ],
        ],
      ),
    );
  }
}

/// Gold choice chips, e.g. "15 min / 30 min / 1 hr".
class ReminderChoiceChips<T> extends StatelessWidget {
  final List<T> options;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onSelected;

  const ReminderChoiceChips({
    super.key,
    required this.options,
    required this.selected,
    required this.label,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final option in options)
          ChoiceChip(
            label: Text(label(option)),
            selected: option == selected,
            onSelected: (_) => onSelected(option),
            showCheckmark: false,
            selectedColor: ReminderToggleCard.accentColor,
            backgroundColor: ReminderToggleCard.backgroundColor,
            side: BorderSide.none,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            labelStyle: TextStyle(
              color: option == selected
                  ? ReminderToggleCard.backgroundColor
                  : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
      ],
    );
  }
}
