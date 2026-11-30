import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/widgets/topic_geometry_glyph.dart';

void main(){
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
