import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/widgets/atlas_home_panel.dart';

void main() {
  for (final direction in TextDirection.values) {
    for (final brightness in Brightness.values) {
      testWidgets('Atlas panel at 320px, $direction, $brightness', (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
            child: Directionality(
              textDirection: direction,
              child: Scaffold(
                body: SingleChildScrollView(
                  child: AtlasHomePanel(
                    accent: Colors.deepPurple,
                    index: '01 / ∞',
                    child: Text(direction == TextDirection.rtl
                      ? 'تابع التعلم وتقدمك الدراسي'
                      : 'Continue learning and review progress'),
                  ),
                ),
              ),
            ),
          ),
        ));
        await tester.pumpAndSettle();
        expect(find.byType(AtlasHomePanel), findsOneWidget);
        expect(find.text('01 / ∞'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
