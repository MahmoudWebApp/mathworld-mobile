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
  test('Known Arabic and English subjects resolve to matching geometry',(){
    for(final pair in const [['Algebra','الجبر'],['Geometry','الهندسة'],['Statistics','الإحصاء'],['Calculus','التفاضل'],['Trigonometry','المثلثات'],['Fractions','الكسور']]){
      expect(topicGeometryPaths(pair[0]),isNotNull);
      expect(topicGeometryPaths(pair[0]),same(topicGeometryPaths(pair[1])));
    }
    expect(topicGeometryPaths('Unclassified'),isNull);
  });
  testWidgets('Geometry paints at compact icon sizes',(tester)async{
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:Row(children:[
      for(final name in ['Algebra','Geometry','Statistics','Calculus','Trigonometry','Fractions'])
        TopicGeometryGlyph(paths:topicGeometryPaths(name)!,color:Colors.purple,size:32),
    ]))));
    expect(tester.takeException(),isNull);
    expect(find.byType(TopicGeometryGlyph),findsNWidgets(6));
  });
}
