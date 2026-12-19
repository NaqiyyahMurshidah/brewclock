// Checks the colour rules written at the top of lib/theme/app_colors.dart.
// If you change a colour and this fails, the message says which pair is
// too close and by how much.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:brewclock/theme/app_colors.dart';

/// WCAG contrast ratio, from 1 (same colour) to 21 (black on white).
double contrast(Color a, Color b) {
  final double la = a.computeLuminance();
  final double lb = b.computeLuminance();
  final double light = la > lb ? la : lb;
  final double dark = la > lb ? lb : la;
  return (light + 0.05) / (dark + 0.05);
}

void main() {
  for (final MapEntry<String, BrewPalette> entry in {
    'Day': AppColors.day,
    'Night': AppColors.night,
  }.entries) {
    final String mode = entry.key;
    final BrewPalette p = entry.value;

    final Map<String, Color> surfaces = {
      'background': p.background,
      'card': p.card,
      'cardRaised': p.cardRaised,
      'elevated': p.elevated,
    };

    group('$mode palette', () {
      test('1. text colours are readable on every surface (4.5:1)', () {
        final Map<String, Color> texts = {
          'textPrimary': p.textPrimary,
          'textSecondary': p.textSecondary,
          'textMuted': p.textMuted,
          'accent': p.accent,
          'sleep': p.sleep,
          'success': p.success,
          'warning': p.warning,
          'danger': p.danger,
        };
        final List<String> tooLow = [
          for (final text in texts.entries)
            for (final surface in surfaces.entries)
              if (contrast(text.value, surface.value) < 4.5)
                '${text.key} on ${surface.key}: '
                    '${contrast(text.value, surface.value).toStringAsFixed(2)}',
        ];
        expect(tooLow, isEmpty, reason: 'Needs at least 4.5:1');
      });

      test('2. button text is readable on accent (4.5:1)', () {
        expect(contrast(p.onAccent, p.accent), greaterThanOrEqualTo(4.5));
      });

      test('3. control outlines are visible (3:1)', () {
        for (final surface in ['background', 'card', 'cardRaised']) {
          expect(
            contrast(p.outline, surfaces[surface]!),
            greaterThanOrEqualTo(3),
            reason: 'outline on $surface',
          );
        }
      });

      test('4. nothing blends with what it sits on', () {
        expect(
          contrast(p.card, p.background),
          greaterThanOrEqualTo(1.15),
          reason: 'cards on the page',
        );
        expect(
          contrast(p.elevated, p.background),
          greaterThanOrEqualTo(1.15),
          reason: 'sheets and the bottom bar on the page',
        );
        expect(
          contrast(p.cardRaised, p.card),
          greaterThanOrEqualTo(1.15),
          reason: 'boxes inside cards',
        );
        expect(
          p.cardRaised.computeLuminance(),
          greaterThan(p.card.computeLuminance()),
          reason: 'boxes inside cards should be lighter than the card',
        );
      });

      if (p.brightness == Brightness.dark) {
        test('6. night: no pure black or pure white', () {
          expect(p.background, isNot(const Color(0xFF000000)));
          expect(p.textPrimary, isNot(const Color(0xFFFFFFFF)));
        });
      }
    });
  }
}
