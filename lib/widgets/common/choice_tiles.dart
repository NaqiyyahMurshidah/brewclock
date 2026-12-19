import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

// Shared choice tiles for the Log Coffee screens (cafe and home), so both
// look and behave the same:
//   - ChoiceTileGrid: two even tiles per row
//   - ChoiceTile: a name (up to 2 lines) with a small detail underneath
//   - OtherChoiceButton: the full-width "not on the list" button

/// Two tiles per row. Both tiles in a row get the same height (the taller
/// one's), so rows line up even when a long name wraps.
class ChoiceTileGrid extends StatelessWidget {
  final List<String> names;
  final String? selected;
  final ValueChanged<String> onTap;

  /// Small text under each name, e.g. "63 mg". Null shows nothing.
  final String? Function(String name)? detail;

  /// Optional display text for a name (defaults to the name itself).
  final String Function(String name)? label;

  const ChoiceTileGrid({
    super.key,
    required this.names,
    required this.selected,
    required this.onTap,
    this.detail,
    this.label,
  });

  static const double gap = 10;

  @override
  Widget build(BuildContext context) {
    Widget tile(String name) => ChoiceTile(
      name: label?.call(name) ?? name,
      detail: detail?.call(name),
      selected: selected == name,
      onTap: () => onTap(name),
    );

    return Column(
      children: [
        for (int i = 0; i < names.length; i += 2) ...[
          if (i > 0) const SizedBox(height: gap),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: tile(names[i])),
                const SizedBox(width: gap),
                Expanded(
                  child: i + 1 < names.length
                      ? tile(names[i + 1])
                      : const SizedBox(),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// One choice: name (up to 2 lines) and a small detail line.
class ChoiceTile extends StatelessWidget {
  final String name;
  final String? detail;
  final bool selected;
  final VoidCallback onTap;

  const ChoiceTile({
    super.key,
    required this.name,
    required this.selected,
    required this.onTap,
    this.detail,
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
                      if (detail != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          detail!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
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

/// "Other": a full-width outlined button, so it doesn't look like one of
/// the listed choices.
class OtherChoiceButton extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const OtherChoiceButton({
    super.key,
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle = "Not on the list? Enter its caffeine yourself",
  });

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
                        title,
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
                        subtitle,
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
