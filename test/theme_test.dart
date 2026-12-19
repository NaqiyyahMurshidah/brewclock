import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:brewclock/theme/app_colors.dart';
import 'package:brewclock/theme/theme_controller.dart';
import 'package:brewclock/widgets/profile/appearance_settings.dart';

void main() {
  tearDown(() => AppColors.use(Brightness.dark));

  test('every colour comes from lib/theme (no hard-coded colours)', () {
    final offenders = <String>[];
    final pattern = RegExp(r'Color\(0x|(^|[^p])Colors\.(?!transparent)[a-z]');
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      if (file.path.contains('lib/theme/')) continue;
      final lines = file.readAsLinesSync();
      for (int i = 0; i < lines.length; i++) {
        final line = lines[i].trim();
        if (line.startsWith('//')) continue;
        if (pattern.hasMatch(line)) offenders.add('${file.path}:${i + 1}');
      }
    }
    expect(offenders, isEmpty, reason: 'Use AppColors instead');
  });

  test('AppColors follows Day and Night', () {
    AppColors.use(Brightness.light);
    expect(AppColors.background, AppColors.day.background);
    expect(AppColors.isDark, isFalse);

    AppColors.use(Brightness.dark);
    expect(AppColors.accent, AppColors.night.accent);
    expect(AppColors.isDark, isTrue);
  });

  testWidgets('choosing Day saves it and switches the colours', (tester) async {
    SharedPreferences.setMockInitialValues({'appearance_mode': 'night'});
    final controller = ThemeController.instance;
    await controller.load();
    expect(controller.mode, AppearanceMode.night);
    expect(AppColors.isDark, isTrue);

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: AppearanceSheet())),
    );
    await tester.tap(find.text('Day'));
    await tester.pump();

    expect(controller.mode, AppearanceMode.day);
    expect(controller.themeMode, ThemeMode.light);
    expect(AppColors.background, AppColors.day.background);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('appearance_mode'), 'day');

    await controller.setMode(AppearanceMode.night);
  });

  testWidgets('appearance sheet fits on a small phone', (tester) async {
    tester.view.physicalSize = const Size(960, 2400); // 320 px wide
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: AppearanceSheet())),
      ),
    );
    expect(find.text('Match phone'), findsOneWidget);
    expect(find.text('Day'), findsOneWidget);
    expect(find.text('Night'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
