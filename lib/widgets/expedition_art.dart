import 'package:flutter/material.dart';

/// Deterministic mathematical scenery, kept separate from student result data.
class ExpeditionScenery extends CustomPainter{
  const ExpeditionScenery({required this.exam,required this.count,required this.rtl});
  final bool exam,rtl;
  final int count;
  @override void paint(Canvas canvas,Size size){
    final rect=Offset.zero&size;
    final hue=exam?const Color(0xFFC5A6FF):const Color(0xFFFF9AA7);
    canvas.drawRect(rect,Paint()..color=(exam?const Color(0xFF201433):const Color(0xFF251426)));
    canvas.drawRect(rect,Paint()..shader=RadialGradient(center:const Alignment(.55,-.65),radius:1.1,colors:[exam?const Color(0x88633B9A):const Color(0x8874233C),Colors.transparent]).createShader(rect));
    final grid=Paint()..color=hue.withValues(alpha:.07)..strokeWidth=1;
    for(double x=0;x<size.width;x+=24){canvas.drawLine(Offset(x,0),Offset(x,size.height),grid);}
    for(double y=0;y<size.height;y+=24){canvas.drawLine(Offset(0,y),Offset(size.width,y),grid);}
    canvas.save();
    if(rtl){canvas.translate(size.width,0);canvas.scale(-1,1);}
    final w=size.width,h=size.height;
    final line=Paint()..color=hue.withValues(alpha:.22)..style=PaintingStyle.stroke..strokeWidth=1.2;
    final mountains=Path()..moveTo(0,h*.86)..lineTo(w*.22,h*.28)..lineTo(w*.42,h*.84)..lineTo(w*.64,h*.14)..lineTo(w*.84,h*.72)..lineTo(w,h*.31);
    canvas.drawPath(mountains,line);
    for(var i=0;i<4;i++){canvas.drawOval(Rect.fromCenter(center:Offset(w*(.1+i*.27),h*(.82-i%2*.25)),width:w*.18,height:h*.16),line);}
    if(count>0){
      final pts=List.generate(count,(i)=>Offset(w*(i+.5)/count,exam?h*(.66-i*.16):h*(i.isEven ? .55 : .39)));
      final route=Path()..moveTo(pts.first.dx,pts.first.dy);
      for(var i=1;i<pts.length;i++){final a=pts[i-1],b=pts[i],mid=(a.dx+b.dx)/2;route.cubicTo(mid,a.dy,mid,b.dy,b.dx,b.dy);}
      canvas.drawPath(route,Paint()..color=hue.withValues(alpha:.15)..style=PaintingStyle.stroke..strokeWidth=8);
      final dash=Paint()..color=hue.withValues(alpha:.65)..style=PaintingStyle.stroke..strokeWidth=2..strokeCap=StrokeCap.round;
      for(final m in route.computeMetrics()){for(double d=0;d<m.length;d+=12){canvas.drawPath(m.extractPath(d,(d+4).clamp(0.0,m.length).toDouble()),dash);}}
    }
    canvas.restore();
  }
  @override bool shouldRepaint(covariant ExpeditionScenery old)=>exam!=old.exam||count!=old.count||rtl!=old.rtl;
}

/// A red portal or one of the three exam structures. No scores in the artwork.
class ExpeditionGatePainter extends CustomPainter{
  const ExpeditionGatePainter({required this.index,required this.exam,required this.ink,required this.current});
  final int index;
  final bool exam,current;
  final Color ink;
  @override void paint(Canvas canvas,Size size){
    canvas.save();canvas.scale(size.width/100,size.height/106);
    final pen=Paint()..color=ink..style=PaintingStyle.stroke..strokeWidth=1.4..strokeJoin=StrokeJoin.round;
    void poly(List<Offset> pts,{Color? fill,bool closed=true}){
      final p=Path()..moveTo(pts.first.dx,pts.first.dy);
      for(final pt in pts.skip(1)){p.lineTo(pt.dx,pt.dy);}
      if(closed)p.close();
      if(fill!=null)canvas.drawPath(p,Paint()..color=fill);
      canvas.drawPath(p,pen);
    }
    poly(const [Offset(5,81),Offset(50,61),Offset(95,81),Offset(50,103)],fill:const Color(0xFF24152E));
    poly(const [Offset(5,81),Offset(5,88),Offset(50,105),Offset(95,88),Offset(95,81)],closed:false);
    if(!exam){
      if(current){
        canvas.drawOval(const Rect.fromLTWH(8,1,84,86),Paint()..color=const Color(0xFFFF9BAC).withValues(alpha:.23)..style=PaintingStyle.stroke..strokeWidth=6);
        canvas.drawOval(const Rect.fromLTWH(8,2,84,82),pen..color=const Color(0xFFFF9BAC)..strokeWidth=2);
      }else{
        canvas.drawOval(const Rect.fromLTWH(11,3,78,80),pen);
      }
      pen.color=current?const Color(0xFFFFD3D9):ink;
      pen.strokeWidth=current?2:1.4;
      poly(const [Offset(50,7),Offset(82,25),Offset(82,65),Offset(50,84),Offset(18,65),Offset(18,25)],fill:current?const Color(0xFF8C2342):const Color(0xFF431D35));
      pen.color=current?const Color(0xFFFFB4BC):ink;
      pen.strokeWidth=current?1.6:1.4;
      poly(const [Offset(50,16),Offset(74,30),Offset(74,60),Offset(50,75),Offset(26,60),Offset(26,30)],fill:current?const Color(0xFFB72B50):null);
    }else if(index==0){
      poly(const [Offset(20,75),Offset(20,42),Offset(50,26),Offset(80,42),Offset(80,75),Offset(50,90)],fill:const Color(0xFF33214E));
      poly(const [Offset(20,42),Offset(50,57),Offset(80,42)],closed:false);canvas.drawLine(const Offset(50,57),const Offset(50,90),pen);
    }else if(index==1){
      poly(const [Offset(17,77),Offset(17,59),Offset(37,50),Offset(37,34),Offset(57,25),Offset(57,10),Offset(82,22),Offset(82,72),Offset(50,90)],fill:const Color(0xFF3C245C));
      poly(const [Offset(17,59),Offset(50,75),Offset(82,59)],closed:false);
      canvas.drawLine(const Offset(37,34),const Offset(82,54),pen);canvas.drawLine(const Offset(57,25),const Offset(82,38),pen);
    }else{
      poly(const [Offset(13,78),Offset(50,8),Offset(87,78),Offset(50,94)],fill:const Color(0xFF49306B));
      canvas.drawLine(const Offset(50,8),const Offset(50,94),pen);
      poly(const [Offset(13,78),Offset(50,62),Offset(87,78)],closed:false);
      canvas.drawCircle(const Offset(50,8),5,Paint()..color=ink);
    }
    canvas.restore();
  }
  @override bool shouldRepaint(covariant ExpeditionGatePainter old)=>index!=old.index||exam!=old.exam||ink!=old.ink||current!=old.current;
}
