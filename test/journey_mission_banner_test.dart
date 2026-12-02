import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/widgets/journey_mission_banner.dart';
import 'package:mathworld_mobile/widgets/student_grid_header.dart';

void main(){
  for(final ar in [true,false]){
    testWidgets('Compact practice title keeps the grid and fits large text $ar',(tester)async{
      tester.view.physicalSize=const Size(320,720);
      tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final title=ar?'الهندسة والقياس والمسائل التطبيقية':'Geometry, measurement and applied problems';
      await tester.pumpWidget(MaterialApp(home:MediaQuery(
        data:const MediaQueryData(textScaler:TextScaler.linear(1.5)),
        child:Directionality(textDirection:ar?TextDirection.rtl:TextDirection.ltr,
          child:Scaffold(body:Padding(padding:const EdgeInsets.all(16),child:StudentGridHeader(
            compact:true,title:title,color:const Color(0xFF302060),accent:const Color(0xFFC4B5FD),icon:Icons.calculate_outlined,
          )))),
      )));
      expect(find.text(title),findsOneWidget);
      expect(find.byWidgetPredicate((w)=>w is CustomPaint&&w.painter is StudentGridPainter),findsOneWidget);
      expect(tester.takeException(),isNull);
    });
  }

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
