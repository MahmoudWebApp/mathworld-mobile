import 'package:flutter/material.dart';

/// Lightweight shared geometric introduction; no image assets or requests.
class JourneyMissionBanner extends StatelessWidget {
  const JourneyMissionBanner({super.key,required this.title,required this.subtitle,required this.challenge});
  final String title,subtitle;
  final bool challenge;
  @override
  Widget build(BuildContext context) => Container(
    color:challenge?const Color(0xFF641A2B):const Color(0xFF251747),
    padding:const EdgeInsets.all(20),
    child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Center(child:SizedBox(width:96,height:96,child:CustomPaint(painter:_MissionGeometry(challenge)))),
      const SizedBox(height:12),
      Text(title,style:Theme.of(context).textTheme.titleLarge?.copyWith(color:Colors.white,fontWeight:FontWeight.w800)),
      const SizedBox(height:8),
      Text(subtitle,style:Theme.of(context).textTheme.bodyMedium?.copyWith(color:const Color(0xFFF3E8FF))),
    ]),
  );
}

class _MissionGeometry extends CustomPainter {
  const _MissionGeometry(this.challenge);
  final bool challenge;
  @override
  void paint(Canvas canvas,Size size){
    final c=size.center(Offset.zero),r=size.width/2;
    final line=Paint()..color=(challenge?const Color(0xFFFCA5A5):const Color(0xFFC4B5FD))..strokeWidth=1.5..style=PaintingStyle.stroke;
    final accent=Paint()..color=const Color(0xFFF5C518);
    canvas.drawCircle(c,r*.91,line);
    if(challenge){
      canvas.drawCircle(c,r*.65,line);
      canvas.drawCircle(c,r*.36,line);
      final arrow=Path()..moveTo(c.dx-r*.45,c.dy+r*.45)..lineTo(c.dx+r*.48,c.dy-r*.48)..lineTo(c.dx+r*.13,c.dy-r*.48)..moveTo(c.dx+r*.48,c.dy-r*.48)..lineTo(c.dx+r*.48,c.dy-r*.13);
      canvas.drawPath(arrow,line..strokeWidth=3);
      canvas.drawCircle(c,4,accent);
    }else{
      final route=Path()..moveTo(c.dx-r*.62,c.dy+r*.5)..lineTo(c.dx-r*.25,c.dy+r*.5)..lineTo(c.dx-r*.25,c.dy+r*.12)..lineTo(c.dx+r*.12,c.dy+r*.12)..lineTo(c.dx+r*.12,c.dy-r*.25)..lineTo(c.dx+r*.49,c.dy-r*.25)..lineTo(c.dx+r*.49,c.dy-r*.62);
      canvas.drawPath(route,line..strokeWidth=3);
      canvas.drawCircle(Offset(c.dx+r*.49,c.dy-r*.62),5,accent);
    }
  }
  @override
  bool shouldRepaint(covariant _MissionGeometry oldDelegate)=>oldDelegate.challenge!=challenge;
}
