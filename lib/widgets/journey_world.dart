import 'package:flutter/material.dart';
import 'topic_geometry_glyph.dart';

/// Native progress dial, driven by actual topic completion and access state.
class JourneyWorld extends StatelessWidget{
  const JourneyWorld({super.key,required this.categoryId,required this.current,required this.complete,required this.locked,required this.progress,this.pressed=false});
  final int categoryId;
  final bool current,complete,locked,pressed;
  final double? progress;
  @override Widget build(BuildContext context){
    final theme=Theme.of(context);
    final scheme=theme.colorScheme;
    final dark=theme.brightness==Brightness.dark;
    final accent=locked?scheme.onSurfaceVariant:complete?(dark?const Color(0xFF4ADE80):const Color(0xFF16803C)):current?(dark?const Color(0xFFFF9BD0):const Color(0xFFB82079)):scheme.primary;
    final paths=topicGeometryPaths(categoryId);
    final motion=MediaQuery.disableAnimationsOf(context)||!TickerMode.of(context);
    final value=progress?.clamp(0.0,1.0).toDouble();
    return ExcludeSemantics(child:AnimatedScale(
      scale:pressed&&!motion ? .94 : 1,
      duration:motion?Duration.zero:const Duration(milliseconds:180),
      child:AspectRatio(aspectRatio:1,child:LayoutBuilder(builder:(context,c){
        final size=c.maxWidth;
        return Stack(alignment:Alignment.center,children:[
          Positioned.fill(child:TweenAnimationBuilder<double>(
            tween:Tween<double>(begin:current&&!motion?0:value??0,end:value??0),
            duration:motion?Duration.zero:const Duration(milliseconds:450),
            curve:Curves.easeOutCubic,
            builder:(_,fraction,__)=>CustomPaint(painter:_DialPainter(accent,scheme.surface,value==null?null:fraction)),
          )),
          Opacity(opacity:locked ? .55 : 1,child:paths==null?Icon(Icons.explore_outlined,color:accent,size:size*.38):TopicGeometryGlyph(paths:paths,color:accent,size:size*.38)),
          if(complete||locked||current)PositionedDirectional(end:size*.12,top:size*.12,child:Container(
            width:24,height:24,decoration:BoxDecoration(shape:BoxShape.circle,color:scheme.surface,border:Border.all(color:accent)),
            child:Icon(locked?Icons.lock_outline:complete?Icons.check_rounded:Icons.circle,color:accent,size:current&&!complete&&!locked?8:14),
          )),
        ]);
      })),
    ));
  }
}

class _DialPainter extends CustomPainter{
  const _DialPainter(this.accent,this.surface,this.progress);
  final Color accent,surface;
  final double? progress;
  @override void paint(Canvas canvas,Size size){
    canvas.save();
    canvas.scale(size.width/120,size.height/120);
    final outline=Path()..moveTo(60,9)..lineTo(104,34)..lineTo(104,86)..lineTo(60,111)..lineTo(16,86)..lineTo(16,34)..close();
    final inner=Path()..moveTo(60,19)..lineTo(95,39)..lineTo(95,81)..lineTo(60,101)..lineTo(25,81)..lineTo(25,39)..close();
    canvas.drawPath(outline,Paint()..color=Color.alphaBlend(accent.withValues(alpha:.05),surface));
    final pen=Paint()..style=PaintingStyle.stroke..strokeJoin=StrokeJoin.round..strokeCap=StrokeCap.round;
    canvas.drawPath(outline,pen..color=accent.withValues(alpha:.22)..strokeWidth=4);
    canvas.drawPath(inner,pen..color=accent.withValues(alpha:.36)..strokeWidth=1);
    canvas.drawCircle(const Offset(60,60),29,pen);
    for(final pair in const [(Offset(60,0),Offset(60,6)),(Offset(60,114),Offset(60,120)),(Offset(0,60),Offset(6,60)),(Offset(114,60),Offset(120,60))]){
      canvas.drawLine(pair.$1,pair.$2,pen);
    }
    if(progress!=null&&progress!>0){
      for(final metric in outline.computeMetrics()){
        canvas.drawPath(metric.extractPath(0,metric.length*progress!),pen..color=accent..strokeWidth=4);
      }
    }
    canvas.restore();
  }
  @override bool shouldRepaint(covariant _DialPainter old)=>old.accent!=accent||old.surface!=surface||old.progress!=progress;
}
