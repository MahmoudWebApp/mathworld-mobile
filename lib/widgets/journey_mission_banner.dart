import 'package:flutter/material.dart';
import 'student_grid_header.dart';

/// Lightweight shared geometric introduction; no image assets or requests.
class JourneyMissionBanner extends StatelessWidget {
  const JourneyMissionBanner({super.key,required this.title,this.subtitle,required this.challenge,this.compact=false});
  final String title;
  final String? subtitle;
  final bool challenge,compact;
  @override
  Widget build(BuildContext context) => StudentGridHeader(
    title:title,subtitle:subtitle,compact:compact,
    color:challenge?const Color(0xFF991B1B):const Color(0xFF392064),
    accent:challenge?const Color(0xFFFECACA):const Color(0xFFD8B4FE),
    art:SizedBox(width:96,height:96,child:CustomPaint(painter:_MissionGeometry(challenge))),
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
