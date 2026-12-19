import 'package:flutter/material.dart';

import '../../services/caffeine/caffeine_calculator.dart';
import '../../theme/app_colors.dart';
import '../common/choice_tiles.dart';

/// Drink choices on the Log Coffee screen:
///   - "Your usual": the drinks this person logs most
///   - the rest in small labelled groups (Espresso, Milk coffee, ...)
///   - "Other" as a full-width button at the end
/// Every tile is the same height, so rows always line up.
class DrinkPicker extends StatelessWidget {
  final String? selected;
  final ValueChanged<String> onTap;
  final List<String> usual;

  const DrinkPicker({
    super.key,
    required this.selected,
    required this.onTap,
    this.usual = const [],
  });

  Widget _grid(List<String> names) => ChoiceTileGrid(
    names: names,
    selected: selected,
    onTap: onTap,
    detail: (name) {
      final CafeDrink? data = CaffeineCalculator.cafeDrink(name);
      return data == null
          ? null
          : "${data.mgPerUnit * data.defaultQuantity} mg";
    },
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (usual.isNotEmpty) ...[
          const GroupLabel(text: "Your usual", icon: Icons.history_rounded),
          _grid(usual),
          const SizedBox(height: 22),
        ],
        for (final group in CaffeineCalculator.cafeDrinkGroups.entries) ...[
          GroupLabel(text: group.key),
          _grid(group.value),
          const SizedBox(height: 22),
        ],
        OtherChoiceButton(
          title: "Another drink",
          selected: selected == CaffeineCalculator.customDrink,
          onTap: () => onTap(CaffeineCalculator.customDrink),
        ),
      ],
    );
  }
}

/// A small heading above a group of tiles, e.g. "ESPRESSO".
class GroupLabel extends StatelessWidget {
  final String text;
  final IconData? icon;

  const GroupLabel({super.key, required this.text, this.icon});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 10),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: AppColors.accent),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              text.toUpperCase(),
              style: TextStyle(
                color: icon != null ? AppColors.accent : AppColors.textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
