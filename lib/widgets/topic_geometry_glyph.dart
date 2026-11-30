import 'package:flutter/material.dart';

const _glyphs = <String,List<String>>{
  'calculus|derivative|integral|differential|limit|تفاضل|تكامل|اشتقاق|نهايات': ['5,27 27,27','8,30 8,5','8,25 13,24 17,20 21,13 25,3','11,28 26,9'],
  'statistics|probability|data analysis|إحصاء|احصاء|احتمال|بيانات': ['4,28 29,28','7,28 7,21 11,21 11,28','14,28 14,14 18,14 18,28','21,28 21,6 25,6 25,28'],
  'trigonometry|مثلثات|مثلثية': ['3,16 29,16','16,3 16,29','3,16 6,9 9,6 12,9 16,16 20,23 23,26 26,23 29,16'],
  'geometry|geometric|triangle|circle|area|perimeter|هندسة|هندسي|مثلث|دائرة|مساحة|محيط': ['16,4 29,27 3,27 16,4','16,4 16,27','16,24 19,24 19,27'],
  'algebra|equation|function|polynomial|inequalit|جبر|معادل|دوال|متباين|حدوديات': ['4,25 28,25','16,4 16,29','5,5 8,14 12,21 16,23 20,21 24,14 27,5'],
  'arithmetic|addition|subtraction|multiplication|division|fraction|number|جمع|طرح|ضرب|قسمة|كسور|أعداد|اعداد|حساب': ['5,8 13,8','9,4 9,12','20,8 28,8','4,20 12,28','12,20 4,28','20,24 28,24','24,19 24.1,19','24,29 24.1,29'],
};

List<String>? topicGeometryPaths(String name){
  for(final entry in _glyphs.entries){
    if(RegExp(entry.key,caseSensitive:false).hasMatch(name))return entry.value;
  }
  return null;
}
class TopicGeometryGlyph extends StatelessWidget {
  const TopicGeometryGlyph({super.key,required this.paths,required this.color,this.size=32});
  final List<String> paths;
  final Color color;
  final double size;
  @override Widget build(BuildContext context)=>ExcludeSemantics(child:SizedBox.square(dimension:size,child:CustomPaint(painter:_TopicGeometryPainter(paths,color))));
}
class _TopicGeometryPainter extends CustomPainter {
  const _TopicGeometryPainter(this.paths,this.color);
  final List<String> paths;
  final Color color;
  @override void paint(Canvas canvas,Size size){
    final scale=size.shortestSide/32;
    canvas.save();
    canvas.translate((size.width-32*scale)/2,(size.height-32*scale)/2);
    canvas.scale(scale);
    final pen=Paint()..color=color..strokeWidth=1.65..style=PaintingStyle.stroke..strokeCap=StrokeCap.round..strokeJoin=StrokeJoin.round;
    for(final line in paths){
      final points=line.split(' ').map((pair)=>pair.split(',').map(double.parse).toList()).toList();
      final path=Path()..moveTo(points.first[0],points.first[1]);
      for(final p in points.skip(1)){path.lineTo(p[0],p[1]);}
      canvas.drawPath(path,pen);
    }
    canvas.restore();
  }
  @override bool shouldRepaint(covariant _TopicGeometryPainter oldDelegate)=>oldDelegate.paths!=paths||oldDelegate.color!=color;
}
