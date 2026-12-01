import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/widgets/atlas_home_panel.dart';
import 'package:mathworld_mobile/widgets/mobile_section.dart';
import 'package:mathworld_mobile/widgets/practice_collection_header.dart';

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
        await tester.pumpWidget(MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
            child: Directionality(
              textDirection: direction,
              child: Scaffold(
                body: SingleChildScrollView(
                  child: PracticeCollectionHeader(
                    title: direction == TextDirection.rtl
                      ? 'المسائل المحلولة'
                      : 'Solved practice questions',
                    kicker: '05 / ∞',
                    accent: Colors.green,
                    icon: Icons.check_circle_outline,
                    count: 12345,
                    countLabel: direction == TextDirection.rtl
                      ? 'إجمالي المسائل المحلولة'
                      : 'Total solved questions',
                  ),
                ),
              ),
            ),
          ),
        ));
        await tester.pumpAndSettle();
        expect(find.byType(PracticeCollectionHeader), findsOneWidget);
        expect(find.text('12345'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
  testWidgets('Atlas panel preserves tappable Material surface', (tester) async {
    var taps = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: AtlasHomePanel(
          accent: Colors.deepPurple,
          index: '',
          showConstruction: false,
          child: ListTile(
            title: const Text('Continue'),
            onTap: () => taps++,
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(taps, 1);
    expect(tester.takeException(), isNull);
  });

  for (final reduced in [true, false]) {
    testWidgets('Brand heading settles without idle animation: $reduced', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: const Scaffold(body: AnimatedBrandHeading(title: 'Learning atlas')),
        ),
      ));
      await tester.pumpAndSettle(const Duration(milliseconds: 50),
        EnginePhase.sendSemanticsUpdate, const Duration(seconds: 2));
      expect(find.text('Learning atlas'), findsOneWidget);
      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(find.byType(TweenAnimationBuilder<double>), reduced ? findsNothing : findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

}
