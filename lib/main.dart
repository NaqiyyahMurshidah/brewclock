import 'dart:async';

// import 'package:brewclock/navigation/main_navigation.dart';
import 'package:flutter/material.dart';
//import 'screens/auth/login_screen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'screens/auth/auth_gate.dart';
import 'services/notifications/reminder_notification_service.dart';
import 'package:flutter/services.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';
import 'theme/theme_controller.dart';

// import 'screens/home/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Day / Night / Match phone, saved on this phone
  await ThemeController.instance.load();
  // Keep daily reminders in step with the signed-in user's settings.
  unawaited(ReminderNotificationService.startSync());
  runApp(const BrewClockApp());
}

class BrewClockApp extends StatelessWidget {
  const BrewClockApp({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeController themeController = ThemeController.instance;

    // Rebuilds when Day / Night changes
    return ListenableBuilder(
      listenable: themeController,
      builder: (context, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'BrewClock',
        theme: AppTheme.day,
        darkTheme: AppTheme.night,
        themeMode: themeController.themeMode,
        // Switch at once, so Flutter's widgets and ours change together
        themeAnimationDuration: Duration.zero,
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: AppTheme.overlayStyle(AppColors.current.brightness),
          child: child!,
        ),
        home: const AuthGate(),
      ),
    );
  }
}
