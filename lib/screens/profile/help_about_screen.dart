import 'package:flutter/material.dart';

import '../../services/sleep/sleep_predictor.dart';
import '../../widgets/profile/info_section.dart';
import 'package:brewclock/theme/app_colors.dart';

class HelpAboutScreen extends StatelessWidget {
  const HelpAboutScreen({super.key});

  static Color get _backgroundColor => AppColors.background;

  // From the model's test results (ml/brewclock_model.json)
  static final int _errorMinutes = (SleepPredictor.maeHours * 60).round();

  static final List<(String, String)> _faqs = [
    (
      "How is my caffeine calculated?",
      "Cafe drinks: about 63 mg per espresso shot, or a set amount per "
          "serving for drinks like cold brew and kopi. Home coffee: "
          "the amount for the brand and preparation you choose. "
          "You can also enter your own value with \"Other\".",
    ),
    (
      "What is active caffeine?",
      "Caffeine leaves your body slowly. BrewClock uses a half-life of "
          "5 hours: a 126 mg coffee at 1 PM is about 63 mg at 6 PM and "
          "32 mg at 11 PM. The Bedtime Forecast shows how much is still "
          "active at your bedtime.",
    ),
    (
      "How is my sleep predicted?",
      "A machine learning model (linear regression) trained on a coffee "
          "and health dataset plus the BrewClock survey. It uses your daily "
          "coffee (cups and mg) and your health details from Edit Profile. "
          "On average it is about $_errorMinutes minutes off.",
    ),
    (
      "What is the Quality Score?",
      "Your predicted sleep compared with your sleep goal. Predicting 7 h "
          "with an 8 h goal gives 88 out of 100.",
    ),
    (
      "Why should I fill in my health details?",
      "The prediction uses them. Any question you skip uses a typical "
          "value, so the prediction is less personal.",
    ),
    (
      "Does the prediction need internet?",
      "It normally comes from the BrewClock prediction server. Without "
          "internet, the same model runs on your phone, so you still get "
          "a prediction.",
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        backgroundColor: _backgroundColor,
        elevation: 0,
        iconTheme: IconThemeData(color: AppColors.textPrimary),
        title: Text(
          "Help & About",
          style: TextStyle(color: AppColors.textPrimary),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          children: [
            Text(
              "Frequently asked questions",
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 14),

            // Material (not Container) so the tap ripple shows on the card
            Material(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(22),
              clipBehavior: Clip.antiAlias,
              child: Theme(
                // remove the default divider lines of ExpansionTile
                data: Theme.of(
                  context,
                ).copyWith(dividerColor: Colors.transparent),
                child: Column(
                  children: [
                    for (final (question, answer) in _faqs)
                      ExpansionTile(
                        title: Text(
                          question,
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        iconColor: AppColors.accent,
                        collapsedIconColor: AppColors.textSecondary,
                        childrenPadding: const EdgeInsets.fromLTRB(
                          16,
                          0,
                          16,
                          16,
                        ),
                        expandedAlignment: Alignment.centerLeft,
                        children: [
                          Text(
                            answer,
                            style: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 14,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            const InfoSection(
              icon: Icons.local_cafe_outlined,
              title: "About BrewClock",
              lines: [
                "BrewClock helps you track your caffeine and see how it "
                    "may affect your sleep.",
                "Caffeine amounts and sleep predictions are estimates, "
                    "not medical advice. If you have sleep problems, "
                    "talk to a doctor.",
              ],
            ),
          ],
        ),
      ),
    );
  }
}
