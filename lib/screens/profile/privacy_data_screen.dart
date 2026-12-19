import 'package:flutter/material.dart';

import '../../models/coffee_log.dart';
import '../../models/sleep_log.dart';
import '../../models/sleep_prediction_log.dart';
import '../../services/firestore/coffee_firestore_service.dart';
import '../../services/firestore/sleep_firestore_service.dart';
import '../../services/firestore/sleep_prediction_firestore_service.dart';
import '../../widgets/profile/info_section.dart';
import 'package:brewclock/theme/app_colors.dart';

class PrivacyDataScreen extends StatelessWidget {
  const PrivacyDataScreen({super.key});

  static Color get _backgroundColor => AppColors.background;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        backgroundColor: _backgroundColor,
        elevation: 0,
        iconTheme: IconThemeData(color: AppColors.textPrimary),
        title: Text(
          "Privacy & Data",
          style: TextStyle(color: AppColors.textPrimary),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          children: [
            const InfoSection(
              icon: Icons.cloud_outlined,
              title: "What BrewClock stores",
              lines: [
                "Your data is saved in Firebase under your own account. "
                    "Only you can see it when signed in.",
              ],
            ),

            const SizedBox(height: 14),

            // Live counts of the user's own data
            _DataCountsCard(),

            const SizedBox(height: 14),

            const InfoSection(
              icon: Icons.person_outline,
              title: "Profile",
              lines: [
                "Name, email and profile picture.",
                "Goals: caffeine limit, sleep goal and bedtime.",
                "Health details: age, gender, height, weight, stress, "
                    "exercise, smoking and usual sleep quality. All optional.",
              ],
            ),

            const SizedBox(height: 14),

            const InfoSection(
              icon: Icons.insights_outlined,
              title: "Sleep prediction",
              lines: [
                "To predict your sleep, the app sends 9 numbers to the "
                    "BrewClock prediction server: age, gender, cups and mg of "
                    "caffeine per day, usual sleep quality, BMI, stress, "
                    "exercise hours and smoking.",
                "Your name, email and logs are never sent. The server only "
                    "calculates the prediction and does not save it.",
                "If the server can't be reached, the prediction is made on "
                    "your phone instead.",
              ],
            ),

            const SizedBox(height: 14),

            const InfoSection(
              icon: Icons.tune,
              title: "Your control",
              lines: [
                "Change or clear your health details any time in "
                    "Edit Profile. Skipped questions use typical values.",
                "Predictions are estimates, not medical advice.",
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DataCountsCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<CaffeineLog>>(
      stream: CoffeeFirestoreService.getCoffeeLogs(),
      builder: (context, coffee) {
        return StreamBuilder<List<SleepLog>>(
          stream: SleepFirestoreService.getSleepLogs(),
          builder: (context, sleep) {
            return StreamBuilder<List<SleepPredictionLog>>(
              stream: SleepPredictionFirestoreService.getPredictions(),
              builder: (context, predictions) {
                String count(AsyncSnapshot<List<Object>> snapshot) =>
                    snapshot.hasData ? "${snapshot.data!.length}" : "--";

                return Container(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Row(
                    children: [
                      _Count(label: "Coffee logs", value: count(coffee)),
                      _Count(label: "Sleep logs", value: count(sleep)),
                      _Count(label: "Predictions", value: count(predictions)),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

class _Count extends StatelessWidget {
  final String label;
  final String value;

  const _Count({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
