import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/widgets/math_background.dart';

void main() {
  testWidgets('Atlas motion settles and never blocks content taps', (tester) async {
    var taps=0;
    for (final dark in [false,true]) {
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(brightness:dark?Brightness.dark:Brightness.light),
        home: Scaffold(body:MathBackground(child:Center(child:TextButton(
          onPressed:()=>taps++,child:const Text('Continue'),
        )))),
      ));
      await tester.pump(const Duration(milliseconds:500));
      expect(tester.takeException(),isNull);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(tester.binding.hasScheduledFrame,isFalse);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }
    expect(taps,2);
  });

  testWidgets('Atlas honors disabled animations from the first frame', (tester) async {
    await tester.pumpWidget(MaterialApp(home:MediaQuery(
      data:const MediaQueryData(size:Size(390,844),disableAnimations:true),
      child:const Scaffold(body:MathBackground(child:Center(child:Text('Static')))),
    )));
    await tester.pumpAndSettle();
    expect(find.text('Static'),findsOneWidget);
    expect(tester.binding.hasScheduledFrame,isFalse);
    expect(tester.takeException(),isNull);
  });
}
