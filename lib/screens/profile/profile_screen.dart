import '../profile/edit_profile_screen.dart';
import 'package:brewclock/widgets/profile/appearance_settings.dart';
import 'package:brewclock/widgets/profile/logout_button.dart';
import 'package:brewclock/widgets/profile/profile_header_card.dart';
import 'package:brewclock/widgets/profile/profile_settings_card.dart';
import 'package:brewclock/widgets/profile/profile_settings_tile.dart';
import 'package:brewclock/widgets/profile/profile_stats_row.dart';
import 'package:flutter/material.dart';
import '../../models/user_profile.dart';
import '../../screens/settings/goals_screen.dart';
import '../../services/firestore/user_profile_service.dart';
import 'help_about_screen.dart';
import 'notifications_screen.dart';
import 'privacy_data_screen.dart';
import 'package:brewclock/theme/app_colors.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static Color get backgroundColor => AppColors.background;

  void _openEditProfile(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const EditProfileScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(overscroll: false),
          child: ListView(
            physics: ClampingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
            children: [
              Text(
                'Profile',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 24),

              ProfileHeaderCard(onEditProfile: () => _openEditProfile(context)),

              const SizedBox(height: 16),

              // Real stats from the user's coffee and sleep logs
              const ProfileStatsRow(),

              const SizedBox(height: 16),

              // How many health questions are answered (for sleep prediction)
              StreamBuilder<UserProfile>(
                stream: UserProfileService.getUserProfileStream(),
                builder: (context, snapshot) {
                  final UserProfile profile =
                      snapshot.data ?? UserProfile.empty;

                  final String subtitle = !snapshot.hasData
                      ? 'Used for your sleep prediction'
                      : profile.isComplete
                      ? 'All 7 answered · used for sleep prediction'
                      : '${profile.answeredCount} of 7 answered · tap to complete';

                  return Container(
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: ProfileSettingsTile(
                      icon: profile.isComplete
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      title: 'Health Details',
                      subtitle: subtitle,
                      onTap: () => _openEditProfile(context),
                    ),
                  );
                },
              ),

              const SizedBox(height: 30),

              Text(
                'Settings',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 23,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 14),

              //widgets/profile/profile_settings_card.dart
              ProfileSettingsCard(
                onGoalsTap: () {
                  // Navigate to caffeine and sleep goals.
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const GoalsScreen()),
                  );
                },
                onNotificationsTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const NotificationsScreen(),
                    ),
                  );
                },
                onAccountTap: () => _openEditProfile(context),
                onPrivacyTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const PrivacyDataScreen(),
                    ),
                  );
                },
              ),

              const SizedBox(height: 16),

              // Day / Night / Match phone
              const AppearanceTile(),

              const SizedBox(height: 16),

              ProfileSettingsCard.help(
                onHelpTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const HelpAboutScreen()),
                  );
                },
              ),

              const SizedBox(height: 24),

              const LogoutButton(),
            ],
          ),
        ),
      ),
    );
  }
}
