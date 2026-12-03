import 'package:flutter/material.dart';
import 'expedition_art.dart';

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
      final diameter=((width-4*(states.length-1))/states.length).clamp(36.0,practice?56.0:110.0).toDouble();
      final tone=practice?scheme.primary:const Color(0xFFB91C1C);
      return SingleChildScrollView(scrollDirection:Axis.horizontal,child:SizedBox(width:width,child:CustomPaint(
        painter:practice?null:ExpeditionScenery(exam:false,count:states.length,rtl:Directionality.of(context)==TextDirection.rtl),
        child:Padding(padding:EdgeInsets.symmetric(vertical:practice?0:16),child:Stack(alignment:Alignment.center,children:[
        if(practice)Positioned(left:diameter/2,right:diameter/2,child:Container(height:2,color:tone.withValues(alpha:.35))),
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
              final ink=practice?(current?scheme.onPrimary:color):switch(state){ChallengeStationState.correct=>const Color(0xFF86EFAC),ChallengeStationState.review=>const Color(0xFFFCD34D),ChallengeStationState.current=>Colors.white,_=>const Color(0xFFE0C3D0)};
              return Semantics(label:arabic?'المسألة ${i+1}: $label':'Question ${i+1}: $label',child:
                Padding(padding:EdgeInsets.only(top:!practice&&i.isEven?20:0,bottom:!practice&&i.isOdd?20:0),child:Container(key:ValueKey('challenge-station-$i'),width:diameter,height:practice?diameter:diameter*1.06,
                  child:CustomPaint(painter:practice?_MissionHexPainter(fill:current?color:Color.alphaBlend(color.withValues(alpha:.09),scheme.surface),stroke:state==ChallengeStationState.upcoming?scheme.outlineVariant:color):ExpeditionGatePainter(index:i,exam:false,ink:current?const Color(0xFFFFB4BC):state==ChallengeStationState.upcoming?const Color(0xFFA76B85):ink,current:current),
                  child:Center(child:ExcludeSemantics(child:Column(mainAxisSize:MainAxisSize.min,children:[
                    Text('${i+1}',maxLines:1,textScaler:TextScaler.noScaling,style:TextStyle(fontSize:diameter*.31,fontWeight:FontWeight.w800,color:ink)),
                    Icon(switch(state){ChallengeStationState.correct=>Icons.check_rounded,ChallengeStationState.review=>Icons.priority_high_rounded,ChallengeStationState.current=>practice?Icons.circle_outlined:Icons.play_arrow_rounded,_=>Icons.circle_outlined},size:diameter*.26,color:ink),
                  ])))))));
            }),
        ]),
      ])))));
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
    final theme=Theme.of(context);
    final labels=arabic?['اختيار الامتحان','حل المسائل','النتيجة']:['Choose','Solve','Results'];
    return CustomPaint(painter:ExpeditionScenery(exam:true,count:3,rtl:Directionality.of(context)==TextDirection.rtl),
      child:Padding(padding:const EdgeInsets.fromLTRB(5,12,5,12),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
        for(var i=0;i<3;i++)Expanded(child:Padding(padding:EdgeInsets.only(top:(2-i)*24.0),child:Semantics(
          label:labels[i]+(i==phase?(arabic?'، الحالية':', Current'):i<phase?(arabic?'، مكتملة':', Completed'):''),
          child:ExcludeSemantics(child:Column(mainAxisSize:MainAxisSize.min,children:[
            ConstrainedBox(constraints:const BoxConstraints(maxWidth:134),child:AspectRatio(aspectRatio:100/106,child:CustomPaint(
              painter:ExpeditionGatePainter(index:i,exam:true,ink:i<phase?const Color(0xFF4ADE80):i==phase?const Color(0xFFF0D7FF):const Color(0xFFB79AF7),current:i==phase),
              child:Center(child:Container(width:26,height:26,decoration:BoxDecoration(shape:BoxShape.circle,color:i<phase?const Color(0xFF16382B):i==phase?const Color(0xFF5C24FF):const Color(0xFF2C1E49),border:Border.all(color:i<phase?const Color(0xFF4ADE80):const Color(0xFFB79AF7))),
                child:Center(child:i<phase?const Icon(Icons.check_rounded,color:Color(0xFF86EFAC),size:17):Text('${i+1}',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w800))))),
            ))),
            const SizedBox(height:6),
            Padding(padding:const EdgeInsets.symmetric(horizontal:3),child:Text(labels[i],textAlign:TextAlign.center,style:theme.textTheme.bodySmall?.copyWith(fontWeight:i==phase?FontWeight.w800:FontWeight.w500,color:const Color(0xFFE7D8FF)))),
          ])),
        ))),
      ])));
  }
}
