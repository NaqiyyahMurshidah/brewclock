import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:brewclock/widgets/auth/auth_card.dart';

void main() {
  for (final compact in [false, true]) {
    testWidgets('logo shows the star image (compact: $compact)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(960, 1200); // 320 px wide
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: Center(child: BrewClockLogo(compact: compact))),
        ),
      );
      await tester.pumpAndSettle();

      final image = tester.widget<Image>(find.byType(Image));
      expect((image.image as AssetImage).assetName, BrewClockLogo.asset);
      expect(find.text('BrewClock'), findsOneWidget);
      expect(tester.takeException(), isNull); // asset loads, nothing overflows
    });
  }
}
