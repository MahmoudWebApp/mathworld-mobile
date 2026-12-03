import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/widgets/student_math_scene.dart';

void main(){
  const paintKey=ValueKey('student-math-scene-paint');
  const touchKey=ValueKey('student-math-scene-touch');
  CustomPainter painter(WidgetTester tester)=>tester.widget<CustomPaint>(find.byKey(paintKey)).painter!;

  for(final kind in StudentMathSceneKind.values){
    testWidgets('Native math scene rotates and settles: $kind',(tester) async{
      await tester.pumpWidget(MaterialApp(home:Scaffold(body:Center(child:StudentMathScene(kind:kind,accent:Colors.pink)))));
      await tester.pumpAndSettle();
      final before=painter(tester);
      await tester.drag(find.byKey(touchKey),const Offset(45,0));
      await tester.pumpAndSettle();
      final after=painter(tester);
      expect(after.shouldRepaint(before),isTrue);
      await tester.pump(const Duration(seconds:1));
      expect(painter(tester),same(after),reason:'No repeating animation after interaction');
      expect(tester.takeException(),isNull);
    });
  }
  testWidgets('Native scene follows existing progress without a continuous animation',(tester) async{
    final progress=ValueNotifier<double?>(null);
    addTearDown(progress.dispose);
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:Center(child:
      ValueListenableBuilder<double?>(valueListenable:progress,builder:(context,value,child)=>
        StudentMathScene(kind:StudentMathSceneKind.journey,accent:Colors.pink,progress:value)),
    ))));
    await tester.pumpAndSettle();
    final unknown=painter(tester);
    progress.value=.4;
    await tester.pumpAndSettle();
    final partial=painter(tester);
    expect(partial.shouldRepaint(unknown),isTrue);
    progress.value=1;
    await tester.pumpAndSettle();
    final complete=painter(tester);
    expect(complete.shouldRepaint(partial),isTrue);
    await tester.pump(const Duration(seconds:1));
    expect(painter(tester),same(complete));
    expect(tester.takeException(),isNull);
  });
  testWidgets('Reduced motion keeps native scene static',(tester) async{
    await tester.pumpWidget(MaterialApp(home:MediaQuery(
      data:const MediaQueryData(disableAnimations:true),
      child:const Scaffold(body:Center(child:StudentMathScene(kind:StudentMathSceneKind.journey,accent:Colors.pink))),
    )));
    await tester.pumpAndSettle();
    final gesture=tester.widget<GestureDetector>(find.byKey(touchKey));
    expect(gesture.onHorizontalDragUpdate,isNull);
    expect(gesture.onDoubleTap,isNull);
    expect(tester.takeException(),isNull);
  });
}
