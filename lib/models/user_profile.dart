import '../services/sleep/sleep_prediction_service.dart';
import '../services/sleep/sleep_predictor.dart';

/// The user's health details, used by the sleep prediction model.
/// Saved as fields on the user's document: users/{uid}
///
/// Every field can be empty (not answered yet). Empty answers fall back to
/// typical survey values when predicting (see SleepProfile.placeholder).
class UserProfile {
  final int? age;
  final Gender? gender;
  final double? heightCm;
  final double? weightKg;
  final StressLevel? stressLevel;
  final double? activityHours; // exercise, hours per week
  final bool? smoker;
  final SleepQuality? sleepQuality; // usual sleep quality

  const UserProfile({
    this.age,
    this.gender,
    this.heightCm,
    this.weightKg,
    this.stressLevel,
    this.activityHours,
    this.smoker,
    this.sleepQuality,
  });

  static const empty = UserProfile();

  /// BMI = weight (kg) / height (m)²  — same as in the survey.
  double? get bmi {
    if (heightCm == null || weightKg == null || heightCm! <= 0) return null;
    final double heightM = heightCm! / 100;
    return weightKg! / (heightM * heightM);
  }

  /// How many of the 7 questions are answered.
  int get answeredCount => [
    age,
    gender,
    bmi,
    stressLevel,
    activityHours,
    smoker,
    sleepQuality,
  ].where((answer) => answer != null).length;

  bool get isComplete => answeredCount == 7;

  /// The model's profile inputs. Unanswered ones use the typical value.
  SleepProfile toSleepProfile() {
    const typical = SleepProfile.placeholder;
    return SleepProfile(
      age: age?.toDouble() ?? typical.age,
      gender: gender ?? typical.gender,
      bmi: bmi ?? typical.bmi,
      stressLevel: stressLevel ?? typical.stressLevel,
      activityHours: activityHours ?? typical.activityHours,
      smoker: smoker ?? typical.smoker,
      sleepQuality: sleepQuality ?? typical.sleepQuality,
    );
  }

  /// Firestore fields. Enums are saved as text ("female", "medium", ...)
  /// so they are easy to read in the Firebase console.
  Map<String, dynamic> toMap() {
    return {
      'age': age,
      'gender': gender?.name,
      'heightCm': heightCm,
      'weightKg': weightKg,
      'stressLevel': stressLevel?.name,
      'activityHours': activityHours,
      'smoker': smoker,
      'sleepQuality': sleepQuality?.name,
    };
  }

  factory UserProfile.fromMap(Map<String, dynamic>? map) {
    if (map == null) return empty;

    T? byName<T extends Enum>(List<T> values, Object? name) {
      for (final value in values) {
        if (value.name == name) return value;
      }
      return null;
    }

    return UserProfile(
      age: (map['age'] as num?)?.toInt(),
      gender: byName(Gender.values, map['gender']),
      heightCm: (map['heightCm'] as num?)?.toDouble(),
      weightKg: (map['weightKg'] as num?)?.toDouble(),
      stressLevel: byName(StressLevel.values, map['stressLevel']),
      activityHours: (map['activityHours'] as num?)?.toDouble(),
      smoker: map['smoker'] as bool?,
      sleepQuality: byName(SleepQuality.values, map['sleepQuality']),
    );
  }
}
