import 'package:flutter/material.dart';
import '../utils/locale_text.dart';

enum ChallengeStationState { correct, review, current, upcoming }

/// A connected, direction-aware path. No fixed text heights or clipped shapes.
class ChallengeStationPath extends StatelessWidget {
  const ChallengeStationPath({super.key,required this.states,required this.arabic,this.practice=false,this.onCurrent});
  final List<ChallengeStationState> states;
  final bool arabic,practice;
  final VoidCallback? onCurrent;
  @override
  Widget build(BuildContext context){
    final lang=arabic?'ar':(Localizations.maybeLocaleOf(context)?.languageCode=='nl'?'nl':'en');
    final scheme=Theme.of(context).colorScheme;
    final dark=Theme.of(context).brightness==Brightness.dark;
    final motion=MediaQuery.disableAnimationsOf(context)||!TickerMode.of(context);
    return LayoutBuilder(builder:(context,constraints){
      if(states.isEmpty)return const SizedBox.shrink();
      final minimum=practice?36.0:48.0;
      final needed=states.length*minimum+(states.length-1)*4;
      final width=constraints.maxWidth<needed?needed:constraints.maxWidth;
      final diameter=((width-4*(states.length-1))/states.length).clamp(minimum,practice?56.0:86.0).toDouble();
      final tone=practice?scheme.primary:const Color(0xFFB91C1C);
      final currentIndex=states.indexOf(ChallengeStationState.current);
      return SingleChildScrollView(scrollDirection:Axis.horizontal,child:SizedBox(width:width,child:Stack(alignment:Alignment.center,children:[
        if(practice)Positioned(left:diameter/2,right:diameter/2,child:Container(height:2,color:tone.withValues(alpha:.35)))
        else Positioned.fill(child:CustomPaint(painter:_DailyTrailPainter(count:states.length,diameter:diameter,rtl:Directionality.of(context)==TextDirection.rtl,color:tone.withValues(alpha:.40)))),
        Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
          for(var i=0;i<states.length;i++)
            Builder(builder:(context){
              final state=states[i];
              final current=state==ChallengeStationState.current;
              final actionable=i==currentIndex&&onCurrent!=null;
              final color=switch(state){
                ChallengeStationState.correct=>dark?const Color(0xFF86EFAC):const Color(0xFF15803D),
                ChallengeStationState.review=>dark?const Color(0xFFFCD34D):const Color(0xFFB45309),
                ChallengeStationState.current=>tone,
                ChallengeStationState.upcoming=>scheme.onSurfaceVariant,
              };
              final label=switch(state){
                ChallengeStationState.correct=>pickLocaleText(lang,'صحيحة','Correct','Juist'),
                ChallengeStationState.review=>pickLocaleText(lang,'تحتاج مراجعة','Needs review','Nakijken'),
                ChallengeStationState.current=>pickLocaleText(lang,'الحالية','Current','Huidig'),
                ChallengeStationState.upcoming=>pickLocaleText(lang,'قادمة','Upcoming','Volgend'),
              };
              final ink=current?(practice?scheme.onPrimary:Colors.white):color;
              final node=SizedBox(key:ValueKey('challenge-station-$i'),width:diameter,height:diameter,child:CustomPaint(
                painter:_MissionHexPainter(fill:current?color:Color.alphaBlend(color.withValues(alpha:.09),scheme.surface),stroke:state==ChallengeStationState.upcoming?scheme.outlineVariant:color),
                child:Center(child:ExcludeSemantics(child:Column(mainAxisSize:MainAxisSize.min,children:[
                  Text('${i+1}',maxLines:1,textScaler:TextScaler.noScaling,style:TextStyle(fontSize:diameter*.31,fontWeight:FontWeight.w800,color:ink)),
                  Icon(switch(state){ChallengeStationState.correct=>Icons.check_rounded,ChallengeStationState.review=>Icons.priority_high_rounded,ChallengeStationState.current=>practice?Icons.circle_outlined:Icons.play_arrow_rounded,_=>Icons.circle_outlined},size:diameter*.26,color:ink),
                ]))),
              ));
              final shown=current&&!motion?TweenAnimationBuilder<double>(tween:Tween(begin:.9,end:1),duration:const Duration(milliseconds:350),child:node,builder:(_,scale,child)=>Transform.scale(scale:scale,child:child)):node;
              return Semantics(label:pickLocaleText(lang,'المسألة ${i+1}: $label','Question ${i+1}: $label','Vraag ${i+1}: $label'),button:actionable?true:null,
                child:Padding(padding:practice?EdgeInsets.zero:EdgeInsets.only(top:i.isOdd?16:0,bottom:i.isEven?16:0),child:actionable?Material(type:MaterialType.transparency,child:InkWell(key:const ValueKey('current-challenge-entry'),onTap:onCurrent,child:shown)):shown));
            }),
        ]),
      ])));
    });
  }
}

class _DailyTrailPainter extends CustomPainter{
  const _DailyTrailPainter({required this.count,required this.diameter,required this.rtl,required this.color});
  final int count;
  final double diameter;
  final bool rtl;
  final Color color;
  @override void paint(Canvas canvas,Size size){
    if(count<2)return;
    final path=Path();
    for(var i=0;i<count;i++){
      final x=diameter/2+(size.width-diameter)*i/(count-1);
      final y=size.height/2+(i.isOdd?8:-8);
      if(i==0){path.moveTo(rtl?size.width-x:x,y);}else{path.lineTo(rtl?size.width-x:x,y);}
    }
    final paint=Paint()..color=color..style=PaintingStyle.stroke..strokeWidth=2..strokeCap=StrokeCap.round;
    for(final metric in path.computeMetrics()){
      for(double offset=0;offset<metric.length;offset+=9){canvas.drawPath(metric.extractPath(offset,(offset+4).clamp(0.0,metric.length).toDouble()),paint);}
    }
  }
  @override bool shouldRepaint(covariant _DailyTrailPainter old)=>old.count!=count||old.diameter!=diameter||old.rtl!=rtl||old.color!=color;
}

class _MissionHexPainter extends CustomPainter{
  const _MissionHexPainter({required this.fill,required this.stroke});
  final Color fill,stroke;
  @override void paint(Canvas canvas,Size size){
    final w=size.width,h=size.height;
    final shape=Path()..moveTo(w*.25,1)..lineTo(w*.75,1)..lineTo(w-1,h*.5)
      ..lineTo(w*.75,h-1)..lineTo(w*.25,h-1)..lineTo(1,h*.5)..close();
    canvas.drawPath(shape,Paint()..color=fill);
    canvas.drawPath(shape,Paint()..color=stroke..style=PaintingStyle.stroke..strokeWidth=1.5);
  }
  @override bool shouldRepaint(covariant _MissionHexPainter old)=>old.fill!=fill||old.stroke!=stroke;
}

/// Real exam phases, never navigation shortcuts or early correctness.
class ExamJourneyPath extends StatelessWidget{
  const ExamJourneyPath({super.key,required this.phase,required this.arabic,this.progress});
  final int phase;
  final bool arabic;
  final double? progress;
  @override Widget build(BuildContext context){
    final lang=arabic?'ar':(Localizations.maybeLocaleOf(context)?.languageCode=='nl'?'nl':'en');
    final theme=Theme.of(context), scheme=theme.colorScheme;
    final dark=theme.brightness==Brightness.dark;
    final motion=MediaQuery.disableAnimationsOf(context)||!TickerMode.of(context);
    final labels=[
      pickLocaleText(lang,'اختيار الامتحان','Choose','Kiezen'),
      pickLocaleText(lang,'حل المسائل','Solve','Oplossen'),
      pickLocaleText(lang,'النتيجة','Results','Resultaat'),
    ];
    return Stack(children:[
      Positioned(top:28,left:40,right:40,child:Container(height:2,color:scheme.outlineVariant)),
      Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
        for(var i=0;i<3;i++)Expanded(child:Semantics(
          label:labels[i]+(i==phase?pickLocaleText(lang,'، الحالية',', Current',', Huidig'):i<phase?pickLocaleText(lang,'، مكتملة',', Completed',', Voltooid'):''),
          child:Column(mainAxisSize:MainAxisSize.min,children:[
            TweenAnimationBuilder<double>(tween:Tween(begin:i==phase&&!motion ? .9 : 1,end:1),duration:motion?Duration.zero:const Duration(milliseconds:350),builder:(_,scale,child)=>Transform.scale(scale:scale,child:child),
              child: SizedBox(key:ValueKey('exam-phase-$i'),width:56,height:56,child:CustomPaint(
                painter:_MissionHexPainter(fill:i==phase?scheme.primary:scheme.surface,stroke:i<phase?(dark?const Color(0xFF86EFAC):const Color(0xFF15803D)):i==phase?scheme.primary:scheme.outlineVariant),
                child: Center(
                  child: ExcludeSemantics(
                    child: i < phase
                        ? Icon(Icons.check_rounded, color: dark ? const Color(0xFF86EFAC) : const Color(0xFF15803D))
                        : Text('${i+1}', style: TextStyle(color: i == phase ? scheme.onPrimary : scheme.onSurfaceVariant, fontWeight: FontWeight.w800)),
                  ),
                ),
              ))),
            const SizedBox(height:8),
            ExcludeSemantics(child:Padding(padding:const EdgeInsets.symmetric(horizontal:3),child:Text(labels[i],textAlign:TextAlign.center,style:theme.textTheme.bodySmall?.copyWith(fontWeight:i==phase?FontWeight.w800:FontWeight.w500,color:i==phase?scheme.primary:scheme.onSurfaceVariant)))),
            if(i==1&&phase==1&&progress!=null)Padding(padding:const EdgeInsets.symmetric(horizontal:8,vertical:6),child:LinearProgressIndicator(value:progress!.clamp(0.0,1.0).toDouble(),semanticsLabel:pickLocaleText(lang,'الأسئلة المجاب عنها','Answered questions','Beantwoorde vragen'),minHeight:5)),
          ]),
        )),
      ]),
    ]);
  }
}
