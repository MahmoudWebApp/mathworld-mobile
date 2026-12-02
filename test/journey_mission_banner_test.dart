import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/widgets/journey_mission_banner.dart';

void main(){
  for(final ar in [true,false]){
    for(final challenge in [true,false]){
      testWidgets('Geometric mission fits narrow screen with large text: $ar / $challenge',(tester)async{
        tester.view.physicalSize=const Size(320,720);
        tester.view.devicePixelRatio=1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final title=ar?'رحلة اكتشاف قدراتك':'Discover your abilities';
        final subtitle=ar?'اختر ما تريد اختباره وانطلق نحو إنجاز جديد.':'Choose what to explore and begin a new achievement.';
        await tester.pumpWidget(MaterialApp(home:MediaQuery(
          data:const MediaQueryData(textScaler:TextScaler.linear(1.5)),
          child:Directionality(textDirection:ar?TextDirection.rtl:TextDirection.ltr,
            child:Scaffold(body:Padding(padding:const EdgeInsets.all(16),child:JourneyMissionBanner(title:title,subtitle:subtitle,challenge:challenge)))),
        )));
        expect(find.text(title),findsOneWidget);
        expect(find.text(subtitle),findsOneWidget);
        expect(tester.takeException(),isNull);
      });
    }
  }
}
