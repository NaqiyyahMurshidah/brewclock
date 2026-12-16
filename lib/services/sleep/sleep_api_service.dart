// Asks the Flask server (backend/app.py) for a sleep prediction.
//
//   App  --POST /predict {"Age": 22, ...}-->  Flask (model.pkl + scaler.pkl)
//   App  <--{"sleep_hours": 7.05}-----------  Flask
//
// Returns null if the server can't be reached, so the app can fall back to
// the built-in formula (SleepPredictor) and still show a prediction.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'sleep_predictor.dart';

class SleepApiService {
  /// The online Flask server on Render (used by default).
  static const String renderUrl = 'https://brewclock.onrender.com';

  /// Where the Flask server is.
  /// - Default: the Render server above, so a plain `flutter run` uses it.
  /// - To test a server running on your Mac (python3 app.py) instead:
  ///     Android emulator:  flutter run --dart-define=SLEEP_API_URL=http://10.0.2.2:5001
  ///     iOS simulator:     flutter run --dart-define=SLEEP_API_URL=http://127.0.0.1:5001
  static String get baseUrl {
    const String fromBuild = String.fromEnvironment('SLEEP_API_URL');
    return fromBuild.isNotEmpty ? fromBuild : renderUrl;
  }

  static const Duration _timeout = Duration(seconds: 5);

  /// The HTTP client. Tests replace it with a fake server.
  @visibleForTesting
  static http.Client client = http.Client();

  @visibleForTesting
  static void clearCache() => _cache.clear();

  // Screens rebuild often (every Firestore update). Remember answers so the
  // same inputs are only sent to the server once.
  static final Map<String, Future<double?>> _cache = {};

  static Future<double?> predictHours(SleepPredictionInput input) {
    final List<double> features = SleepPredictor.clampedFeatures(input);
    final String key = features.join(',');

    if (_cache.length > 50) _cache.clear();
    return _cache.putIfAbsent(key, () => _request(features, key));
  }

  static Future<double?> _request(List<double> features, String key) async {
    final Map<String, double> body = {
      for (int i = 0; i < features.length; i++)
        SleepPredictor.featureNames[i]: features[i],
    };

    try {
      final response = await client
          .post(
            Uri.parse('$baseUrl/predict'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(_timeout);

      if (response.statusCode != 200) {
        debugPrint('Sleep API error ${response.statusCode}: ${response.body}');
        _cache.remove(key); // try again next time
        return null;
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return (data['sleep_hours'] as num).toDouble();
    } catch (error) {
      // No internet, server off, timeout...
      debugPrint('Sleep API not reachable at $baseUrl: $error');
      _cache.remove(key); // try again next time
      return null;
    }
  }
}
