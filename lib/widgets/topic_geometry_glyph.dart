import 'package:flutter/material.dart';

// Stable category IDs from the bank reconciliation catalog; unknown IDs retain their artwork.
const _categoryKinds = <int,String>{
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
const _glyphs = <String,List<String>>{
  'arithmetic': ['5,8 13,8','9,4 9,12','20,8 28,8','4,20 12,28','12,20 4,28','20,24 28,24','24,19 24.1,19','24,29 24.1,29'],
  'algebra': ['4,25 28,25','16,4 16,29','5,5 8,14 12,21 16,23 20,21 24,14 27,5'],
  'geometry': ['16,4 29,27 3,27 16,4','16,4 16,27','16,24 19,24 19,27'],
  'probability': ['4,4 28,4 28,28 4,28 4,4','9,9 9.1,9','23,9 23.1,9','16,16 16.1,16','9,23 9.1,23','23,23 23.1,23'],
  'numberTheory': ['3,19 29,19','5,16 5,22','12,16 12,22','19,16 19,22','26,16 26,22','5,12 12,6 19,12 26,6'],
  'ratio': ['5,8 27,8','5,24 27,24','5,5 5,11','12,5 12,11','19,5 19,11','27,5 27,11','5,21 5,27','16,21 16,27','27,21 27,27'],
  'trigonometry': ['3,16 29,16','16,3 16,29','3,16 6,9 9,6 12,9 16,16 20,23 23,26 26,23 29,16'],
  'calculus': ['5,27 27,27','8,30 8,5','8,25 13,24 17,20 21,13 25,3','11,28 26,9'],
  'matrix': ['9,5 5,5 5,27 9,27','23,5 27,5 27,27 23,27','11,10 11.1,10','21,10 21.1,10','11,16 11.1,16','21,16 21.1,16','11,22 11.1,22','21,22 21.1,22'],
  'statistics': ['4,28 29,28','7,28 7,21 11,21 11,28','14,28 14,14 18,14 18,28','21,28 21,6 25,6 25,28'],
  'sequence': ['4,27 29,27','5,27 5,5','7,22 7.1,22','12,17 12.1,17','17,13 17.1,13','22,10 22.1,10','27,8 27.1,8','5,6 29,6'],
  'discrete': ['6,6 16,16 26,6','6,26 16,16 26,26','6,6 6,26','26,6 26,26','6,6 6.1,6','16,16 16.1,16','26,6 26.1,6','6,26 6.1,26','26,26 26.1,26'],
  'placeValue': ['4,6 28,6 28,26 4,26 4,6','12,6 12,26','20,6 20,26','4,14 28,14','8,18 8,23','15,18 17,18 17,21 15,23 17,23','23,18 25,18 25,23 23,23'],
  'measurement': ['4,9 28,9 28,23 4,23 4,9','8,9 8,16','12,9 12,13','16,9 16,16','20,9 20,13','24,9 24,16'],
  'inequality': ['3,25 29,25','7,28 7,4','8,20 26,6','10,22 27,22','15,17 27,17','21,12 27,12'],
  'exponential': ['4,26 28,26','7,29 7,4','8,25 12,24 16,22 20,18 24,12 27,4'],
  'vector': ['4,27 28,27','4,27 4,4','4,27 24,7 17,7','24,7 24,14','4,27 17,17 11,17','17,17 17,23'],
  'analytic': ['3,16 29,16','16,3 16,29','6,25 25,6','9,22 9,16 16,16','22,9 22.1,9'],
  'numerical': ['4,27 28,27','6,29 6,4','6,24 12,16 18,10 24,6','6,24 12,24 12,16 18,16 18,10 24,10 24,6'],
  'optimization': ['4,26 28,26','7,29 7,4','8,7 13,18 17,22 21,18 26,7','17,22 17,26','13,22 21,22'],
};

String? topicGeometryKind(int categoryId)=>_categoryKinds[categoryId];
List<String>? topicGeometryPaths(int categoryId)=>_glyphs[topicGeometryKind(categoryId)];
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
