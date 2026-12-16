// Predicts how many hours a user will sleep, using the Linear Regression
// model trained in Colab ("Combine (kaggle + aug train data) then split").
//
// The scaler was folded into the numbers in Colab, so this is one plain
// formula on raw values:
//   sleep = intercept + coef1 * input1 + coef2 * input2 + ... + coef9 * input9
//
// Source of every number below: ml/brewclock_model.json
// If you retrain the model, export a new JSON and replace the numbers here.

// ---- Text answers -> numbers (must match the codes used in training) ----

enum Gender { male, female, other }

enum SleepQuality { poor, fair, good, excellent }

enum StressLevel { low, medium, high }

extension GenderCode on Gender {
  double get code => switch (this) {
    Gender.male => 0,
    Gender.female => 1,
    Gender.other => 2,
  };
}

extension SleepQualityCode on SleepQuality {
  double get code => switch (this) {
    SleepQuality.poor => 0,
    SleepQuality.fair => 1,
    SleepQuality.good => 2,
    SleepQuality.excellent => 3,
  };
}

extension StressLevelCode on StressLevel {
  double get code => switch (this) {
    StressLevel.low => 0,
    StressLevel.medium => 1,
    StressLevel.high => 2,
  };
}

// ---- The 9 inputs the model needs ----

class SleepPredictionInput {
  final double age; // years
  final Gender gender;
  final double coffeeCups; // Coffee_Intake: cups per day
  final double caffeineMg; // Caffeine_mg: total mg per day
  final SleepQuality sleepQuality;
  final double bmi;
  final StressLevel stressLevel;
  final double activityHours; // Physical_Activity_Hours
  final bool smoker;

  const SleepPredictionInput({
    required this.age,
    required this.gender,
    required this.coffeeCups,
    required this.caffeineMg,
    required this.sleepQuality,
    required this.bmi,
    required this.stressLevel,
    required this.activityHours,
    required this.smoker,
  });

  /// The inputs as numbers, in the EXACT order the model was trained with.
  List<double> toFeatures() => [
    age, // Age
    gender.code, // Gender
    coffeeCups, // Coffee_Intake
    caffeineMg, // Caffeine_mg
    sleepQuality.code, // Sleep_Quality
    bmi, // BMI
    stressLevel.code, // Stress_Level
    activityHours, // Physical_Activity_Hours
    smoker ? 1 : 0, // Smoking
  ];
}

// ---- The model ----

class SleepPredictor {
  static const double _intercept = 4.115531583120184;

  // Same order as SleepPredictionInput.toFeatures()
  static const List<double> _coefficients = [
    0.0006869044967604862, // Age
    -0.012573153584172122, // Gender
    -0.40713447819073667, // Coffee_Intake
    0.004148469373361888, // Caffeine_mg
    1.4216432133123218, // Sleep_Quality
    -0.0023585296751912894, // BMI
    0.12706334325389015, // Stress_Level
    0.0052987390109546255, // Physical_Activity_Hours
    0.02281471571406067, // Smoking
  ];

  // Smallest and largest value of each input seen in training.
  // A straight-line model gives nonsense far outside this range,
  // so inputs are kept inside it.
  static const List<double> _min = [17, 0, 0, 0, 0, 13.67942273, 0, 0, 0];
  static const List<double> _max = [80, 2, 7.8, 742.2, 3, 44.75308642, 2, 15, 1];

  /// Average error on the test data (hours). Useful to show "± 28 min".
  static const double maeHours = 0.4600613435028674;

  /// Names of the inputs, in order, exactly as in training (and the Flask API).
  static const List<String> featureNames = [
    "Age",
    "Gender",
    "Coffee_Intake",
    "Caffeine_mg",
    "Sleep_Quality",
    "BMI",
    "Stress_Level",
    "Physical_Activity_Hours",
    "Smoking",
  ];

  /// The inputs as numbers, kept inside the training range.
  /// Used by both this formula and the Flask API, so both get the same inputs.
  static List<double> clampedFeatures(SleepPredictionInput input) {
    final features = input.toFeatures();
    return [
      for (int i = 0; i < features.length; i++)
        features[i].clamp(_min[i], _max[i]).toDouble(),
    ];
  }

  /// Predicted sleep in hours (on the phone, no internet needed).
  static double predictHours(SleepPredictionInput input) {
    final features = clampedFeatures(input);

    double sleep = _intercept;
    for (int i = 0; i < features.length; i++) {
      sleep += _coefficients[i] * features[i];
    }

    // Sleep can't be negative.
    return sleep < 0 ? 0 : sleep;
  }
}
