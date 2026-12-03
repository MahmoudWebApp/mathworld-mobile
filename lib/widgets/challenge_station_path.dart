import 'package:flutter/material.dart';

enum ChallengeStationState { correct, review, current, upcoming }

/// A connected, direction-aware path. No fixed text heights or clipped shapes.
class ChallengeStationPath extends StatelessWidget {
  const ChallengeStationPath({super.key,required this.states,required this.arabic,this.practice=false});
  final List<ChallengeStationState> states;
  final bool arabic,practice;
  @override
  Widget build(BuildContext context){
    final scheme=Theme.of(context).colorScheme;
    final dark=Theme.of(context).brightness==Brightness.dark;
    return LayoutBuilder(builder:(context,constraints){
      if(states.isEmpty)return const SizedBox.shrink();
      final width=constraints.maxWidth<states.length*36+(states.length-1)*4?states.length*36.0+(states.length-1)*4:constraints.maxWidth;
      final diameter=((width-4*(states.length-1))/states.length).clamp(36.0,56.0).toDouble();
      final tone=practice?scheme.primary:const Color(0xFFB91C1C);
      return SingleChildScrollView(scrollDirection:Axis.horizontal,child:SizedBox(width:width,child:Stack(alignment:Alignment.center,children:[
        Positioned(left:diameter/2,right:diameter/2,child:Container(height:2,color:tone.withValues(alpha:.35))),
        Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
          for(var i=0;i<states.length;i++)
            Builder(builder:(context){
              final state=states[i];
              final color=switch(state){
                ChallengeStationState.correct=>dark?const Color(0xFF86EFAC):const Color(0xFF15803D),
                ChallengeStationState.review=>dark?const Color(0xFFFCD34D):const Color(0xFFB45309),
                ChallengeStationState.current=>tone,
                ChallengeStationState.upcoming=>scheme.onSurfaceVariant,
              };
              final label=switch(state){
                ChallengeStationState.correct=>arabic?'صحيحة':'Correct',
                ChallengeStationState.review=>arabic?'تحتاج مراجعة':'Needs review',
                ChallengeStationState.current=>arabic?'الحالية':'Current',
                ChallengeStationState.upcoming=>arabic?'قادمة':'Upcoming',
              };
              final current=state==ChallengeStationState.current;
              final ink=current?(practice?scheme.onPrimary:Colors.white):color;
              return Semantics(label:arabic?'المسألة ${i+1}: $label':'Question ${i+1}: $label',child:
                Container(key:ValueKey('challenge-station-$i'),width:diameter,height:diameter,
                  child:CustomPaint(painter:_MissionHexPainter(fill:current?color:Color.alphaBlend(color.withValues(alpha:.09),scheme.surface),stroke:state==ChallengeStationState.upcoming?scheme.outlineVariant:color),
                  child:Center(child:ExcludeSemantics(child:Column(mainAxisSize:MainAxisSize.min,children:[
                    Text('${i+1}',maxLines:1,textScaler:TextScaler.noScaling,style:TextStyle(fontSize:diameter*.31,fontWeight:FontWeight.w800,color:ink)),
                    Icon(switch(state){ChallengeStationState.correct=>Icons.check_rounded,ChallengeStationState.review=>Icons.priority_high_rounded,_=>Icons.circle_outlined},size:diameter*.26,color:ink),
                  ]))))));
            }),
        ]),
      ])));
    });
  }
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

/// Three real exam phases. No correctness or score is disclosed during solving.
class ExamJourneyPath extends StatelessWidget{
  const ExamJourneyPath({super.key,required this.phase,required this.arabic});
  final int phase;
  final bool arabic;
  @override Widget build(BuildContext context){
    final theme=Theme.of(context),scheme=Theme.of(context).colorScheme;
    final labels=arabic?['اختيار الامتحان','حل المسائل','النتيجة']:['Choose','Solve','Results'];
    final success=theme.brightness==Brightness.dark?const Color(0xFF86EFAC):const Color(0xFF15803D);
    return Stack(children:[
      PositionedDirectional(start:32,end:32,top:21,child:Container(height:2,color:scheme.primary.withValues(alpha:.3))),
      Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
        for(var i=0;i<3;i++)Expanded(child:Semantics(
          label:labels[i]+(i==phase?(arabic?'، الحالية':', Current'):i<phase?(arabic?'، مكتملة':', Completed'):''),
          child:ExcludeSemantics(child:Column(children:[
            SizedBox.square(dimension:42,child:CustomPaint(
              painter:_MissionHexPainter(fill:i==phase?scheme.primary:Color.alphaBlend((i<phase?success:scheme.outlineVariant).withValues(alpha:.12),scheme.surface),stroke:i<phase?success:i==phase?scheme.primary:scheme.outlineVariant),
              child:Center(child:i<phase?Icon(Icons.check_rounded,color:success,size:19):Text('${i+1}',style:TextStyle(color:i==phase?scheme.onPrimary:scheme.onSurfaceVariant,fontWeight:FontWeight.w800))),
            )),
            const SizedBox(height:8),
            Padding(padding:const EdgeInsets.symmetric(horizontal:3),child:Text(labels[i],textAlign:TextAlign.center,style:theme.textTheme.bodySmall?.copyWith(fontWeight:i==phase?FontWeight.w800:FontWeight.w500,color:i==phase?scheme.primary:scheme.onSurface))),
          ])),
        )),
      ]),
    ]);
  }
}
