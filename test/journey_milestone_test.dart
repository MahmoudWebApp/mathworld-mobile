import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/widgets/journey_milestone.dart';

void main(){
  testWidgets('Only confirmed completion displays a milestone; scope changes remain static',(tester)async{
    Future<void> show(String scope,bool complete,{bool passed=true,bool reduced=false})=>tester.pumpWidget(MaterialApp(home:MediaQuery(
      data:MediaQueryData(disableAnimations:reduced),
      child:Scaffold(body:JourneyMilestone(scope:scope,complete:complete,kind:JourneyMilestoneKind.exam,arabic:false,passed:passed)))));
    await show('exam-1',false);
    expect(find.byKey(const ValueKey('journey-milestone')),findsNothing);
    await show('exam-1',true);
    await tester.pumpAndSettle();
    expect(find.text('Achievement milestone'),findsOneWidget);
    await show('exam-2',true,passed:false);
    expect(find.text('Assessment completed'),findsOneWidget);
    expect(find.text('Achievement milestone'),findsNothing);
    await show('exam-3',false,reduced:true);
    await show('exam-3',true,reduced:true);
    expect(find.byType(TweenAnimationBuilder<double>),findsNothing);
    expect(tester.takeException(),isNull);
  });
}
