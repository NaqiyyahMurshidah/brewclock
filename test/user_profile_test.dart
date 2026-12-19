import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:brewclock/models/user_profile.dart';
import 'package:brewclock/services/sleep/sleep_prediction_service.dart';
import 'package:brewclock/services/sleep/sleep_predictor.dart';
import 'package:brewclock/widgets/profile/health_details_form.dart';

const _full = UserProfile(
  age: 37,
  gender: Gender.male,
  heightCm: 170,
  weightKg: 78.6,
  stressLevel: StressLevel.low,
  activityHours: 11,
  smoker: false,
  sleepQuality: SleepQuality.good,
);

void main() {
  group('UserProfile', () {
    test('BMI is worked out from height and weight', () {
      expect(_full.bmi, closeTo(27.2, 0.01)); // 78.6 / 1.70²
      expect(const UserProfile(heightCm: 170).bmi, isNull);
    });

    test('saved to Firestore as readable fields, and read back', () {
      final map = _full.toMap();
      expect(map['gender'], 'male');
      expect(map['stressLevel'], 'low');
      expect(map['sleepQuality'], 'good');
      expect(map['smoker'], false);

      final back = UserProfile.fromMap(map);
      expect(back.toMap(), map);
    });

    test('a new user (no answers) reads as empty', () {
      expect(UserProfile.fromMap(null).answeredCount, 0);
      expect(UserProfile.fromMap({'name': 'dd', 'sleepGoal': 9}).answeredCount, 0);
    });

    test('unanswered questions use the typical values', () {
      const partial = UserProfile(age: 30, smoker: true);
      final profile = partial.toSleepProfile();
      const typical = SleepProfile.placeholder;

      expect(profile.age, 30);
      expect(profile.smoker, true);
      expect(profile.bmi, typical.bmi);
      expect(profile.stressLevel, typical.stressLevel);
      expect(profile.sleepQuality, typical.sleepQuality);
    });

    test('a full profile gives the Colab example answer', () {
      // Same person as the Colab example: 37, male, BMI 27.2, low stress,
      // 11 h exercise, non-smoker, good sleep, 2.3 cups, 220 mg
      final profile = _full.toSleepProfile();
      final hours = SleepPredictor.predictHours(
        SleepPredictionInput(
          age: profile.age,
          gender: profile.gender,
          coffeeCups: 2.3,
          caffeineMg: 220,
          sleepQuality: profile.sleepQuality,
          bmi: profile.bmi,
          stressLevel: profile.stressLevel,
          activityHours: profile.activityHours,
          smoker: profile.smoker,
        ),
      );
      expect(hours, closeTo(6.9546, 0.001));
    });
  });

  group('HealthDetailsForm', () {
    Future<void> pumpForm(
      WidgetTester tester, {
      UserProfile initial = UserProfile.empty,
      required List<UserProfile> saved,
    }) async {
      tester.view.physicalSize = const Size(1080, 4000);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: HealthDetailsForm(
                initial: initial,
                onSave: (profile) async => saved.add(profile),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('filling in the form saves all 7 answers', (tester) async {
      final saved = <UserProfile>[];
      await pumpForm(tester, saved: saved);

      await tester.enterText(find.widgetWithText(TextFormField, 'Age'), '37');
      await tester.enterText(find.widgetWithText(TextFormField, 'Height'), '170');
      await tester.enterText(find.widgetWithText(TextFormField, 'Weight'), '78.6');
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Exercise per week'),
        '11',
      );
      await tester.tap(find.text('Male'));
      await tester.tap(find.text('Low'));
      await tester.tap(find.text('No'));
      await tester.tap(find.text('Good'));
      await tester.pump();

      expect(find.text('BMI: 27.2'), findsOneWidget);

      await tester.tap(find.text('Save Health Details'));
      await tester.pumpAndSettle();

      expect(saved, hasLength(1));
      expect(saved.single.toMap(), _full.toMap());
      expect(find.text('Health details saved'), findsOneWidget);
    });

    testWidgets('shows saved answers when opened again', (tester) async {
      await pumpForm(tester, initial: _full, saved: []);

      expect(find.widgetWithText(TextFormField, '37'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, '78.6'), findsOneWidget);
      expect(find.text('BMI: 27.2'), findsOneWidget);
    });

    testWidgets('impossible values are not saved', (tester) async {
      final saved = <UserProfile>[];
      await pumpForm(tester, saved: saved);

      await tester.enterText(find.widgetWithText(TextFormField, 'Age'), '150');
      await tester.tap(find.text('Save Health Details'));
      await tester.pump();

      expect(find.text('Between 10 and 100 years'), findsOneWidget);
      expect(saved, isEmpty);
    });

    testWidgets('empty answers are allowed', (tester) async {
      final saved = <UserProfile>[];
      await pumpForm(tester, saved: saved);

      await tester.tap(find.text('Save Health Details'));
      await tester.pumpAndSettle();

      expect(saved.single.answeredCount, 0);
    });
  });
}
