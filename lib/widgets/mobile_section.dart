import 'package:flutter/material.dart';
import '../config/design_tokens.dart';
import '../config/atlas_geometry_tokens.dart';
import '../utils/layout_utils.dart';

/// Flat, shared mobile surface. No per-card blur or expensive shadow layers.
class MobilePanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Gradient? gradient;
  final Color? borderColor;
  const MobilePanel({super.key,required this.child,this.padding=const EdgeInsets.all(14),this.gradient,this.borderColor});
  @override Widget build(BuildContext context) => DecoratedBox(
    decoration:BoxDecoration(color:gradient==null?Theme.of(context).colorScheme.surface:null,gradient:gradient,
      border:Border.all(color:borderColor??(Theme.of(context).brightness==Brightness.dark?AppColors.darkBorder:AppColors.lightBorder)),
      borderRadius:AtlasGeometryTokens.surfaceRadius),
    child:Material(type:MaterialType.transparency,child:Padding(padding:padding,child:child)),
  );
}
/// Animated brand heading reserved for prominent page titles.
class AnimatedBrandHeading extends StatefulWidget {
  final String title;
  final TextStyle? style;
  const AnimatedBrandHeading({super.key,required this.title,this.style});
  @override State<AnimatedBrandHeading> createState()=>_AnimatedBrandHeadingState();
}
class _AnimatedBrandHeadingState extends State<AnimatedBrandHeading> with SingleTickerProviderStateMixin {
  late final AnimationController _wave=AnimationController(vsync:this,duration:const Duration(seconds:8));
  @override void didChangeDependencies(){
    super.didChangeDependencies();
    if(MediaQuery.disableAnimationsOf(context)||!TickerMode.of(context)){_wave.stop();}else if(!_wave.isAnimating){_wave.repeat(reverse:true);}
  }
  @override void dispose(){_wave.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:_wave,
    child:Text(widget.title,style:(widget.style??Theme.of(context).textTheme.headlineSmall)?.copyWith(color:Colors.white,fontWeight:FontWeight.w800)),
    builder:(context,child)=>ShaderMask(blendMode:BlendMode.srcIn,shaderCallback:(bounds)=>LinearGradient(
      begin:Alignment(-1+_wave.value,-.15),end:Alignment(1+_wave.value,.15),
      colors:const [AppColors.brandPurple,AppColors.brandPink,AppColors.brandPurple],
    ).createShader(bounds),child:child));
}
class MobileSectionTitle extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  const MobileSectionTitle({super.key,required this.title,this.actionLabel,this.onAction});
  @override Widget build(BuildContext context)=>Row(children:[
    Expanded(child:ShaderMask(shaderCallback:AppGradients.primary.createShader,blendMode:BlendMode.srcIn,child:Text(title,style:Theme.of(context).textTheme.titleMedium?.copyWith(color:Colors.white,fontWeight:FontWeight.w800)))),
    if(actionLabel!=null&&onAction!=null)TextButton(onPressed:onAction,child:Text(actionLabel!)),
  ]);
}
class MobileActionRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool showGoldBackground;
  const MobileActionRow({super.key,required this.icon,required this.color,required this.title,this.subtitle,this.onTap,this.showGoldBackground=false});
  @override Widget build(BuildContext context)=>ListTile(
    contentPadding:const EdgeInsets.symmetric(horizontal:12,vertical:2),
    leading:Container(width:42,height:42,decoration:BoxDecoration(
      color:color==AppColors.rewardGold&&!showGoldBackground?Colors.transparent:color.withValues(alpha:.10),borderRadius:BorderRadius.circular(12)),
      child:Icon(icon,color:color,size:23)),
    title:Text(title,style:Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight:FontWeight.w700)),
    subtitle:subtitle==null?null:Text(subtitle!,style:Theme.of(context).textTheme.bodySmall,maxLines:2,overflow:TextOverflow.ellipsis),
    trailing:onTap==null?null:LayoutUtils.forwardIcon(context),
    onTap:onTap,
  );
}
/// The medal artwork is yellow-gold; only text uses the contrast-aware ink.
class MobileMedal extends StatelessWidget {
  final IconData icon;
  final bool earned;
  final bool locked;
  final double size;
  const MobileMedal({super.key,required this.icon,this.earned=false,this.locked=false,this.size=48});
  @override Widget build(BuildContext context){
    final color=locked?Theme.of(context).colorScheme.onSurfaceVariant:AppColors.rewardGold;
    return SizedBox.square(dimension:size,child:Stack(clipBehavior:Clip.none,children:[
      Positioned.fill(child:CustomPaint(painter:_AtlasMedalPainter(color:color,earned:earned&&!locked),
        child:Center(child:Icon(icon,size:size*.48,color:color)))),
      if(earned&&!locked)PositionedDirectional(end:-2,bottom:-1,child:Icon(Icons.check_circle,color:AppColors.success,size:size*.30)),
      if(locked)PositionedDirectional(end:-2,bottom:-1,child:Icon(Icons.lock_rounded,color:color,size:size*.30)),
    ]));
  }
}

class _AtlasMedalPainter extends CustomPainter {
  const _AtlasMedalPainter({required this.color,required this.earned});
  final Color color;
  final bool earned;
  @override void paint(Canvas canvas,Size size){
    final center=size.center(Offset.zero);
    final scale=size.shortestSide/64;
    canvas.save();
    canvas.translate(center.dx-32*scale,center.dy-32*scale);
    canvas.scale(scale);
    final outline=Path()..moveTo(32,3)..lineTo(57,17)..lineTo(57,47)..lineTo(32,61)..lineTo(7,47)..lineTo(7,17)..close();
    final inner=Path()..moveTo(32,9)..lineTo(52,20.5)..lineTo(52,43.5)..lineTo(32,55)..lineTo(12,43.5)..lineTo(12,20.5)..close();
    canvas.drawPath(outline,Paint()..color=color.withValues(alpha:earned ? .16 : .055));
    canvas.drawPath(outline,Paint()..color=color.withValues(alpha:earned ? .9 : .46)..strokeWidth=1.4..style=PaintingStyle.stroke);
    canvas.drawPath(inner,Paint()..color=color.withValues(alpha:.28)..strokeWidth=1..style=PaintingStyle.stroke);
    final lines=Paint()..color=color.withValues(alpha:.65)..strokeWidth=1;
    for(final pair in const [[Offset(32,3),Offset(32,9)],[Offset(57,17),Offset(52,20.5)],[Offset(57,47),Offset(52,43.5)],[Offset(32,61),Offset(32,55)],[Offset(7,47),Offset(12,43.5)],[Offset(7,17),Offset(12,20.5)]]){
      canvas.drawLine(pair[0],pair[1],lines);
    }
    if(earned){
      for(final node in const [Offset(32,3),Offset(57,17),Offset(7,47)]){
        canvas.drawCircle(node,1.8,Paint()..color=color);
      }
    }
    canvas.restore();
  }
  @override bool shouldRepaint(covariant _AtlasMedalPainter oldDelegate)=>oldDelegate.color!=color||oldDelegate.earned!=earned;
}

/// A determinate progress track with no minimum colored fill at zero.
class LearningProgressBar extends StatelessWidget {
  final double value;
  final double height;
  const LearningProgressBar({super.key,required this.value,this.height=5});
  @override Widget build(BuildContext context){
    final fraction=value.isFinite?value.clamp(0.0,1.0).toDouble():0.0;
    final reduced = MediaQuery.disableAnimationsOf(context);
    Widget fill(double displayed) => ClipRRect(
      borderRadius:BorderRadius.circular(99),
      child:SizedBox(height:height,child:ColoredBox(color:AppColors.progressTrack(context),
        child:Align(alignment:AlignmentDirectional.centerStart,child:FractionallySizedBox(widthFactor:displayed,heightFactor:1,
          child:ColoredBox(color:AppColors.progressFill(fraction)))))));
    // Display authoritative progress immediately on first paint; animate updates only.
    return Semantics(value:'${(fraction*100).round()}%',child:reduced?fill(fraction):TweenAnimationBuilder<double>(
      tween:Tween<double>(begin:fraction,end:fraction),
      duration:const Duration(milliseconds:220),curve:Curves.easeOutCubic,
      builder:(context,displayed,_)=>fill(displayed),
    ));
  }
}
