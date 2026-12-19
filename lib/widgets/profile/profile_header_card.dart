import 'package:flutter/material.dart';
import 'package:brewclock/services/firestore/user_profile_service.dart';
import 'package:brewclock/services/firestore/profile_image_service.dart';
import 'package:brewclock/theme/app_colors.dart';

class ProfileHeaderCard extends StatelessWidget {
  final VoidCallback onEditProfile;

  const ProfileHeaderCard({super.key, required this.onEditProfile});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          StreamBuilder<String?>(
            stream: ProfileImageService.getProfileImageStream(),
            builder: (context, snapshot) {
              final String? imageUrl = snapshot.data;

              return CircleAvatar(
                radius: 46,
                backgroundColor: AppColors.cardRaised,

                backgroundImage: imageUrl != null && imageUrl.isNotEmpty
                    ? NetworkImage(imageUrl)
                    : null,

                child: imageUrl == null || imageUrl.isEmpty
                    ? Icon(Icons.person, color: AppColors.textMuted, size: 46)
                    : null,
              );
            },
          ),

          // CircleAvatar(
          //   radius: 46,
          //   backgroundColor: AppColors.cardRaised,
          //   backgroundImage: NetworkImage(imageUrl),
          // ),
          const SizedBox(width: 16),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StreamBuilder<String>(
                  stream: UserProfileService.getName(),
                  builder: (context, snapshot) {
                    final String name = snapshot.data ?? "User";

                    return Text(
                      name,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    );
                  },
                ),

                const SizedBox(height: 5),

                StreamBuilder<String>(
                  stream: UserProfileService.getEmail(),
                  builder: (context, snapshot) {
                    final String email = snapshot.data ?? "User";

                    return Text(
                      email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 14,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(width: 10),

          OutlinedButton(
            onPressed: onEditProfile,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.accent,
              side: BorderSide(color: AppColors.accent),
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text(
              'Edit Profile',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
