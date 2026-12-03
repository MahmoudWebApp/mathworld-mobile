import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/config/app_routes.dart';
import 'package:mathworld_mobile/screens/auth/student_onboarding_gate.dart';
import 'package:mathworld_mobile/screens/premium/current_grade_report_screen.dart';
import 'package:mathworld_mobile/widgets/atlas_report_metrics.dart';
import 'package:mathworld_mobile/widgets/journey_world.dart';

void main() {
  testWidgets('Basic journey hides protected accuracy and exports', (tester) async {
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:CurrentGradeReportBody(
      ar:false,basic:true,onRefresh:() async {},exportActions:const Text('Protected export'),
      report:const {'Track':{'NameEn':'Grade seven'},'Solved':9,'ProblemsCount':142,'Points':90,'AccuracyPercent':71.4,'Categories':[]},
    ))));
    await tester.pumpAndSettle();
    expect(find.textContaining('9 / 142'),findsOneWidget);
    expect(find.byKey(const ValueKey('journey-accuracy')),findsNothing);
    expect(find.text('Protected export'),findsNothing);
    await tester.scrollUntilVisible(find.text('Advanced analytics and progress downloads are Premium features'),180);
    expect(tester.takeException(),isNull);
  });

  testWidgets('Free journey recommends only a started, verified unlocked station and preserves legacy scope', (tester) async {
    Object? opened;
    await tester.pumpWidget(MaterialApp(
      routes:{AppRoutes.problems:(context){
        opened=ModalRoute.of(context)?.settings.arguments;
        return const Scaffold(body:Text('Practice destination'));
      }},
      home:Scaffold(body:CurrentGradeReportBody(ar:false,basic:true,onRefresh:() async {},report:const {
        'StageId':2,'Track':{'NameEn':'Primary'},'Solved':3,'ProblemsCount':25,'Points':30,
        'Categories':[
          {'CategoryId':1,'NameEn':'New topic','Solved':0,'ProblemsCount':5,'Attempts':0,'IsLocked':false,'AccessVerified':true},
          {'CategoryId':2,'NameEn':'Locked topic','Solved':1,'ProblemsCount':5,'Attempts':3,'IsLocked':true,'AccessVerified':true},
          {'CategoryId':3,'NameEn':'Unknown topic','Solved':1,'ProblemsCount':5,'Attempts':2,'IsLocked':false,'AccessVerified':false},
          {'CategoryId':4,'NameEn':'Started topic','Solved':1,'ProblemsCount':5,'Attempts':2,'IsLocked':false,'AccessVerified':true},
          {'CategoryId':5,'NameEn':'Empty topic','Solved':0,'ProblemsCount':0,'Attempts':0,'IsLocked':false,'AccessVerified':true},
        ],
      })),
    ));
    await tester.pumpAndSettle();
    final recommendation=find.byKey(const ValueKey('journey-recommendation'));
    await tester.scrollUntilVisible(recommendation,120);
    expect(find.descendant(of:recommendation,matching:find.text('Started topic')),findsOneWidget);
    expect(find.byKey(const ValueKey('journey-sequence')),findsNothing);
    final first=find.byKey(const ValueKey('world-entry-1'));
    await tester.ensureVisible(first);
    expect(find.descendant(of:first,matching:find.text('New topic')),findsOneWidget);
    final world=find.byKey(const ValueKey('world-entry-4'));
    await tester.scrollUntilVisible(world,180);
    await tester.pumpAndSettle();
    final artwork=find.byKey(const ValueKey('world-art-4'));
    await tester.ensureVisible(artwork);
    await tester.pumpAndSettle();
    expect(artwork.hitTestable(),findsOneWidget);
    final dial=tester.widget<JourneyWorld>(artwork);
    expect(dial.progress, closeTo(.2, .0001));
    expect(dial.current,isTrue);
    expect(dial.locked,isFalse);
    await tester.tap(artwork);
    await tester.pumpAndSettle();
    expect(opened,{'categoryId':4,'stageId':2,'title':'Started topic'});
    Navigator.of(tester.element(find.text('Practice destination'))).pop();
    await tester.pumpAndSettle();
    opened=null;
    final button=find.byKey(const ValueKey('journey-continue'));
    await tester.ensureVisible(button);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    expect(button.hitTestable(),findsOneWidget);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(opened,{'categoryId':4,'stageId':2,'title':'Started topic'});
    expect(find.text('Practice destination'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });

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
      expect(find.textContaining('6 / 20'), findsOneWidget);
      await tester.scrollUntilVisible(find.text(ar?'محطات رحلتك':'Your discovery stations'), 180);
      expect(find.text(ar?'محطات رحلتك':'Your discovery stations'),findsOneWidget);
      await tester.scrollUntilVisible(find.text('80.0%'), 180);
      expect(find.text('80.0%'), findsOneWidget);
      expect(find.text(ar?'المحاولات الأخيرة':'Recent attempts'),findsNothing);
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
