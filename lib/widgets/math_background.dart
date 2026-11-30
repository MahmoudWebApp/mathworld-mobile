import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../config/design_tokens.dart';

/// Paints a subtle MathWorld-branded ambient background.
class MathBackground extends StatelessWidget {
  final Widget child;
  final bool showSymbols;

  const MathBackground({
    super.key,
    required this.child,
    this.showSymbols = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = Theme.of(context).scaffoldBackgroundColor;

    return ColoredBox(
      color: background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Keep the static artwork independent of scrolling and form input.
          RepaintBoundary(
            child: Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0.86, -0.96),
                      radius: 1.05,
                      colors: [
                        AppColors.brandCyan.withValues(
                          alpha: isDark ? 0.070 : 0.045,
                        ),
                        Colors.transparent,
                      ],
                      stops: const [0, 0.74],
                    ),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(-0.92, -0.72),
                      radius: 1.12,
                      colors: [
                        AppColors.brandPurple.withValues(
                          alpha: isDark ? 0.065 : 0.035,
                        ),
                        Colors.transparent,
                      ],
                      stops: const [0, 0.76],
                    ),
                  ),
                ),
                CustomPaint(
                  painter: _MathGridPainter(
                    color: AppColors.brandCyan.withValues(
                      alpha: isDark ? 0.012 : 0.023,
                    ),
                  ),
                ),
                if (showSymbols) const _AtlasGeometryLayer(),
              ],
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Native, finite motion. No network assets or perpetual animation.
class _AtlasGeometryLayer extends StatefulWidget {
  const _AtlasGeometryLayer();
  @override
  State<_AtlasGeometryLayer> createState()=>_AtlasGeometryLayerState();
}
class _AtlasGeometryLayerState extends State<_AtlasGeometryLayer> with SingleTickerProviderStateMixin {
  late final AnimationController _progress=AnimationController(vsync:this,duration:const Duration(milliseconds:1350));
  @override
  void didChangeDependencies(){
    super.didChangeDependencies();
    if(MediaQuery.disableAnimationsOf(context)){
      _progress.stop();
      _progress.value=1;
    }else if(_progress.value==0){
      _progress.forward();
    }
  }
  @override
  void dispose(){_progress.dispose();super.dispose();}
  @override
  Widget build(BuildContext context)=>IgnorePointer(child:RepaintBoundary(child:CustomPaint(
    painter:_AtlasGeometryPainter(_progress,Theme.of(context).brightness==Brightness.dark),
  )));
}
class _AtlasGeometryPainter extends CustomPainter {
  final Animation<double> progress;
  final bool dark;
  _AtlasGeometryPainter(this.progress,this.dark):super(repaint:progress);
  static double wave(double x)=>450-105*math.sin((x-40)*math.pi/340);
  static double parabola(double x)=>170+.00054*math.pow(x-760,2).toDouble();
  @override
  void paint(Canvas canvas,Size size){
    final scale=math.max(size.width/1440,size.height/900);
    if(scale<=0)return;
    canvas.save();
    canvas.translate((size.width-1440*scale)/2,(size.height-900*scale)/2);
    canvas.scale(scale);
    final axis=Paint()..color=AppColors.brandPurple.withValues(alpha:dark ? .11 : .075)..strokeWidth=1/scale..style=PaintingStyle.stroke;
    canvas.drawLine(const Offset(0,450),const Offset(1440,450),axis);
    canvas.drawLine(const Offset(720,0),const Offset(720,900),axis);
    for(var x=0.0;x<=1440;x+=180){canvas.drawLine(Offset(x,445),Offset(x,455),axis);}
    canvas.drawCircle(const Offset(720,450),164,axis);
    canvas.drawCircle(const Offset(720,450),245,axis);
    final t=Curves.easeOut.transform(progress.value);
    void curve(double Function(double) fn,Color color,double alpha){
      final path=Path()..moveTo(0,fn(0));
      for(var i=1;i<=120;i++){
        final x=1440*t*i/120;
        path.lineTo(x,fn(x));
      }
      canvas.drawPath(path,Paint()..color=color.withValues(alpha:alpha)..strokeWidth=1.4/scale..style=PaintingStyle.stroke..strokeCap=StrokeCap.round);
    }
    curve(wave,AppColors.brandPurple,dark ? .20 : .14);
    curve(parabola,const Color(0xFFFF2399),dark ? .16 : .11);
    final node=Paint()..color=AppColors.brandPurple.withValues(alpha:dark ? .24 : .16);
    for(var x=120.0;x<=1380;x+=180){canvas.drawCircle(Offset(x,wave(x)),2.5/scale,node);}
    final markerX=300+720*t;
    canvas.drawCircle(Offset(markerX,wave(markerX)),4/scale,Paint()..color=const Color(0xFFFF2399).withValues(alpha : .25));
    canvas.restore();
  }
  @override
  bool shouldRepaint(covariant _AtlasGeometryPainter oldDelegate)=>oldDelegate.dark!=dark||oldDelegate.progress!=progress;
}

class _MathGridPainter extends CustomPainter {
  final Color color;

  const _MathGridPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    const spacing = 72.0;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 0.6;

    for (double x = 0; x <= size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _MathGridPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}