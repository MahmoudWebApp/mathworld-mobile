import 'package:flutter/material.dart';

enum ChallengeStationState { correct, review, current, upcoming }

/// A connected, direction-aware path. No fixed text heights or clipped shapes.
class ChallengeStationPath extends StatelessWidget {
  const ChallengeStationPath({super.key,required this.states,required this.arabic});
  final List<ChallengeStationState> states;
  final bool arabic;
  @override
  Widget build(BuildContext context){
    final scheme=Theme.of(context).colorScheme;
    final dark=Theme.of(context).brightness==Brightness.dark;
    return LayoutBuilder(builder:(context,constraints){
      if(states.isEmpty)return const SizedBox.shrink();
      final diameter=((constraints.maxWidth-6*(states.length-1))/states.length).clamp(28.0,56.0).toDouble();
      return Stack(alignment:Alignment.center,children:[
        Positioned(left:diameter/2,right:diameter/2,child:Container(height:2,color:scheme.outlineVariant)),
        Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
          for(var i=0;i<states.length;i++)
            Builder(builder:(context){
              final state=states[i];
              final color=switch(state){
                ChallengeStationState.correct=>dark?const Color(0xFF86EFAC):const Color(0xFF15803D),
                ChallengeStationState.review=>dark?const Color(0xFFFCD34D):const Color(0xFFB45309),
                ChallengeStationState.current=>const Color(0xFFB91C1C),
                ChallengeStationState.upcoming=>scheme.onSurfaceVariant,
              };
              final label=switch(state){
                ChallengeStationState.correct=>arabic?'صحيحة':'Correct',
                ChallengeStationState.review=>arabic?'تحتاج مراجعة':'Needs review',
                ChallengeStationState.current=>arabic?'الحالية':'Current',
                ChallengeStationState.upcoming=>arabic?'قادمة':'Upcoming',
              };
              final current=state==ChallengeStationState.current;
              final ink=current?Colors.white:color;
              return Semantics(label:arabic?'المسألة ${i+1}: $label':'Question ${i+1}: $label',child:
                Container(key:ValueKey('challenge-station-$i'),width:diameter,height:diameter,
                  decoration:BoxDecoration(shape:BoxShape.circle,color:current?color:scheme.surface,border:Border.all(color:state==ChallengeStationState.upcoming?scheme.outlineVariant:color,width:current?2:1)),
                  child:Center(child:ExcludeSemantics(child:Column(mainAxisSize:MainAxisSize.min,children:[
                    Text('${i+1}',maxLines:1,textScaler:TextScaler.noScaling,style:TextStyle(fontSize:diameter*.31,fontWeight:FontWeight.w800,color:ink)),
                    Icon(switch(state){ChallengeStationState.correct=>Icons.check_rounded,ChallengeStationState.review=>Icons.priority_high_rounded,_=>Icons.circle_outlined},size:diameter*.26,color:ink),
                  ])))));
            }),
        ]),
      ]);
    });
  }
}
