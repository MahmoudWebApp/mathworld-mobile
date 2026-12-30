import 'package:flutter/material.dart';
import 'geometric_celebration_painter.dart';
import '../utils/locale_text.dart';

enum JourneyMilestoneKind { journey, challenge, exam }

/// Presentation only: does not issue points, certificates or badges.
/// A previously completed scope stays static; never replay on mount.
class JourneyMilestone extends StatefulWidget {
  const JourneyMilestone({super.key,required this.scope,required this.complete,required this.kind,required this.arabic,this.passed=true});
  final String scope;
  final bool complete,arabic,passed;
  final JourneyMilestoneKind kind;
  @override State<JourneyMilestone> createState()=>_JourneyMilestoneState();
}
class _JourneyMilestoneState extends State<JourneyMilestone>{
  bool animate=false;
  int arrival=0;
  @override void didUpdateWidget(covariant JourneyMilestone oldWidget){
    super.didUpdateWidget(oldWidget);
    if(oldWidget.scope!=widget.scope||!widget.complete||!widget.passed){animate=false;}
    else if(!oldWidget.complete&&widget.complete&&widget.scope.isNotEmpty){animate=true;arrival++;}
  }
  @override Widget build(BuildContext context){
    if(widget.scope.isEmpty||!widget.complete)return const SizedBox.shrink();
    final lang=widget.arabic?'ar':(Localizations.maybeLocaleOf(context)?.languageCode=='nl'?'nl':'en');
    final theme=Theme.of(context);
    final success=widget.passed;
    final ink=success?(theme.brightness==Brightness.dark?const Color(0xFFF5C518):const Color(0xFFA16207)):theme.colorScheme.primary;
    final icon=widget.kind==JourneyMilestoneKind.exam&&!success?Icons.flag_outlined:widget.kind==JourneyMilestoneKind.challenge?Icons.check_rounded:Icons.emoji_events_outlined;
    Widget seal(double progress)=>SizedBox(width:112,height:80,child:Stack(alignment:Alignment.center,children:[
      Positioned.fill(child:CustomPaint(painter:GeometricCelebrationPainter(progress,premium:success))),
      Icon(icon,color:ink,size:30),
    ]));
    final motion=animate&&!MediaQuery.disableAnimationsOf(context)&&TickerMode.of(context);
    final art=motion?TweenAnimationBuilder<double>(
      key:ValueKey(arrival),tween:Tween(begin:0,end:.35),duration:const Duration(milliseconds:650),curve:Curves.easeOutCubic,
      builder:(_,value,child)=>Transform.scale(scale:.88+value/.35*.12,child:seal(value)),
    ):seal(.35);
    return Row(key:const ValueKey('journey-milestone'),children:[
      ExcludeSemantics(child:art),
      const SizedBox(width:12),
      Expanded(child:Text(!success?pickLocaleText(lang,'أتممت التقييم','Assessment completed','Toets voltooid'):pickLocaleText(lang,'محطة إنجاز','Achievement milestone','Mijlpaal bereikt'),style:theme.textTheme.titleSmall?.copyWith(fontWeight:FontWeight.w800))),
    ]);
  }
}
