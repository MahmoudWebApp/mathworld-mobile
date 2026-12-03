import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/config/app_routes.dart';
import 'package:mathworld_mobile/models/daily_challenge.dart';
import 'package:mathworld_mobile/screens/home/home_screen.dart';
import 'package:mathworld_mobile/widgets/challenge_station_path.dart';
import 'package:mathworld_mobile/widgets/journey_milestone.dart';

void main(){
  for(final ar in [true,false]){
    testWidgets('empty daily card has only journey action, ar=$ar',(tester)async{
      tester.view.physicalSize=const Size(320,640);
      tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var opened=0;
      await tester.pumpWidget(MaterialApp(
        locale:Locale(ar?'ar':'en'),
        supportedLocales:const [Locale('ar'),Locale('en')],
        localizationsDelegates:GlobalMaterialLocalizations.delegates,
        routes:{AppRoutes.premiumReport:(_)=>const Scaffold(body:Text('JOURNEY FIXTURE'))},
        home:Builder(builder:(context)=>MediaQuery(
          data:MediaQuery.of(context).copyWith(textScaler:const TextScaler.linear(1.3),disableAnimations:true),
          child:Scaffold(body:SingleChildScrollView(child:DailyPracticeCard(
            ar:ar,
            challenge:DailyChallenge.fromJson({'DateUtc':'2026-12-03','StageId':1,'Total':5,'Problems':[]}),
            onOpen:(_)=>opened++,
          ))),
        )),
      ));
      await tester.pumpAndSettle();
      expect(find.text('0 / 0'),findsNothing);
      expect(find.byType(ChallengeStationPath),findsNothing);
      expect(find.byType(JourneyMilestone),findsNothing);
      expect(find.byKey(const ValueKey('daily-challenge-primary')),findsNothing);
      final action=find.byType(FilledButton);
      expect(action,findsOneWidget);
      expect(find.descendant(of:action,matching:find.text(ar?'تابع رحلتك':'Continue your journey')),findsOneWidget);
      expect(tester.getSize(action).height,greaterThanOrEqualTo(48));
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(find.text('JOURNEY FIXTURE'),findsOneWidget);
      expect(opened,0);
      expect(tester.takeException(),isNull);
    });
  }
}
