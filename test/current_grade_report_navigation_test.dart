import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/config/app_routes.dart';
import 'package:mathworld_mobile/screens/auth/student_onboarding_gate.dart';
import 'package:mathworld_mobile/screens/premium/current_grade_report_screen.dart';
import 'package:mathworld_mobile/widgets/rich_math_text.dart';
import 'package:mathworld_mobile/widgets/atlas_report_metrics.dart';

void main() {
  testWidgets('canonical and legacy report routes open the same gated screen',
      (tester) async {
    final routes = AppRoutes.getRoutes();
    expect(routes[AppRoutes.premiumReport], isNotNull);
    expect(routes[AppRoutes.premiumAnalytics],
        same(routes[AppRoutes.premiumReport]));

    await tester.pumpWidget(Builder(builder: (context) {
      for (final route in [AppRoutes.premiumReport, AppRoutes.premiumAnalytics]) {
        final page = routes[route]!(context);
        expect(page, isA<StudentOnboardingGate>());
        expect((page as StudentOnboardingGate).child,
            isA<CurrentGradeReportScreen>());
      }
      return const SizedBox.shrink();
    }));
  });
  for (final ar in [true, false]) {
    testWidgets('Populated grade report at 320px with large text: $ar', (tester) async {
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
          child: Directionality(
            textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
            child: Scaffold(
              body: CurrentGradeReportBody(
                ar: ar,
                onRefresh: () async {},
                report: {
                  'StageId': 1,
                  'Track': {'StageId': 1, 'NameAr': 'الصف الأول', 'NameEn': 'Grade one'},
                  'CompletionPercent': 30,
                  'Solved': 6,
                  'ProblemsCount': 20,
                  'AccuracyPercent': 80,
                  'Points': 60,
                  'Attempts': 10,
                  'Categories': <Map<String,dynamic>>[],
                  'RecentAttempts': <Map<String,dynamic>>[
                    {'TitleAr': r'احسب $x^2$', 'TitleEn': r'Calculate $x^2$', 'IsCorrect': true, 'PointsEarned': 10},
                  ],
                },
              ),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('30.0%'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('80.0%'), 180);
      expect(find.text('80.0%'), findsOneWidget);
      await tester.scrollUntilVisible(find.byType(RichMathText), 180);
      final math = tester.widget<RichMathText>(find.byType(RichMathText));
      expect(math.text, ar ? r'احسب $x^2$' : r'Calculate $x^2$');
      expect(find.text(math.text), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }


  for (final brightness in Brightness.values) {
    testWidgets('Report metrics distinguish unavailable from zero at large text $brightness', (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(brightness: brightness),
        home: MediaQuery(data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
          child: const Scaffold(body: Center(child: SizedBox(width: 280,child: Column(
            mainAxisSize: MainAxisSize.min,children: [
              AtlasReportMetric(label:'Recorded accuracy',value:'—',icon:Icons.insights,accent:Colors.deepPurple,compact:true),
              AtlasReportMetric(label:'Recorded attempts',value:'0',icon:Icons.history,accent:Colors.deepPurple,compact:true),
            ],
          ))))),
      ));
      expect(find.text('—'), findsOneWidget);
      expect(find.text('0'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
