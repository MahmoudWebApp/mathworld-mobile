import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/widgets/challenge_station_path.dart';

void main(){
  testWidgets('Exam journey shows actual phase without a score at 320px',(tester)async{
    tester.view.physicalSize=const Size(320,720);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for(final ar in [true,false]){
      await tester.pumpWidget(MaterialApp(home:MediaQuery(
        data:const MediaQueryData(textScaler:TextScaler.linear(1.5)),
        child:Directionality(textDirection:ar?TextDirection.rtl:TextDirection.ltr,
          child:Scaffold(body:Padding(padding:const EdgeInsets.all(24),child:ExamJourneyPath(phase:1,arabic:ar)))))));
      expect(find.bySemanticsLabel(ar?'حل المسائل، الحالية':'Solve, Current'),findsOneWidget);
      expect(find.bySemanticsLabel(ar?'اختيار الامتحان، مكتملة':'Choose, Completed'),findsOneWidget);
      expect(find.byIcon(Icons.check_rounded),findsOneWidget);
      expect(tester.takeException(),isNull);
    }
  });

  for(final ar in [true,false]){
    for(final dark in [true,false]){
      testWidgets('Connected stations fit 320px with enlarged text: $ar / $dark',(tester)async{
        tester.view.physicalSize=const Size(320,720);
        tester.view.devicePixelRatio=1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(MaterialApp(theme:ThemeData(brightness:dark?Brightness.dark:Brightness.light),home:MediaQuery(
          data:const MediaQueryData(textScaler:TextScaler.linear(1.5)),
          child:Directionality(textDirection:ar?TextDirection.rtl:TextDirection.ltr,
            child:Scaffold(body:Padding(padding:const EdgeInsets.all(32),child:ChallengeStationPath(arabic:ar,states:const [
              ChallengeStationState.correct,ChallengeStationState.review,ChallengeStationState.current,ChallengeStationState.upcoming,ChallengeStationState.upcoming,
            ])))),
        )));
        final first=tester.getCenter(find.byKey(const ValueKey('challenge-station-0')));
        final last=tester.getCenter(find.byKey(const ValueKey('challenge-station-4')));
        expect(ar?first.dx>last.dx:first.dx<last.dx,isTrue);
        expect(find.bySemanticsLabel(ar?'المسألة 3: الحالية':'Question 3: Current'),findsOneWidget);
        expect(find.byIcon(Icons.check_rounded),findsOneWidget);
        expect(find.byIcon(Icons.priority_high_rounded),findsOneWidget);
        expect(tester.takeException(),isNull);
      });
    }
  }
}
