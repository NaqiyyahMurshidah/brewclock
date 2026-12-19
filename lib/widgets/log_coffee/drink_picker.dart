import 'package:flutter/material.dart';

import '../../services/caffeine/caffeine_calculator.dart';
import '../../theme/app_colors.dart';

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

  static const double _gap = 10;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (usual.isNotEmpty) ...[
          const _GroupLabel(text: "Your usual", icon: Icons.history_rounded),
          _grid(context, usual),
          const SizedBox(height: 22),
        ],
        for (final group in CaffeineCalculator.cafeDrinkGroups.entries) ...[
          _GroupLabel(text: group.key),
          _grid(context, group.value),
          const SizedBox(height: 22),
        ],
        _OtherButton(
          selected: selected == CaffeineCalculator.customDrink,
          onTap: () => onTap(CaffeineCalculator.customDrink),
        ),
      ],
    );
  }

  // Two tiles per row. Both tiles in a row get the same height (the taller
  // one's), so rows line up even when a long name wraps.
  Widget _grid(BuildContext context, List<String> names) {
    return Column(
      children: [
        for (int i = 0; i < names.length; i += 2) ...[
          if (i > 0) const SizedBox(height: _gap),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _tile(names[i])),
                const SizedBox(width: _gap),
                Expanded(
                  child: i + 1 < names.length
                      ? _tile(names[i + 1])
                      : const SizedBox(),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _tile(String name) {
    final CafeDrink? data = CaffeineCalculator.cafeDrink(name);
    return DrinkTile(
      name: name,
      mg: data == null ? null : data.mgPerUnit * data.defaultQuantity,
      selected: selected == name,
      onTap: () => onTap(name),
    );
  }
}

class _GroupLabel extends StatelessWidget {
  final String text;
  final IconData? icon;

  const _GroupLabel({required this.text, this.icon});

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

/// One drink: name (up to 2 lines) and its caffeine.
class DrinkTile extends StatelessWidget {
  final String name;
  final int? mg;
  final bool selected;
  final VoidCallback onTap;

  const DrinkTile({
    super.key,
    required this.name,
    required this.mg,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color text = selected ? AppColors.onAccent : AppColors.textPrimary;
    final Color subtext = selected ? AppColors.onAccent : AppColors.textMuted;

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.accent : AppColors.card,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: text,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                        ),
                      ),
                      if (mg != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          "$mg mg",
                          maxLines: 1,
                          style: TextStyle(color: subtext, fontSize: 13),
                        ),
                      ],
                    ],
                  ),
                ),
                if (selected)
                  Icon(Icons.check_circle_rounded, size: 18, color: text),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Other": a full-width button, so it doesn't look like a coffee option.
class _OtherButton extends StatelessWidget {
  final bool selected;
  final VoidCallback onTap;

  const _OtherButton({required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final Color main = selected ? AppColors.onAccent : AppColors.accent;

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.accent : Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected ? AppColors.accent : AppColors.outline,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  selected ? Icons.check_circle_rounded : Icons.add_rounded,
                  color: main,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Another drink",
                        style: TextStyle(
                          color: selected
                              ? AppColors.onAccent
                              : AppColors.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        "Not on the list? Enter its caffeine yourself",
                        style: TextStyle(
                          color: selected
                              ? AppColors.onAccent
                              : AppColors.textMuted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
