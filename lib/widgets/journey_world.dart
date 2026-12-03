import 'package:flutter/material.dart';
import 'topic_geometry_glyph.dart';

/// Mathematical atlas artwork. Uses published category glyph mappings,
/// no invented curriculum metadata, network images or repeating animation.
class JourneyWorld extends StatelessWidget{
  const JourneyWorld({super.key,required this.categoryId,required this.current,required this.complete,required this.locked,required this.progress});
  final int categoryId;
  final bool current,complete,locked;
  final double? progress;
  @override Widget build(BuildContext context){
    final kind=topicGeometryKind(categoryId);
    final shape=switch(kind){
      'geometry'||'discrete'||'inequality'||'vector'||'optimization'=>'peak',
      'numberTheory'||'ratio'||'statistics'||'sequence'||'measurement'||'numerical'=>'steps',
      'arithmetic'||'probability'||'matrix'||'placeValue'=>'blocks',
      _=>'orbit',
    };
    final hue=switch(kind){
      'arithmetic'||'probability'||'matrix'||'sequence'||'inequality'||'optimization'=>const Color(0xFFFF80BC),
      'numberTheory'||'ratio'||'calculus'||'statistics'||'placeValue'||'measurement'||'vector'||'numerical'=>const Color(0xFF85D9E7),
      _=>const Color(0xFFB49AFF),
    };
    final accent=current?const Color(0xFFFF9BD0):hue;
    final paths=topicGeometryPaths(categoryId);
    Widget art=LayoutBuilder(builder:(context,c){
      final w=c.maxWidth;
      return AspectRatio(aspectRatio:4/3,child:Stack(alignment:Alignment.center,children:[
        Positioned.fill(child:CustomPaint(painter:_WorldPainter(shape,accent,current,complete,locked,progress))),
        Positioned(top:w*.32-w*.095,child:Opacity(opacity:locked ? .58 : 1,child:CustomPaint(
          painter:_GlyphPlatePainter(accent),
          child:SizedBox.square(dimension:w*.24,child:Center(child:paths==null?Icon(Icons.explore_outlined,color:Colors.white,size:w*.15):TopicGeometryGlyph(paths:paths,color:Colors.white,size:w*.15))),
        ))),
        if(complete||locked)PositionedDirectional(end:w*.07,top:w*.105,child:Container(
          width:32,height:32,decoration:BoxDecoration(shape:BoxShape.circle,color:locked?const Color(0xFF201C2B):const Color(0xFF16382B),border:Border.all(color:locked?const Color(0xFF9187A4):const Color(0xFF4ADE80))),
          child:Icon(locked?Icons.lock_outline:Icons.check_rounded,color:locked?const Color(0xFFD4CDDF):const Color(0xFF86EFAC),size:18),
        )),
      ]));
    });
    if(current&&!MediaQuery.disableAnimationsOf(context)&&TickerMode.of(context)){
      art=TweenAnimationBuilder<double>(tween:Tween(begin:.93,end:1),duration:const Duration(milliseconds:600),curve:Curves.easeOutCubic,
        child:art,builder:(_,value,child)=>Transform.scale(scale:value,child:child));
    }
    return ExcludeSemantics(child:art);
  }
}
class _GlyphPlatePainter extends CustomPainter{
  const _GlyphPlatePainter(this.color);
  final Color color;
  @override void paint(Canvas canvas,Size s){
    final w=s.width,h=s.height;
    final p=Path()..moveTo(w*.25,0)..lineTo(w*.75,0)..lineTo(w,h*.5)..lineTo(w*.75,h)..lineTo(w*.25,h)..lineTo(0,h*.5)..close();
    canvas.drawPath(p,Paint()..color=const Color(0xE6221637));
    canvas.drawPath(p,Paint()..color=color..style=PaintingStyle.stroke..strokeWidth=1.2);
  }
  @override bool shouldRepaint(covariant _GlyphPlatePainter old)=>old.color!=color;
}
class _WorldPainter extends CustomPainter{
  const _WorldPainter(this.shape,this.accent,this.current,this.complete,this.locked,this.progress);
  final String shape;
  final Color accent;
  final bool current,complete,locked;
  final double? progress;
  @override void paint(Canvas canvas,Size size){
    canvas.save();
    canvas.scale(size.width/240,size.height/180);
    final pen=Paint()..color=accent..style=PaintingStyle.stroke..strokeWidth=1.25..strokeJoin=StrokeJoin.round;
    Path polygon(List<Offset> pts,{bool close=true}){
      final p=Path()..moveTo(pts.first.dx,pts.first.dy);
      for(final point in pts.skip(1)){p.lineTo(point.dx,point.dy);}
      if(close)p.close();return p;
    }
    void poly(List<Offset> pts,{Color? fill,Color? stroke,bool close=true,double width=1.25}){
      final p=polygon(pts,close:close);
      if(fill!=null)canvas.drawPath(p,Paint()..color=fill);
      canvas.drawPath(p,pen..color=(stroke??accent)..strokeWidth=width);
    }
    void line(Offset a,Offset b,Color color)=>canvas.drawLine(a,b,pen..color=color..strokeWidth=1);
    void oval(Rect rect,Color color,{double width=1}){
      canvas.drawOval(rect,pen..color=color..strokeWidth=width);
    }
    final faded=accent.withValues(alpha:.28);
    final islandInk=complete?const Color(0xFF4ADE80):accent;
    oval(Rect.fromCenter(center:const Offset(120,106),width:210,height:86),faded);
    oval(Rect.fromCenter(center:const Offset(120,106),width:176,height:68),faded);
    line(const Offset(12,106),const Offset(228,106),faded);
    line(const Offset(120,12),const Offset(120,168),faded);
    line(const Offset(30,50),const Offset(210,162),faded);
    line(const Offset(30,162),const Offset(210,50),faded);
    poly(const [Offset(25,111),Offset(120,149),Offset(215,111),Offset(215,123),Offset(120,167),Offset(25,123)],fill:const Color(0xFF141027),stroke:islandInk);
    poly(const [Offset(25,111),Offset(120,73),Offset(215,111),Offset(120,149)],fill:const Color(0xFF302251),stroke:islandInk);
    line(const Offset(120,149),const Offset(120,167),islandInk);
    for(final x in [48.0,72.0,168.0,192.0]){
      final y=149-(x-120).abs()*.4;line(Offset(x,y),Offset(x,y+11),faded);
    }
    poly(const [Offset(48,111),Offset(120,82),Offset(192,111),Offset(120,140)],stroke:faded);
    final ink=locked?accent.withValues(alpha:.5):accent;
    void box(double x,double y,double w,double h,double depth){
      final a=Offset(x,y),b=Offset(x+w,y),c=Offset(x+w,y+h),d=Offset(x,y+h);
      final top=Offset(x+w*.5,y-depth),mid=Offset(x+w*.5,y+depth),bottom=Offset(x+w*.5,y+h+depth);
      poly([a,top,b,mid],fill:const Color(0xFF47346E),stroke:ink);
      poly([a,mid,b,c,bottom,d],fill:const Color(0xFF34265C),stroke:ink);
      line(mid,bottom,ink);
    }
    if(shape=='peak'){
      poly(const [Offset(52,108),Offset(89,32),Offset(126,108),Offset(89,124)],fill:const Color(0xFF34265C),stroke:ink);
      poly(const [Offset(89,32),Offset(151,105),Offset(126,108)],fill:const Color(0xFF493069),stroke:ink);
      line(const Offset(89,32),const Offset(89,124),ink);
      poly(const [Offset(145,110),Offset(174,53),Offset(198,110),Offset(174,121)],fill:const Color(0xFF39235B),stroke:ink);
      line(const Offset(174,53),const Offset(174,121),ink);
    }else if(shape=='steps'){
      box(45,94,58,21,12);box(91,70,58,32,12);box(137,44,58,47,12);
    }else if(shape=='blocks'){
      box(49,59,80,44,16);box(141,78,50,29,10);
      line(const Offset(89,97),const Offset(129,81),ink);
    }else{
      canvas.save();canvas.translate(120,76);canvas.rotate(-.4712);oval(Rect.fromCenter(center:Offset.zero,width:148,height:62),ink);canvas.restore();
      canvas.save();canvas.translate(120,76);canvas.rotate(.5585);oval(Rect.fromCenter(center:Offset.zero,width:128,height:48),ink);canvas.restore();
      poly(const [Offset(120,27),Offset(162,51),Offset(162,101),Offset(120,125),Offset(78,101),Offset(78,51)],fill:const Color(0xFF34265C),stroke:ink);
      poly(const [Offset(78,51),Offset(120,76),Offset(162,51)],stroke:ink,close:false);
      line(const Offset(120,27),const Offset(120,125),ink);
    }
    if(current){
      const portal=Color(0xFFFF80C8);
      oval(Rect.fromCenter(center:const Offset(120,78),width:184,height:122),portal,width:2);
      oval(Rect.fromCenter(center:const Offset(120,78),width:196,height:132),portal.withValues(alpha:.38));
      for(final x in [15.0,215.0])line(Offset(x,78),Offset(x+10,78),portal);
    }
    if(progress!=null){
      final p=polygon(const [Offset(35,145),Offset(120,179),Offset(205,145)],close:false);
      canvas.drawPath(p,pen..color=accent.withValues(alpha:.18)..strokeWidth=2);
      for(final m in p.computeMetrics()){canvas.drawPath(m.extractPath(0,m.length*progress!.clamp(0.0,1.0).toDouble()),pen..color=accent..strokeWidth=2);}
    }
    canvas.restore();
  }
  @override bool shouldRepaint(covariant _WorldPainter old)=>shape!=old.shape||accent!=old.accent||current!=old.current||complete!=old.complete||locked!=old.locked||progress!=old.progress;
}

/// The map itself is one illustration surface, not a series of cards.
class JourneyAtlasPainter extends CustomPainter{
  const JourneyAtlasPainter();
  @override void paint(Canvas canvas,Size size){
    final rect=Offset.zero&size;
    canvas.drawRect(rect,Paint()..color=const Color(0xFF1B1230));
    canvas.drawRect(rect,Paint()..shader=const RadialGradient(center:Alignment(.65,-.75),radius:.85,colors:[Color(0x66542778),Color(0x00251240)]).createShader(rect));
    final ink=Paint()..color=const Color(0x12C4A8FF)..strokeWidth=1;
    for(double x=0;x<size.width;x+=32){canvas.drawLine(Offset(x,0),Offset(x,size.height),ink);}
    for(double y=0;y<size.height;y+=32){canvas.drawLine(Offset(0,y),Offset(size.width,y),ink);}
  }
  @override bool shouldRepaint(covariant JourneyAtlasPainter old)=>false;
}
