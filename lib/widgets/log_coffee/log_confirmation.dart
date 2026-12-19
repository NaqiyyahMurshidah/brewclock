import 'package:flutter/material.dart';

import '../../services/caffeine/caffeine_curve.dart';
import '../../theme/app_colors.dart';

/// The "Coffee logged!" content: an animated tick, what was added, today's
/// total against the limit, and what's left at bedtime.
/// Has no Firebase code, so it can be tested and previewed on its own.
class LogConfirmation extends StatelessWidget {
  final String drinkName;
  final int caffeineMg; // this drink
  final DateTime? consumedAt;
  final int todayMg; // all coffee today, including this drink
  final int limitMg;
  final CaffeineCurve? curve; // null while loading
  final VoidCallback onDone;

  const LogConfirmation({
    super.key,
    required this.drinkName,
    required this.caffeineMg,
    required this.todayMg,
    required this.limitMg,
    required this.onDone,
    this.consumedAt,
    this.curve,
  });

  @override
  Widget build(BuildContext context) {
    String time(DateTime t) => TimeOfDay.fromDateTime(t).format(context);

    return SafeArea(
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
                child: Column(
                  children: [
                    const _SuccessBadge(),
                    const SizedBox(height: 26),
                    Text(
                      "Coffee logged!",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      consumedAt == null
                          ? drinkName
                          : "$drinkName · ${time(consumedAt!)}",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 28),
                    _SummaryCard(
                      caffeineMg: caffeineMg,
                      todayMg: todayMg,
                      limitMg: limitMg,
                      curve: curve,
                      formatTime: time,
                    ),
                  ],
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
            child: SizedBox(
              width: double.infinity,
              height: 54,
              child: FilledButton(
                onPressed: onDone,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: AppColors.onAccent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                child: const Text(
                  "Done",
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A tick in a caramel circle with soft rings, popping in.
class _SuccessBadge extends StatelessWidget {
  const _SuccessBadge();

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion = MediaQuery.of(context).disableAnimations;

    Widget ring(double size, double alpha) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.accent.withValues(alpha: alpha),
      ),
    );

    final Widget badge = SizedBox(
      width: 160,
      height: 160,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ring(160, .08),
          ring(128, .16),
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.accent,
            ),
            child: Icon(
              Icons.check_rounded,
              size: 54,
              color: AppColors.onAccent,
            ),
          ),
        ],
      ),
    );

    if (reduceMotion) return badge;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 650),
      curve: Curves.elasticOut,
      builder: (context, t, child) => Transform.scale(
        scale: 0.6 + 0.4 * t,
        child: Opacity(opacity: t.clamp(0, 1), child: child),
      ),
      child: badge,
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final int caffeineMg;
  final int todayMg;
  final int limitMg;
  final CaffeineCurve? curve;
  final String Function(DateTime) formatTime;

  const _SummaryCard({
    required this.caffeineMg,
    required this.todayMg,
    required this.limitMg,
    required this.curve,
    required this.formatTime,
  });

  @override
  Widget build(BuildContext context) {
    final double share = limitMg <= 0 ? 0 : todayMg / limitMg;
    final Color todayColor = share >= 1
        ? AppColors.danger
        : share >= .8
        ? AppColors.warning
        : AppColors.success;
    final int left = limitMg - todayMg;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // What was added
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.cardRaised,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.local_cafe, color: AppColors.accent),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        "+$caffeineMg mg",
                        style: TextStyle(
                          color: AppColors.accent,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      "caffeine added",
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Divider(height: 1, color: AppColors.border),
          ),

          // Today against the limit
          _Label("TODAY"),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                "$todayMg",
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 2),
                  child: Text(
                    "of $limitMg mg limit",
                    style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: share.clamp(0, 1),
              minHeight: 8,
              backgroundColor: AppColors.border,
              valueColor: AlwaysStoppedAnimation(todayColor),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            left >= 0
                ? "$left mg left under your daily limit"
                : "${-left} mg over your daily limit",
            style: TextStyle(color: todayColor, fontSize: 13),
          ),

          // Bedtime outlook
          if (curve != null) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Divider(height: 1, color: AppColors.border),
            ),
            _Label("AT BEDTIME · ${formatTime(curve!.bedtime)}"),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  curve!.sleepFriendlyAtBedtime
                      ? Icons.check_circle_outline
                      : Icons.info_outline,
                  size: 20,
                  color: curve!.sleepFriendlyAtBedtime
                      ? AppColors.success
                      : AppColors.warning,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "~${curve!.bedtimeMg.round()} mg still active. "
                    "${curve!.summary(formatTime)}",
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 14,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;

  const _Label(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: AppColors.textMuted,
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 1,
      ),
    );
  }
}
