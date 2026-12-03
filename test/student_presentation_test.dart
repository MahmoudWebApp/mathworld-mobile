import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/utils/student_presentation.dart';
import 'package:mathworld_mobile/widgets/atlas_topic_card.dart';
import 'package:mathworld_mobile/screens/premium/current_grade_report_screen.dart';

void main(){
  test('published metadata selects presentation, unknown stays standard',(){
    for(final (code,kind,stage,expected) in [
      ('grade-1','Grade',1,StudentPresentation.early),
      ('grade-3','grade',1,StudentPresentation.early),
      ('grade-4','grade',1,StudentPresentation.discovery),
      ('grade-6','grade',1,StudentPresentation.discovery),
      ('grade-7','grade',2,StudentPresentation.independent),
      ('grade-12','grade',3,StudentPresentation.independent),
      ('course-fixture','course',4,StudentPresentation.professional),
      ('grade-99','grade',1,StudentPresentation.standard),
      ('grade-1','course',1,StudentPresentation.standard),
      ('unknown','grade',1,StudentPresentation.standard),
    ]){
      expect(studentPresentation({'Code':code,'Kind':kind,'StageId':stage}),expected);
    }
    expect(studentPresentation({}),StudentPresentation.standard);
  });
  test('journey adapts only to matching report scope',(){
    final selection=<String,dynamic>{'StageId':1,'TrackId':2,
      'Track':{'Id':2,'StageId':1,'Code':'grade-2','Kind':'Grade'}};
    expect(journeyPresentation(selection,1,2),StudentPresentation.early);
    expect(journeyPresentation(selection,1,3),StudentPresentation.standard);
    expect(journeyPresentation(selection,2,2),StudentPresentation.standard);
    expect(journeyPresentation(null,1,2),StudentPresentation.standard);
  });
  testWidgets('early journey keeps actual progress and one direct recommendation',(tester)async{
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:CurrentGradeReportBody(
      report:{'Track':{'NameEn':'Grade two'},'TrackId':2,'StageId':1,
        'Solved':2,'ProblemsCount':20,'Points':7,
        'Categories':[{'CategoryId':1,'NameEn':'Numbers','Solved':2,'ProblemsCount':20,'Attempts':3}]},
      ar:false,presentation:StudentPresentation.early,onRefresh:()async{},
    ))));
    await tester.pumpAndSettle();
    final action=find.byKey(const ValueKey('journey-continue'));
    await tester.ensureVisible(action);
    expect(find.descendant(of:action,matching:find.text('Practise')),findsOneWidget);
    expect(find.text('Keep learning!'),findsOneWidget);
    expect(find.text('Resume practice you have already started.'),findsNothing);
    expect(tester.takeException(),isNull);
  });
  testWidgets('early topic has large direct practice action and retains skills',(tester)async{
    var opens=0,skills=0;
    Widget render({bool locked=false,bool available=true})=>MaterialApp(home:Scaffold(body:Align(
      alignment:Alignment.topCenter,child:SizedBox(width:320,child:AtlasTopicCard(
        presentation:StudentPresentation.early,artwork:const Icon(Icons.calculate),
        accent:Colors.purple,title:'Numbers',count:'20 problems',progressLabel:'2/20',progress:.1,
        openLabel:'Practise',skillsLabel:'View skills',restartLabel:'Restart topic',
        locked:locked,onOpen:available?()=>opens++:null,onSkills:()=>skills++,
      )),
    )));
    await tester.pumpWidget(render());
    final primary=find.byKey(const ValueKey('early-practice-action'));
    expect(primary,findsOneWidget);
    expect(tester.getSize(primary).height,greaterThanOrEqualTo(48));
    await tester.tap(primary);
    await tester.tap(find.byTooltip('View skills'));
    expect(opens,1);
    expect(skills,1);
    await tester.pumpWidget(render(available:false));
    expect(tester.widget<FilledButton>(primary).onPressed,isNull);
    await tester.pumpWidget(render(locked:true));
    expect(primary,findsNothing);
    expect(tester.takeException(),isNull);
  });
}
