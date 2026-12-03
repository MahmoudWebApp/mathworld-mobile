import 'package:flutter/material.dart';

/// Same mathematical grid as the Web workspace, drawn with code only.
class StudentGridSurface extends StatelessWidget {
  const StudentGridSurface({super.key,required this.color,required this.child,this.padding=const EdgeInsets.all(20)});
  final Color color;
  final Widget child;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context)=>ColoredBox(color:color,child:CustomPaint(
    painter:const StudentGridPainter(),child:Padding(padding:padding,child:child),
  ));
}

class StudentGridPainter extends CustomPainter {
  const StudentGridPainter();
  @override
  void paint(Canvas canvas,Size size){
    final line=Paint()..color=Colors.white.withValues(alpha:.085)..strokeWidth=1;
    for(double x=0;x<size.width;x+=28){canvas.drawLine(Offset(x,0),Offset(x,size.height),line);}
    for(double y=0;y<size.height;y+=28){canvas.drawLine(Offset(0,y),Offset(size.width,y),line);}
  }
  @override
  bool shouldRepaint(covariant StudentGridPainter oldDelegate)=>false;
}

class StudentGridHeader extends StatelessWidget {
  const StudentGridHeader({super.key,required this.title,required this.color,required this.accent,this.subtitle,this.kicker,this.icon,this.art,this.meta,this.compact=false,this.artSize});
  final String title;
  final Color color,accent;
  final String? subtitle,kicker;
  final IconData? icon;
  final Widget? art,meta;
  final bool compact;
  final double? artSize;
  @override
  Widget build(BuildContext context){
    final theme=Theme.of(context);
    final artworkSize = artSize ?? (compact ? 40.0 : 60.0);
    return StudentGridSurface(
      color: color,
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: compact ? 10 : 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (kicker != null) ...[
                      Text(kicker!, style: theme.textTheme.labelMedium?.copyWith(color: accent, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                    ],
                    Semantics(
                      header: true,
                      child: Text(title, style: theme.textTheme.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 4),
                      Text(subtitle!, style: theme.textTheme.bodySmall?.copyWith(color: Colors.white.withValues(alpha: .9))),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ExcludeSemantics(
                child: SizedBox.square(
                  dimension: artworkSize,
                  child: art != null
                      ? FittedBox(fit: BoxFit.contain, child: art!)
                      : CustomPaint(
                          painter: _HeaderOrbit(accent),
                          child: Center(child: Icon(icon ?? Icons.calculate_outlined, color: accent, size: compact ? 24 : 30)),
                        ),
                ),
              ),
            ],
          ),
          if (meta != null) ...[const SizedBox(height: 8), meta!],
        ],
      ),
    );
  }
}

class _HeaderOrbit extends CustomPainter {
  const _HeaderOrbit(this.accent);
  final Color accent;
  @override
  void paint(Canvas canvas,Size size){
    final c=size.center(Offset.zero),r=size.shortestSide/2;
    final p=Paint()..color=accent.withValues(alpha:.6)..style=PaintingStyle.stroke..strokeWidth=1.2;
    canvas.drawCircle(c,r*.92,p);
    canvas.drawCircle(c,r*.65,p);
    canvas.save();canvas.translate(c.dx,c.dy);canvas.rotate(-.56);
    canvas.drawOval(Rect.fromCenter(center:Offset.zero,width:r*2,height:r*.9),p);
    canvas.restore();
    canvas.drawCircle(Offset(c.dx+r*.76,c.dy-r*.54),3,Paint()..color=accent);
  }
  @override
  bool shouldRepaint(covariant _HeaderOrbit oldDelegate)=>oldDelegate.accent!=accent;
}
