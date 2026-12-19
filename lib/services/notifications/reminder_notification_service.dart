import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'reminder_schedule.dart';

/// Schedules BrewClock's daily local reminders (bedtime, caffeine cut-off,
/// daily log) and keeps them in step with the signed-in user's Firestore
/// document, so a new bedtime from the Goals screen moves the reminders too.
class ReminderNotificationService {
  ReminderNotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;
  static StreamSubscription<User?>? _authSubscription;
  static StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
  _userSubscription;

  /// Last (settings, bedtime) applied, to skip rescheduling for unrelated
  /// changes to the user document.
  static String? _lastAppliedKey;

  // Last settings applied, so the morning check-in can be moved on its own.
  static ReminderSettings? _lastSettings;
  static int? _lastBedtime;

  /// The day ("2026-12-17") last night's sleep was logged (or the morning
  /// question was closed), so today's morning check-in is skipped.
  static String? _morningDoneOn;

  static String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'brewclock_reminders',
      'Reminders',
      channelDescription:
          'Bedtime, caffeine cut-off, daily log and morning check-in '
          'reminders from BrewClock',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    ),
    iOS: DarwinNotificationDetails(),
  );

  static bool get _isSupportedPlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Sets up time zones and the plugin. Safe to call more than once.
  static Future<void> init() async {
    if (_initialized || !_isSupportedPlatform) return;

    try {
      tz_data.initializeTimeZones();
      try {
        final timezone = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(timezone.identifier));
      } catch (error) {
        // Unknown zone name: tz.local stays UTC, reminders may be offset.
        debugPrint('Could not read device time zone: $error');
      }

      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          // Ask on iOS only when the user turns a reminder on.
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _initialized = true;
    } catch (error) {
      debugPrint('Notification setup failed: $error');
    }
  }

  /// Starts following sign-in and the user's document. Call once at startup.
  static Future<void> startSync() async {
    await init();
    if (!_initialized) return;

    await _authSubscription?.cancel();
    _authSubscription = FirebaseAuth.instance.authStateChanges().listen((
      user,
    ) async {
      await _userSubscription?.cancel();
      _userSubscription = null;

      if (user == null) {
        // Signed out: the next user should not get this user's reminders.
        await cancelAll();
        return;
      }

      _userSubscription = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .snapshots()
          .listen(
            (document) {
              final data = document.data();
              final int bedtime =
                  (data?['preferredBedtime'] as num?)?.toInt() ?? 1380;
              apply(ReminderSettings.fromMap(data), bedtime);
            },
            onError: (Object error) {
              debugPrint('Reminder sync error: $error');
            },
          );
    });
  }

  /// Asks for permission to show notifications (Android 13+ and iOS).
  /// Returns false if the user said no.
  static Future<bool> requestPermission() async {
    await init();
    if (!_initialized) return false;

    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final android = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        return await android?.requestNotificationsPermission() ?? true;
      }

      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      return await ios?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    } catch (error) {
      debugPrint('Notification permission request failed: $error');
      return false;
    }
  }

  /// Runs scheduling calls one after another so quick changes can't mix.
  static Future<void> _queue = Future.value();

  /// Cancels BrewClock's reminders and schedules the ones turned on.
  static Future<void> apply(ReminderSettings settings, int bedtimeMinutes) {
    final Future<void> next = _queue.then(
      (_) => _apply(settings, bedtimeMinutes),
    );
    _queue = next.catchError((_) {});
    return next;
  }

  static Future<void> _apply(
    ReminderSettings settings,
    int bedtimeMinutes,
  ) async {
    await init();
    if (!_initialized) return;

    _lastSettings = settings;
    _lastBedtime = bedtimeMinutes;
    final bool morningDone = _morningDoneOn == _todayKey();

    final String key = '${settings.toMap()}|$bedtimeMinutes|$morningDone';
    if (key == _lastAppliedKey) return;
    _lastAppliedKey = key;

    try {
      for (final kind in ReminderKind.values) {
        await _plugin.cancel(id: kind.notificationId);
      }

      final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
      for (final reminder in buildDailyReminders(settings, bedtimeMinutes)) {
        await _plugin.zonedSchedule(
          id: reminder.kind.notificationId,
          title: reminder.title,
          body: reminder.body,
          scheduledDate: reminder.kind == ReminderKind.morningCheckIn
              ? firstMorningCheckIn(
                  reminder.minuteOfDay,
                  now,
                  doneToday: morningDone,
                )
              : nextInstanceOf(reminder.minuteOfDay, now),
          notificationDetails: _details,
          // Reminders don't need to-the-minute timing, and inexact alarms
          // need no SCHEDULE_EXACT_ALARM permission on Android 12+.
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      }
    } catch (error) {
      _lastAppliedKey = null;
      debugPrint('Scheduling reminders failed: $error');
    }
  }

  /// Call when last night's sleep is logged (or the morning question was
  /// closed): today's "What time did you wake up?" is no longer needed, so
  /// the morning check-in starts again tomorrow. Safe to call often.
  static Future<void> markMorningCheckInDone() async {
    final String today = _todayKey();
    if (_morningDoneOn == today) return;
    _morningDoneOn = today;

    final ReminderSettings? settings = _lastSettings;
    final int? bedtime = _lastBedtime;
    if (settings == null || bedtime == null) return; // applied later
    if (!settings.morningCheckInEnabled) return;
    await apply(settings, bedtime);
  }

  /// Removes every BrewClock reminder (used on sign-out).
  static Future<void> cancelAll() {
    final Future<void> next = _queue.then((_) async {
      if (!_initialized) return;
      _lastAppliedKey = null;
      _lastSettings = null;
      _lastBedtime = null;
      _morningDoneOn = null;
      try {
        for (final kind in ReminderKind.values) {
          await _plugin.cancel(id: kind.notificationId);
        }
      } catch (error) {
        debugPrint('Cancelling reminders failed: $error');
      }
    });
    _queue = next.catchError((_) {});
    return next;
  }
}
