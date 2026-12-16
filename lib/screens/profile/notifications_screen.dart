import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../services/firestore/user_profile_service.dart';
import '../../services/notifications/reminder_notification_service.dart';
import '../../services/notifications/reminder_schedule.dart';
import '../../widgets/profile/reminder_toggle_card.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  static const Color _backgroundColor = Color(0xFF1A1411);
  static const Color _cardColor = Color(0xFF30261F);
  static const Color _accentColor = Color(0xFFD8B17B);
  static const Color _secondaryText = Color(0xFFB8A99C);

  ReminderSettings _settings = ReminderSettings.defaults;
  int _bedtime = 1380;

  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final User? user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      setState(() => _isLoading = false);
      return;
    }

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final data = snapshot.data();

      if (mounted) {
        setState(() {
          _settings = ReminderSettings.fromMap(data);
          _bedtime = wrapMinuteOfDay(
            (data?['preferredBedtime'] as num?)?.toInt() ?? 1380,
          );
        });
      }
    } catch (error) {
      debugPrint('Error loading reminders: $error');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _pickLogTime() async {
    final int? minute = await _pickTime(_settings.dailyLogMinute);
    if (minute != null) {
      setState(() {
        _settings = _settings.copyWith(dailyLogMinute: minute);
      });
    }
  }

  Future<void> _pickMorningTime() async {
    final int? minute = await _pickTime(_settings.morningCheckInMinute);
    if (minute != null) {
      setState(() {
        _settings = _settings.copyWith(morningCheckInMinute: minute);
      });
    }
  }

  /// Shows a time picker starting at [currentMinute]; returns minutes after
  /// midnight, or null if cancelled.
  Future<int?> _pickTime(int currentMinute) async {
    final TimeOfDay? selected = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: currentMinute ~/ 60,
        minute: currentMinute % 60,
      ),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: _accentColor,
              onPrimary: _backgroundColor,
              surface: _cardColor,
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    return selected == null ? null : selected.hour * 60 + selected.minute;
  }

  Future<void> _save() async {
    final User? user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage('Please log in again');
      return;
    }

    setState(() => _isSaving = true);

    try {
      bool allowed = true;
      if (_settings.anyEnabled) {
        allowed = await ReminderNotificationService.requestPermission();
      }

      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        ..._settings.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Also picked up by the background sync; scheduling now means the
      // change applies even before Firestore echoes it back.
      await ReminderNotificationService.apply(_settings, _bedtime);

      if (!mounted) return;

      _showMessage(
        allowed
            ? 'Reminders updated'
            : 'Saved. Turn on notifications for BrewClock in your phone '
                  'settings to get reminders.',
      );

      Navigator.pop(context, true);
    } on FirebaseException catch (error) {
      if (!mounted) return;
      _showMessage(error.message ?? 'Unable to save reminders');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: _cardColor),
    );
  }

  String _leadLabel(int minutes) =>
      minutes >= 60 ? '${minutes ~/ 60} hr' : '$minutes min';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        backgroundColor: _backgroundColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Notifications',
          style: TextStyle(
            color: Colors.white,
            fontSize: 21,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: _accentColor))
          : SafeArea(
              child: ScrollConfiguration(
                behavior: ScrollConfiguration.of(
                  context,
                ).copyWith(overscroll: false),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(22, 8, 22, 30),
                  children: [
                    const Text(
                      'Gentle daily reminders built around your bedtime',
                      style: TextStyle(color: _secondaryText, fontSize: 14),
                    ),

                    const SizedBox(height: 22),

                    _bedtimeCard(),

                    const SizedBox(height: 22),

                    ReminderToggleCard(
                      icon: Icons.wb_sunny_outlined,
                      title: 'Morning check-in',
                      subtitle:
                          'What time did you wake up? · '
                          '${formatMinuteOfDay(_settings.morningCheckInMinute)}',
                      value: _settings.morningCheckInEnabled,
                      onChanged: (on) => setState(() {
                        _settings = _settings.copyWith(
                          morningCheckInEnabled: on,
                        );
                      }),
                      options: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Skipped on days you have already logged your '
                            'sleep. Used to compare your real sleep with the '
                            'prediction.',
                            style: TextStyle(
                              color: Color(0xFFB8A99C),
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: _pickMorningTime,
                            icon: const Icon(Icons.schedule, size: 18),
                            label: Text(
                              'Change time · '
                              '${formatMinuteOfDay(_settings.morningCheckInMinute)}',
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _accentColor,
                              side: const BorderSide(color: _accentColor),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    ReminderToggleCard(
                      icon: Icons.bedtime_outlined,
                      title: 'Bedtime reminder',
                      subtitle:
                          '${_leadLabel(_settings.bedtimeLeadMinutes)} before '
                          'bed · ${formatMinuteOfDay(minutesBefore(_bedtime, _settings.bedtimeLeadMinutes))}',
                      value: _settings.bedtimeEnabled,
                      onChanged: (on) => setState(() {
                        _settings = _settings.copyWith(bedtimeEnabled: on);
                      }),
                      options: ReminderChoiceChips<int>(
                        options: ReminderSettings.bedtimeLeadOptions,
                        selected: _settings.bedtimeLeadMinutes,
                        label: _leadLabel,
                        onSelected: (minutes) => setState(() {
                          _settings = _settings.copyWith(
                            bedtimeLeadMinutes: minutes,
                          );
                        }),
                      ),
                    ),

                    const SizedBox(height: 14),

                    ReminderToggleCard(
                      icon: Icons.local_cafe_outlined,
                      title: 'Caffeine cut-off',
                      subtitle:
                          'Last coffee ${_settings.caffeineCutoffHours} hr '
                          'before bed · ${formatMinuteOfDay(minutesBefore(_bedtime, _settings.caffeineCutoffHours * 60))}',
                      value: _settings.caffeineCutoffEnabled,
                      onChanged: (on) => setState(() {
                        _settings = _settings.copyWith(
                          caffeineCutoffEnabled: on,
                        );
                      }),
                      options: ReminderChoiceChips<int>(
                        options: ReminderSettings.caffeineCutoffOptions,
                        selected: _settings.caffeineCutoffHours,
                        label: (hours) => '$hours hr',
                        onSelected: (hours) => setState(() {
                          _settings = _settings.copyWith(
                            caffeineCutoffHours: hours,
                          );
                        }),
                      ),
                    ),

                    const SizedBox(height: 14),

                    ReminderToggleCard(
                      icon: Icons.local_fire_department_outlined,
                      title: 'Daily log reminder',
                      subtitle:
                          'Keep your log streak · '
                          '${formatMinuteOfDay(_settings.dailyLogMinute)}',
                      value: _settings.dailyLogEnabled,
                      onChanged: (on) => setState(() {
                        _settings = _settings.copyWith(dailyLogEnabled: on);
                      }),
                      options: Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          onPressed: _pickLogTime,
                          icon: const Icon(Icons.schedule, size: 18),
                          label: Text(
                            'Change time · '
                            '${formatMinuteOfDay(_settings.dailyLogMinute)}',
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _accentColor,
                            side: const BorderSide(color: _accentColor),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),

                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _cardColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.lightbulb_outline,
                            color: _accentColor,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Caffeine has a ~5 hour half-life: about '
                              '${(caffeineRemainingFraction(_settings.caffeineCutoffHours.toDouble()) * 100).round()}% '
                              'of a coffee had ${_settings.caffeineCutoffHours} '
                              'hours before bed is still active at bedtime.',
                              style: const TextStyle(
                                color: _secondaryText,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 25),

                    SizedBox(
                      height: 55,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _save,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _accentColor,
                          foregroundColor: _backgroundColor,
                          disabledBackgroundColor: _accentColor.withValues(
                            alpha: 0.5,
                          ),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        child: _isSaving
                            ? const SizedBox(
                                width: 23,
                                height: 23,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: _backgroundColor,
                                ),
                              )
                            : const Text(
                                'Save Changes',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  /// Shows the bedtime the reminders follow, kept live from Firestore.
  Widget _bedtimeCard() {
    return StreamBuilder<int>(
      stream: UserProfileService.getPreferredBedtimesStream(),
      initialData: _bedtime,
      builder: (context, snapshot) {
        final int bedtime = wrapMinuteOfDay(snapshot.data ?? _bedtime);
        if (bedtime != _bedtime) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _bedtime = bedtime);
          });
        }

        return Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: _cardColor,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            children: [
              const Icon(Icons.nightlight_round, color: _accentColor),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bedtime ${formatMinuteOfDay(bedtime)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Change it in Caffeine & Sleep Goals. Reminders move '
                      'with it.',
                      style: TextStyle(color: _secondaryText, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
