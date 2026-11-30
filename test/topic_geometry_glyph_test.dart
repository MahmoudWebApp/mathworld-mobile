import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/widgets/glass_card.dart';
import 'package:mathworld_mobile/widgets/topic_geometry_glyph.dart';

void main(){
  testWidgets('Atlas card corner preserves compact layout and tap in both directions',(tester)async{
    for(final direction in [TextDirection.ltr,TextDirection.rtl]){
      var taps=0;
      await tester.pumpWidget(MaterialApp(home:Directionality(textDirection:direction,child:Scaffold(body:Center(child:SizedBox(width:160,height:64,child:GlassCard(padding:EdgeInsets.zero,onTap:()=>taps++,child:const Center(child:Text('Atlas')))))))));
      final card=find.byType(GlassCard);
      expect(tester.getSize(card),const Size(160,64));
      final paints=tester.widgetList<CustomPaint>(find.descendant(of:card,matching:find.byType(CustomPaint)));
      expect(paints.any((paint)=>paint.foregroundPainter!=null),isTrue);
      await tester.tap(find.text('Atlas'));
      await tester.pumpAndSettle();
      expect(taps,1);
      expect(tester.takeException(),isNull);
    }
  });
  test('Stable category IDs resolve to the documented glyph groups',(){
    const expected = <int,String>{
  1: 'arithmetic',
  33: 'arithmetic',
  2: 'algebra',
  6: 'algebra',
  9: 'algebra',
  3: 'geometry',
  8: 'geometry',
  34: 'geometry',
  4: 'probability',
  12: 'probability',
  85: 'probability',
  5: 'numberTheory',
  83: 'numberTheory',
  7: 'ratio',
  21: 'ratio',
  10: 'trigonometry',
  11: 'calculus',
  13: 'calculus',
  15: 'calculus',
  16: 'calculus',
  14: 'matrix',
  22: 'statistics',
  35: 'statistics',
  89: 'statistics',
  23: 'sequence',
  36: 'sequence',
  24: 'discrete',
  81: 'placeValue',
  82: 'measurement',
  84: 'inequality',
  86: 'exponential',
  87: 'vector',
  88: 'analytic',
  90: 'numerical',
  91: 'optimization',
    };
    for(final entry in expected.entries){
      expect(topicGeometryKind(entry.key),entry.value);
      expect(topicGeometryPaths(entry.key),isNotEmpty);
    }
    expect(topicGeometryPaths(999999),isNull);
  });
  testWidgets('Geometry paints at compact icon sizes',(tester)async{
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:Row(children:[
      for(final id in [2,3,22,11,10,21])
        TopicGeometryGlyph(paths:topicGeometryPaths(id)!,color:Colors.purple,size:32),
    ]))));
    expect(tester.takeException(),isNull);
    expect(find.byType(TopicGeometryGlyph),findsNWidgets(6));
  });
}
