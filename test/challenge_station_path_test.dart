import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/widgets/challenge_station_path.dart';
import 'package:mathworld_mobile/widgets/expedition_art.dart';

void main(){
  testWidgets('Ten practice stations remain readable and scrollable at 320px',(tester)async{
    tester.view.physicalSize=const Size(320,720);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:ChallengeStationPath(
      arabic:false,practice:true,states:List.generate(10,(i)=>i<3?ChallengeStationState.correct:i==3?ChallengeStationState.current:ChallengeStationState.upcoming),
    ))));
    expect(tester.getSize(find.byKey(const ValueKey('challenge-station-0'))).width,greaterThanOrEqualTo(36));
    expect(find.bySemanticsLabel('Question 4: Current'),findsOneWidget);
    final scroll=tester.widget<SingleChildScrollView>(find.byType(SingleChildScrollView));
    expect(scroll.scrollDirection,Axis.horizontal);
    await tester.drag(find.byType(SingleChildScrollView),const Offset(-200,0));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('challenge-station-9')).hitTestable(),findsOneWidget);
    expect(tester.takeException(),isNull);
  });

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
      final gates=find.byWidgetPredicate((w)=>w is CustomPaint&&w.painter is ExpeditionGatePainter);
      expect(gates,findsNWidgets(3));
      expect(tester.getTopLeft(gates.at(0)).dy,greaterThan(tester.getTopLeft(gates.at(1)).dy));
      expect(tester.getTopLeft(gates.at(1)).dy,greaterThan(tester.getTopLeft(gates.at(2)).dy));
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
        final second=tester.getCenter(find.byKey(const ValueKey('challenge-station-1')));
        expect(first.dy,greaterThan(second.dy));
        expect(find.byWidgetPredicate((w)=>w is CustomPaint&&w.painter is ExpeditionGatePainter),findsNWidgets(5));
        expect(ar?first.dx>last.dx:first.dx<last.dx,isTrue);
        expect(find.bySemanticsLabel(ar?'المسألة 3: الحالية':'Question 3: Current'),findsOneWidget);
        expect(find.byIcon(Icons.check_rounded),findsOneWidget);
        expect(find.byIcon(Icons.priority_high_rounded),findsOneWidget);
        expect(find.byIcon(Icons.play_arrow_rounded),findsOneWidget);
        expect(tester.takeException(),isNull);
      });
    }
  }
}
