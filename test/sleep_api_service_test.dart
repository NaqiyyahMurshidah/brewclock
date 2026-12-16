import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:brewclock/services/sleep/sleep_api_service.dart';
import 'package:brewclock/services/sleep/sleep_prediction_service.dart';
import 'package:brewclock/services/sleep/sleep_predictor.dart';

void main() {
  setUp(SleepApiService.clearCache);

  test('sends the 9 inputs by name and uses the server answer', () async {
    Map<String, dynamic>? sent;
    SleepApiService.client = MockClient((request) async {
      expect(request.url.toString(), 'https://brewclock.onrender.com/predict');
      sent = jsonDecode(request.body) as Map<String, dynamic>;
      return http.Response(jsonEncode({'sleep_hours': 6.5}), 200);
    });

    final result = await SleepPredictionService.predictOnline(
      coffeeLogs: const [],
      sleepGoalHours: 8,
    );

    expect(sent!.keys.toList(), SleepPredictor.featureNames);
    expect(result.fromServer, isTrue);
    expect(result.predictedHours, 6.5);
    expect(result.score, 81); // 6.5 / 8
  });

  test('falls back to the built-in formula when the server is down', () async {
    SleepApiService.client = MockClient((request) async {
      throw http.ClientException('Connection refused');
    });

    final online = await SleepPredictionService.predictOnline(
      coffeeLogs: const [],
      sleepGoalHours: 8,
    );
    final offline = SleepPredictionService.predict(
      coffeeLogs: const [],
      sleepGoalHours: 8,
    );

    expect(online.fromServer, isFalse);
    expect(online.predictedHours, offline.predictedHours);
  });

  test('falls back when the server sends an error', () async {
    SleepApiService.client = MockClient(
      (request) async => http.Response('{"error": "Missing inputs."}', 400),
    );

    final result = await SleepPredictionService.predictOnline(
      coffeeLogs: const [],
      sleepGoalHours: 8,
    );
    expect(result.fromServer, isFalse);
  });
}
