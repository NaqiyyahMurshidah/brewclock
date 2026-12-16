import 'package:flutter/material.dart';
import 'package:brewclock/theme/app_colors.dart';

class DoneLogScreen extends StatelessWidget {
  final int caffeineMg;
  final String drinkName;

  const DoneLogScreen({
    super.key,
    required this.caffeineMg,
    required this.drinkName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            children: [
              const Spacer(),

              // Celebration icon
              Container(
                width: 95,
                height: 95,
                decoration: BoxDecoration(
                  color: AppColors.cardRaised,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.accent, width: 2),
                ),
                child: const Center(
                  child: Text("🎉", style: TextStyle(fontSize: 50)),
                ),
              ),

              const SizedBox(height: 24),

              Text(
                "Coffee Logged!",
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 10),

              Text(
                "$drinkName successfully logged",
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
              ),

              const SizedBox(height: 6),

              Text(
                "$caffeineMg mg caffeine",
                style: TextStyle(
                  color: AppColors.accent,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 35),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.accent,
                    side: BorderSide(color: AppColors.accent),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: const Text(
                    "Back to Home",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),

              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}
