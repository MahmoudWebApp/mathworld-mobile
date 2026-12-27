import 'package:mathworld_mobile/models/daily_challenge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/utils/student_presentation.dart';
import 'package:mathworld_mobile/widgets/atlas_topic_card.dart';
import 'package:mathworld_mobile/screens/premium/current_grade_report_screen.dart';
import 'package:mathworld_mobile/screens/problems/problem_details_screen.dart';

void main(){
  test('a previously answered third problem leads the trail without changing resume IDs', () {
    final day = DailyChallenge.fromJson({
      'DateUtc':'2026-12-27','StageId':1,
      'Problems':[for(var id=1;id<=5;id++) {'Id':id,'IsAnswered':id==3,'IsSolved':id==3}],
    });
    expect(day.stations.map((p)=>p.id), [3,1,2,4,5]);
    expect(day.problems.map((p)=>p.id), [1,2,3,4,5]);
    expect(day.stations[day.completed].id, day.nextForSession(day, <int>{}));
  });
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
  testWidgets('solver hint panel is mounted only after explicit expansion',(tester)async{
    var builds=0;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:DeferredProblemHintSection(
      problemId:1,practiceScopeId:2,practiceCycleVersion:'fixture-cycle',isArabic:false,
      panelBuilder:(_){builds++;return const Text('Fixture hint controls');},
    ))));
    expect(builds,0);
    expect(find.text('Fixture hint controls'),findsNothing);
    await tester.tap(find.text('Hints'));
    await tester.pumpAndSettle();
    expect(builds,greaterThan(0));
    expect(find.text('Fixture hint controls'),findsOneWidget);
  });
  test('result gate permits only one current-scope dialog and allows reopening after dismissal',(){
    final gate=ProblemResultGate();
    expect(gate.tryOpen(routeCurrent:false,scopeCurrent:true),isFalse);
    expect(gate.tryOpen(routeCurrent:true,scopeCurrent:false),isFalse);
    expect(gate.tryOpen(routeCurrent:true,scopeCurrent:true),isTrue);
    expect(gate.tryOpen(routeCurrent:true,scopeCurrent:true),isFalse);
    gate.close();
    expect(gate.tryOpen(routeCurrent:true,scopeCurrent:true),isTrue);
    gate.close();
  });
  test('continuation gate blocks stale routes, stale scope and duplicate navigation',(){
    final gate=ProblemContinuationGate();
    expect(gate.tryStart(routeCurrent:false,scopeCurrent:true,ready:true),isFalse);
    expect(gate.tryStart(routeCurrent:true,scopeCurrent:false,ready:true),isFalse);
    expect(gate.tryStart(routeCurrent:true,scopeCurrent:true,ready:false),isFalse);
    expect(gate.tryStart(routeCurrent:true,scopeCurrent:true,ready:true),isTrue);
    expect(gate.tryStart(routeCurrent:true,scopeCurrent:true,ready:true),isFalse);
  });
  test('solve presentation uses only matching track and stage scope',(){
    final selection=<String,dynamic>{'StageId':1,'TrackId':2,
      'Track':{'Id':2,'StageId':1,'Code':'grade-2','Kind':'Grade'}};
    expect(problemPresentation(selection:selection,stageId:1,practiceScopeId:2,trackId:2),StudentPresentation.early);
    expect(problemPresentation(selection:selection,stageId:1,practiceScopeId:3,trackId:2),StudentPresentation.standard);
    expect(problemPresentation(selection:selection,stageId:2,practiceScopeId:2,trackId:2),StudentPresentation.standard);
  });
  testWidgets('inline continuation respects pending and exhausted server state',(tester)async{
    var advances=0,retries=0;
    Widget render({bool loading=false,bool error=false,bool exhausted=false,bool daily=false})=>MaterialApp(home:Scaffold(body:ProblemContinuationActions(ar:false,daily:daily,loading:loading,error:error,exhausted:exhausted,onNext:()=>advances++,onRetry:()=>retries++,onChallenge:()=>advances++)));
    final next=find.byKey(const ValueKey('problem-next-inline'));
    await tester.pumpWidget(render(loading:true));
    expect(tester.widget<FilledButton>(next).onPressed,isNull);
    await tester.pumpWidget(render(error:true));
    expect(tester.widget<FilledButton>(next).onPressed,isNull);
    await tester.tap(find.text('Retry loading the next problem'));
    expect(retries,1);
    await tester.pumpWidget(render(exhausted:true));
    expect(tester.widget<FilledButton>(next).onPressed,isNull);
    await tester.pumpWidget(render());
    await tester.tap(next);
    expect(advances,1);
    await tester.pumpWidget(render(daily:true));
    expect(next,findsNothing);
    await tester.tap(find.text('Continue challenge'));
    expect(advances,2);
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
    expect(find.descendant(of:action,matching:find.text('Continue')),findsOneWidget);
    final summary=find.byKey(const ValueKey('journey-summary'));
    expect(find.descendant(of:summary,matching:find.text('Grade two')),findsOneWidget);
    expect(find.descendant(of:summary,matching:find.text('10.0%')),findsOneWidget);
    expect(find.text('Let’s learn!'),findsNothing);
    expect(find.text('Resume practice you have already started.'),findsNothing);
    expect(tester.takeException(),isNull);
  });
  testWidgets('early Free journey retains a single verified recommendation and no protected metric',(tester)async{
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:CurrentGradeReportBody(
      report:{'Track':{'NameEn':'Grade two'},'TrackId':2,'StageId':1,
        'Solved':2,'ProblemsCount':30,'Points':7,
        'Categories':[
          {'CategoryId':3,'NameEn':'Unverified','Solved':0,'ProblemsCount':10,'Attempts':5,'IsLocked':false},
          {'CategoryId':2,'NameEn':'Locked','Solved':0,'ProblemsCount':10,'Attempts':3,'IsLocked':true,'AccessVerified':true},
          {'CategoryId':1,'NameEn':'Numbers','Solved':2,'ProblemsCount':10,'Attempts':3,'IsLocked':false,'AccessVerified':true},
        ]},
      ar:false,basic:true,presentation:StudentPresentation.early,onRefresh:()async{},
    ))));
    await tester.pumpAndSettle();
    final action=find.byKey(const ValueKey('journey-continue'));
    await tester.ensureVisible(action);
    final recommendation=find.byKey(const ValueKey('journey-recommendation'));
    expect(recommendation,findsOneWidget);
    expect(find.descendant(of:recommendation,matching:find.text('Numbers')),findsOneWidget);
    expect(find.descendant(of:action,matching:find.text('Continue')),findsOneWidget);
    expect(find.byKey(const ValueKey('journey-accuracy')),findsNothing);
    expect(tester.takeException(),isNull);
  });
  for(final (profile,label) in [(StudentPresentation.discovery,'Explore topic'),(StudentPresentation.independent,'Start practice')]){
    testWidgets('adaptive $profile topic keeps practice and skills independent',(tester)async{
      var opened=0,skills=0;
      Widget render(bool locked)=>MaterialApp(home:Scaffold(body:SizedBox(width:280,child:AtlasTopicCard(
        presentation:profile,artwork:const Icon(Icons.calculate),accent:Colors.purple,
        title:'Numbers',count:'20 problems',openLabel:label,skillsLabel:'View skills',restartLabel:'Restart topic',
        locked:locked,onOpen:()=>opened++,onSkills:()=>skills++,
      ))));
      await tester.pumpWidget(render(false));
      final action=find.byKey(const ValueKey('adaptive-practice-action'));
      expect(find.descendant(of:action,matching:find.text(label)),findsOneWidget);
      expect(tester.getSize(action).height,greaterThanOrEqualTo(48));
      await tester.tap(action);
      await tester.tap(find.byTooltip('View skills'));
      expect(opened,1);
      expect(skills,1);
      await tester.pumpWidget(render(true));
      expect(action,findsNothing);
      expect(tester.takeException(),isNull);
    });
  }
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
  testWidgets('compact Arabic topics use consistent titles and paired controls',(tester)async{
    var opened=0,skills=0;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:Directionality(
      textDirection:TextDirection.rtl,
      child:Align(alignment:Alignment.topCenter,child:SizedBox(width:150,child:AtlasTopicCard(
        presentation:StudentPresentation.early,artwork:const Icon(Icons.calculate),
        accent:Colors.purple,title:'الجمع والطرح والمسائل الحسابية',count:'20 مسألة',
        progressLabel:'5/20',progress:.25,openLabel:'تدرّب',skillsLabel:'عرض المهارات',
        restartLabel:'إعادة تدريب الفئة',onOpen:()=>opened++,onSkills:()=>skills++,
      ))),
    ))));
    final primary=find.byKey(const ValueKey('early-practice-action'));
    final secondary=find.byKey(const ValueKey('topic-skills-action'));
    final label = Theme.of(tester.element(primary)).textTheme.labelLarge;
    expect(tester.widget<FilledButton>(primary).style?.textStyle?.resolve({}), label);
    expect(tester.widget<OutlinedButton>(secondary).style?.textStyle?.resolve({}), label);
    expect(tester.getCenter(primary).dy,closeTo(tester.getCenter(secondary).dy,1));
    expect(tester.getSize(primary).width,closeTo(tester.getSize(secondary).width,1));
    expect(tester.widget<Text>(find.text('الجمع والطرح والمسائل الحسابية')).style?.fontSize,16);
    await tester.tap(primary);
    await tester.tap(secondary);
    expect(opened,1);
    expect(skills,1);
    expect(tester.takeException(),isNull);
  });

}
